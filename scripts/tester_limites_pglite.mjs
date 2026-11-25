// Test PGlite des limites d'écriture (migration 20261125000000_limites_ecriture.sql) :
// au-delà d'un nombre de lignes récentes, l'insertion est refusée ; un
// envoi groupé ne passe pas dessous ; une date inventée est refusée ;
// le temps rend la main ; les autres comptes ne sont pas touchés.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_limites_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

// ------------------------------------------------------------
//  Données (créées en superutilisateur, donc hors limites)
// ------------------------------------------------------------
const MOI = id(1);
const AUTRE = id(2);
const AMIE = id(3); // suivie par MOI, reçoit ses demandes d'avis
// Des comptes publics à suivre.
const comptes = Array.from({ length: 60 }, (_, i) => id(1000 + i));

for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [AUTRE, 'autre'],
  [AMIE, 'amie'],
  ...comptes.map((c, i) => [c, `compte${i}`]),
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}
// Un profil est privé par défaut : les comptes à suivre sont publics.
await db.query(`update public.profils set est_prive = false where id = any($1)`, [comptes]);
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`,
  [MOI, AMIE],
);
const RESTO = (
  await db.query(
    `insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`,
    [AMIE],
  )
).rows[0].id;

/** [n] moments publics de [auteur], créés hors limites. */
async function moments(auteur, n) {
  const r = await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite)
     select $1, $2, 'publie', 'tout_le_monde' from generate_series(1, $3::int)
     returning id`,
    [auteur, RESTO, n],
  );
  return r.rows.map((l) => l.id);
}
const [monMoment] = await moments(MOI, 1);
const [sonMoment] = await moments(AUTRE, 1);

/** Vieillit les lignes de [table] écrites par [uid] (colonne [qui]). */
const vieillir = (table, qui, uid, intervalle) =>
  db.query(
    `update public.${table} set cree_le = cree_le - interval '${intervalle}' where ${qui} = $1`,
    [uid],
  );

/** Écrit [n] fois, chaque fois dans sa propre requête ; rend le dernier essai. */
async function nFois(n, uid, sql, params = (i) => []) {
  let r;
  for (let i = 0; i < n; i++) {
    r = await lu(uid, sql, params(i));
    reussit(r);
  }
  return r;
}

const commenter = `insert into public.commentaires (souvenir_id, auteur_id, texte) values ($1, $2, 'Miam')`;

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
console.log('\nCommentaires (30 par 10 minutes)');

await test('30 commentaires passent, le 31ᵉ est refusé', async () => {
  await nFois(30, MOI, commenter, () => [monMoment, MOI]);
  refuse(await lu(MOI, commenter, [monMoment, MOI]), '42501');
});

await test("un autre compte n'est pas touché", async () => {
  reussit(await lu(AUTRE, commenter, [sonMoment, AUTRE]));
});

await test('dix minutes plus tard, ça repasse', async () => {
  await vieillir('commentaires', 'auteur_id', MOI, '11 minutes');
  reussit(await lu(MOI, commenter, [monMoment, MOI]));
});

await test("un envoi groupé ne passe pas sous la limite", async () => {
  const [autreMoment] = await moments(AUTRE, 1);
  const groupe = (n) =>
    lu(
      AUTRE,
      `insert into public.commentaires (souvenir_id, auteur_id, texte)
       select $1, $2, 'Miam' from generate_series(1, ${n})`,
      [autreMoment, AUTRE],
    );
  refuse(await groupe(40), '42501');
  const { rows } = await db.query(
    `select count(*)::int as n from public.commentaires where souvenir_id = $1`,
    [autreMoment],
  );
  assert.equal(rows[0].n, 0, 'rien du lot refusé ne reste');
  reussit(await groupe(10));
});

await test('une date inventée est refusée (ancienne ou future)', async () => {
  for (const date of ["now() - interval '1 hour'", "now() + interval '1 hour'"]) {
    refuse(
      await lu(
        AUTRE,
        `insert into public.commentaires (souvenir_id, auteur_id, texte, cree_le)
         values ($1, $2, 'Miam', ${date})`,
        [sonMoment, AUTRE],
      ),
      '42501',
    );
  }
});

console.log("\nJ'aime (120 par 10 minutes)");

await test('120 j’aime passent, le 121ᵉ est refusé', async () => {
  const cibles = await moments(AMIE, 121);
  const aimer = `insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`;
  await nFois(120, MOI, aimer, (i) => [cibles[i], MOI]);
  refuse(await lu(MOI, aimer, [cibles[120], MOI]), '42501');
});

