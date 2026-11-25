// Test PGlite du blocage (migrations 20261125010000_bloquer.sql et
// 20261125080000_listes_bloquees.sql) : bloquer coupe tout dans les deux
// sens (moments, photos, commentaires, j'aime, demandes d'avis, suivre,
// taguer, suggestions, listes publiques), l'app retire nos abonnements et
// nos tags l'un sur l'autre, personne ne voit qui l'a bloqué, et débloquer
// rend tout.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_blocages_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

// ------------------------------------------------------------
//  Données (créées en superutilisateur, donc hors policies)
// ------------------------------------------------------------
const MOI = id(1); // bloque
const LUI = id(2); // bloqué
const TIERS = id(3); // ni l'un ni l'autre

for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [LUI, 'lui'],
  [TIERS, 'tiers'],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}
// Profils publics : seul le blocage peut cacher quelque chose.
await db.query(`update public.profils set est_prive = false where id = any($1)`, [[MOI, LUI, TIERS]]);
// On se suit l'un l'autre.
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte'), ($2, $1, 'accepte')`,
  [MOI, LUI],
);
const RESTO = (
  await db.query(`insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`, [
    TIERS,
  ])
).rows[0].id;

async function moment(auteur, photo = null) {
  const r = await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, photo_url)
     values ($1, $2, 'publie', 'tout_le_monde', $3) returning id`,
    [auteur, RESTO, photo],
  );
  return r.rows[0].id;
}
const photoLui = `${LUI}/photo.jpg`;
const monMoment = await moment(MOI);
const sonMoment = await moment(LUI, photoLui);
const momentTiers = await moment(TIERS);
await db.query(`insert into storage.objects (bucket_id, name) values ('souvenirs', $1)`, [photoLui]);
await db.query(`grant select, insert on storage.objects to authenticated`);

// Sous le moment du tiers : un commentaire et un j'aime de chacun.
for (const uid of [MOI, LUI]) {
  await db.query(`insert into public.commentaires (souvenir_id, auteur_id, texte) values ($1, $2, 'Miam')`, [
    momentTiers,
    uid,
  ]);
  await db.query(`insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`, [momentTiers, uid]);
}
// Il m'a demandé un avis, et m'a tagué dans son moment (de quoi me le
// suggérer).
await db.query(
  `insert into public.demandes_avis (demandeur_id, destinataire_id, restaurant_id, message) values ($1, $2, $3, 'On y va ?')`,
  [LUI, MOI, RESTO],
);
await db.query(`insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`, [sonMoment, MOI]);
// Je l'ai tagué dans un de mes moments, avec le tiers ; le tiers l'a
// tagué dans le sien.
const monMomentTague = await moment(MOI);
await db.query(`insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2), ($1, $3), ($4, $2)`, [
  monMomentTague,
  LUI,
  TIERS,
  momentTiers,
]);

// Chacun a une liste publique, avec un restaurant.
async function liste(auteur) {
  const r = await db.query(
    `insert into public.listes (auteur_id, nom, publique) values ($1, 'Mes adresses', true) returning id`,
    [auteur],
  );
  await db.query(`insert into public.listes_restaurants (liste_id, restaurant_id, rang) values ($1, $2, 0)`, [
    r.rows[0].id,
    RESTO,
  ]);
  return r.rows[0].id;
}
const maListe = await liste(MOI);
const saListe = await liste(LUI);

// ------------------------------------------------------------
//  Lectures
// ------------------------------------------------------------
const voitMoment = async (uid, souvenir) =>
  (await lu(uid, `select id from public.souvenirs where id = $1`, [souvenir])).rows.length === 1;
const auteursDesCommentaires = async (uid) =>
  (await lu(uid, `select auteur_id from public.commentaires where souvenir_id = $1 order by auteur_id`, [momentTiers]))
    .rows.map((l) => l.auteur_id);
const auteursDesJaime = async (uid) =>
  (await lu(uid, `select profil_id from public.reactions where souvenir_id = $1 order by profil_id`, [momentTiers]))
    .rows.map((l) => l.profil_id);
const voitListe = async (uid, l) =>
  (await lu(uid, `select id from public.listes where id = $1`, [l])).rows.length === 1 &&
  (await lu(uid, `select id from public.listes_restaurants where liste_id = $1`, [l])).rows.length === 1;
const tous = async () =>
  (
    await db.query(
      `select souvenir_id, profil_id from public.souvenirs_amis_tagues where profil_id = any($1) order by souvenir_id, profil_id`,
      [[MOI, LUI, TIERS]],
    )
  ).rows.map((l) => `${l.souvenir_id}:${l.profil_id}`);
const tag = (souvenir, profil) => `${souvenir}:${profil}`;
const suggeres = async (uid) =>
  (await lu(uid, `select profil_id from public.suggestions_amis()`)).rows.map((l) => l.profil_id);

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
console.log('\nAvant le blocage');

await test('chacun voit les moments, commentaires et j’aime de l’autre', async () => {
  assert.ok(await voitMoment(MOI, sonMoment));
  assert.ok(await voitMoment(LUI, monMoment));
  assert.deepEqual(await auteursDesCommentaires(MOI), [MOI, LUI]);
  assert.deepEqual(await auteursDesJaime(LUI), [MOI, LUI]);
});

await test('chacun voit la liste publique de l’autre', async () => {
  assert.ok(await voitListe(MOI, saListe));
  assert.ok(await voitListe(LUI, maListe));
});

await test('il m’est suggéré (il m’a tagué)', async () => {
  // Je le suis déjà : on retire mon abonnement le temps du test.
  await db.query(`delete from public.abonnements where suiveur_id = $1 and suivi_id = $2`, [MOI, LUI]);
  assert.ok((await suggeres(MOI)).includes(LUI));
  await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, LUI]);
});

console.log('\nBloquer');

// Comme l'app (`AbonnementServiceSupabase.bloquer`), dans cet ordre.
await test('je me retire de ses moments, puis je le bloque', async () => {
  const chezLui = (
    await lu(
      MOI,
      `select t.souvenir_id from public.souvenirs_amis_tagues t
       join public.souvenirs s on s.id = t.souvenir_id
       where t.profil_id = $1 and s.auteur_id = $2`,
      [MOI, LUI],
    )
  ).rows.map((l) => l.souvenir_id);
  assert.deepEqual(chezLui, [sonMoment]);
  const retires = await lu(
    MOI,
    `delete from public.souvenirs_amis_tagues where profil_id = $1 and souvenir_id = any($2::uuid[]) returning souvenir_id`,
    [MOI, chezLui],
  );
  assert.equal(retires.rows.length, 1);
  reussit(await lu(MOI, `insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [MOI, LUI]));
});

await test('une fois bloqué, je ne pourrais plus m’en retirer (d’où l’ordre)', async () => {
  await db.query(`insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`, [sonMoment, MOI]);
  await lu(MOI, `delete from public.souvenirs_amis_tagues where profil_id = $1 and souvenir_id = $2`, [MOI, sonMoment]);
  assert.ok((await tous()).includes(tag(sonMoment, MOI)), 'le tag est resté');
  await db.query(`delete from public.souvenirs_amis_tagues where souvenir_id = $1 and profil_id = $2`, [sonMoment, MOI]);
});

await test('ni pour un autre, ni moi-même', async () => {
  refuse(await lu(MOI, `insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [TIERS, LUI]), '42501');
  refuse(await lu(MOI, `insert into public.blocages (bloqueur_id, bloque_id) values ($1, $1)`, [MOI]), '23514');
});

await test('il ne sait pas que je l’ai bloqué, et ne peut pas l’effacer', async () => {
  const vus = await lu(LUI, `select * from public.blocages`);
  assert.equal(vus.rows.length, 0);
  const efface = await lu(LUI, `delete from public.blocages where bloque_id = $1 returning id`, [LUI]);
  assert.equal(efface.rows.length, 0);
  assert.equal((await db.query(`select count(*)::int n from public.blocages`)).rows[0].n, 1);
});

console.log('\nCe qui disparaît, dans les deux sens');

await test('nos moments, même en se suivant encore', async () => {
  assert.equal(await voitMoment(MOI, sonMoment), false);
  assert.equal(await voitMoment(LUI, monMoment), false);
  assert.ok(await voitMoment(TIERS, sonMoment), 'le tiers voit toujours');
});

await test('nos listes publiques et leurs restaurants', async () => {
  assert.equal(await voitListe(MOI, saListe), false);
  assert.equal(await voitListe(LUI, maListe), false);
  assert.ok(await voitListe(TIERS, saListe), 'le tiers voit toujours');
  assert.ok(await voitListe(LUI, saListe), 'chacun voit toujours la sienne');
});

await test('il ne peut plus enregistrer ma liste', async () => {
  refuse(
    await lu(LUI, `insert into public.listes_enregistrees (profil_id, liste_id) values ($1, $2)`, [LUI, maListe]),
    '42501',
  );
});

await test('sa photo', async () => {
  const r = await lu(MOI, `select name from storage.objects where name = $1`, [photoLui]);
  assert.equal(r.rows.length, 0);
});

await test('nos commentaires et j’aime sous le moment d’un autre', async () => {
  assert.deepEqual(await auteursDesCommentaires(MOI), [MOI]);
  assert.deepEqual(await auteursDesCommentaires(LUI), [LUI]);
  assert.deepEqual(await auteursDesJaime(MOI), [MOI]);
  assert.deepEqual(await auteursDesCommentaires(TIERS), [MOI, LUI], 'le tiers voit tout');
});

await test('sa demande d’avis', async () => {
  const r = await lu(MOI, `select id from public.demandes_avis where destinataire_id = $1`, [MOI]);
  assert.equal(r.rows.length, 0);
});

await test('il ne m’est plus suggéré', async () => {
  await db.query(`delete from public.abonnements where suiveur_id = $1 and suivi_id = $2`, [MOI, LUI]);
  assert.equal((await suggeres(MOI)).includes(LUI), false);
  await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, LUI]);
});

console.log('\nCe qui ne passe plus');

await test('il ne peut plus commenter ni aimer mon moment', async () => {
  refuse(
    await lu(LUI, `insert into public.commentaires (souvenir_id, auteur_id, texte) values ($1, $2, 'Hé')`, [
      monMoment,
      LUI,
    ]),
    '42501',
  );
  refuse(await lu(LUI, `insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`, [monMoment, LUI]), '42501');
});

await test('l’app retire nos abonnements, puis personne ne peut suivre l’autre', async () => {
  const retires = await lu(
    MOI,
    `delete from public.abonnements
     where (suiveur_id = $1 and suivi_id = $2) or (suiveur_id = $2 and suivi_id = $1)
     returning suiveur_id`,
    [MOI, LUI],
  );
  assert.equal(retires.rows.length, 2);
  const suivre = `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`;
  refuse(await lu(LUI, suivre, [LUI, MOI]), '42501');
  refuse(await lu(MOI, suivre, [MOI, LUI]), '42501');
});

await test('l’app retire ses tags sur mes moments, et seulement ceux-là', async () => {
  const retires = await lu(MOI, `delete from public.souvenirs_amis_tagues where profil_id = $1 returning souvenir_id`, [LUI]);
  assert.deepEqual(
    retires.rows.map((l) => l.souvenir_id),
    [monMomentTague],
  );
  const restent = await tous();
  assert.ok(!restent.includes(tag(monMomentTague, LUI)), 'lui, sur mon moment');
  assert.ok(!restent.includes(tag(sonMoment, MOI)), 'moi, sur son moment');
  assert.ok(restent.includes(tag(monMomentTague, TIERS)), 'le tiers reste sur mon moment');
  assert.ok(restent.includes(tag(momentTiers, LUI)), 'il reste sur le moment du tiers');
});

await test('personne ne peut taguer l’autre', async () => {
  const taguer = `insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`;
  const [nouveauSien] = (
    await db.query(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite) values ($1, $2, 'publie', 'tout_le_monde') returning id`,
      [LUI, RESTO],
    )
  ).rows.map((l) => l.id);
  refuse(await lu(LUI, taguer, [nouveauSien, MOI]), '42501');
  refuse(await lu(MOI, taguer, [monMoment, LUI]), '42501');
  reussit(await lu(MOI, taguer, [monMoment, TIERS]));
});

console.log('\nDébloquer');

await test('je le débloque : ses moments reviennent', async () => {
  const r = await lu(MOI, `delete from public.blocages where bloque_id = $1 returning id`, [LUI]);
  assert.equal(r.rows.length, 1);
  assert.ok(await voitMoment(MOI, sonMoment));
  assert.ok(await voitListe(MOI, saListe));
  assert.deepEqual(await auteursDesCommentaires(MOI), [MOI, LUI]);
  reussit(
    await lu(LUI, `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [LUI, MOI]),
  );
});

await test('sans compte, la fonction est fermée', async () => {
  refuse(await en('anon', null, `select public.bloque_avec($1)`, [LUI]), '42501');
});

bilan();