await test('120 j’aime sur des commentaires, pas un de plus', async () => {
  const { rows } = await db.query(
    `insert into public.commentaires (souvenir_id, auteur_id, texte)
     select $1, $2, 'Hors limite' from generate_series(1, 121) returning id`,
    [monMoment, AMIE],
  );
  const aimer = `insert into public.commentaires_reactions (commentaire_id, profil_id) values ($1, $2)`;
  await nFois(120, MOI, aimer, (i) => [rows[i].id, MOI]);
  refuse(await lu(MOI, aimer, [rows[120].id, MOI]), '42501');
});

console.log('\nAbonnements, demandes d’avis, lieux, moments (par heure)');

await test('50 abonnements passent, le 51ᵉ est refusé', async () => {
  const suivre = `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`;
  await nFois(50, AUTRE, suivre, (i) => [AUTRE, comptes[i]]);
  refuse(await lu(AUTRE, suivre, [AUTRE, comptes[50]]), '42501');
});

await test('30 demandes d’avis passent, la 31ᵉ est refusée', async () => {
  const demander = `insert into public.demandes_avis (demandeur_id, destinataire_id, restaurant_id, message)
                    values ($1, $2, $3, 'On y va ?')`;
  await nFois(30, MOI, demander, () => [MOI, AMIE, RESTO]);
  refuse(await lu(MOI, demander, [MOI, AMIE, RESTO]), '42501');
});

await test('20 lieux créés passent, le 21ᵉ est refusé', async () => {
  const creer = `insert into public.restaurants (nom, ville, cree_par) values ($1, 'Liège', $2)`;
  await nFois(20, MOI, creer, (i) => [`Lieu ${i}`, MOI]);
  refuse(await lu(MOI, creer, ['Lieu de trop', MOI]), '42501');
});

await test('100 moments passent, le 101ᵉ est refusé', async () => {
  const publier = `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite)
                   values ($1, $2, 'publie', 'tout_le_monde')`;
  // MOI a déjà un moment, créé hors limites mais compté.
  await nFois(99, MOI, publier, () => [MOI, RESTO]);
  refuse(await lu(MOI, publier, [MOI, RESTO]), '42501');
});

console.log("\nMessages à l'équipe (5 par heure, 20 par jour)");

await test('5 par heure, puis 20 sur la journée', async () => {
  const ecrire = `insert into public.retours (auteur_id, type, texte) values ($1, 'bug', 'Ça plante')`;
  await nFois(5, AUTRE, ecrire, () => [AUTRE]);
  refuse(await lu(AUTRE, ecrire, [AUTRE]), '42501');
  for (let heure = 0; heure < 3; heure++) {
    await vieillir('retours', 'auteur_id', AUTRE, '61 minutes');
    await nFois(5, AUTRE, ecrire, () => [AUTRE]);
  }
  await vieillir('retours', 'auteur_id', AUTRE, '61 minutes');
  refuse(await lu(AUTRE, ecrire, [AUTRE]), '42501');
});

console.log('\nFichiers (200 par heure, 600 par jour)');

await db.query(`grant select, insert on storage.objects to authenticated`);
const deposer = (uid, n) =>
  lu(uid, `insert into storage.objects (bucket_id, name) values ('souvenirs', $1)`, [
    `${uid}/photo-${n}.jpg`,
  ]);

await test('200 photos passent, la 201ᵉ est refusée', async () => {
  for (let n = 0; n < 200; n++) reussit(await deposer(MOI, n));
  refuse(await deposer(MOI, 200), '42501');
  reussit(await deposer(AUTRE, 0));
});

await test('600 sur la journée, même étalées', async () => {
  await db.query(
    `update storage.objects set created_at = created_at - interval '61 minutes' where name like $1`,
    [`${MOI}/%`],
  );
  for (let n = 200; n < 400; n++) reussit(await deposer(MOI, n));
  await db.query(
    `update storage.objects set created_at = created_at - interval '61 minutes' where name like $1`,
    [`${MOI}/%`],
  );
  for (let n = 400; n < 600; n++) reussit(await deposer(MOI, n));
  await db.query(
    `update storage.objects set created_at = created_at - interval '61 minutes' where name like $1`,
    [`${MOI}/%`],
  );
  refuse(await deposer(MOI, 600), '42501');
});

await test('photos de profil : JPEG de 2 Mo au plus', async () => {
  const { rows } = await db.query(
    `select file_size_limit, allowed_mime_types from storage.buckets where id = 'avatars'`,
  );
  assert.equal(Number(rows[0].file_size_limit), 2097152);
  assert.deepEqual(rows[0].allowed_mime_types, ['image/jpeg']);
});

await test('sans compte, la fonction de comptage est fermée', async () => {
  refuse(await en('anon', null, `select public.ecriture_permise('commentaires')`), '42501');
});

bilan();
