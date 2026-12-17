// Test PGlite des images des listes (migrations
// 20261211010000_images_des_listes.sql, 20261215000000_couvertures_des_listes.sql,
// 20261215010000_sans_photos_de_villes.sql) : la couverture d'une liste
// n'est modifiée que par son auteur, celle prise dans le téléphone se
// dépose dans son dossier et se voit par qui voit la liste ;
// `adresses_de_liste` ne rend que ce que `peut_voir_souvenir` laisse
// voir ; la table des photos de villes est partie.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_images_listes_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const [ALICE, BRUNO, CHLOE, DIANE] = [id(1), id(2), id(3), id(4)];
for (const [uid, pseudo, prive] of [
  [ALICE, 'alice', false],
  [BRUNO, 'bruno', false],
  [CHLOE, 'chloe', true],
  [DIANE, 'diane', false],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo, est_prive) values ($1, $2, $3)
     on conflict (id) do update set pseudo = excluded.pseudo, est_prive = excluded.est_prive`,
    [uid, pseudo, prive],
  );
}
// Alice suit Bruno et Chloé ; personne ne suit Diane, que personne ne connaît.
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte'), ($1, $3, 'accepte')`,
  [ALICE, BRUNO, CHLOE],
);

const resto = async (nom, ville = 'Liège') =>
  (await un(
    `insert into public.restaurants (nom, ville, latitude, longitude, categories, cree_par)
     values ($1, $2, 50.64, 5.57, array['Brasserie'], $3) returning id`,
    [nom, ville, ALICE],
  )).id;
const BIBO = await resto('Bibo');
const TUTTARA = await resto('Tuttara');
const VIDE = await resto('Personne');

const moment = async (auteur, restaurant, { photo = null, jour = '2026-12-01', emotion = '😍', visibilite = 'tout_le_monde' } = {}) =>
  (await un(
    `insert into public.souvenirs (auteur_id, restaurant_id, photo_url, emotion, moment, date_visite, statut, visibilite)
     values ($1, $2, $3, $4, 'soir', $5, 'publie', $6) returning id`,
    [auteur, restaurant, photo, emotion, jour, visibilite],
  )).id;
const aimer = (souvenir, ...qui) =>
  Promise.all(qui.map((p) => db.query(`insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`, [souvenir, p])));

const ancienne = await moment(ALICE, BIBO, { photo: 'a/aimee.jpg', jour: '2026-01-01' });
await moment(ALICE, BIBO, { photo: 'a/recente.jpg', jour: '2026-12-01', emotion: '🙂' });
await aimer(ancienne, BRUNO, CHLOE);
await moment(ALICE, TUTTARA, { photo: 'a/secrete.jpg', visibilite: 'seulement' });
await moment(BRUNO, BIBO, { photo: 'b/bibo.jpg', emotion: '🤩' });
await moment(CHLOE, BIBO, { photo: 'c/bibo.jpg' });
await moment(DIANE, BIBO, { photo: 'd/bibo.jpg' });

const adresses = async (moi, profil, ...restos) => {
  const r = await lu(moi, `select * from public.adresses_de_liste($1, $2)`, [profil, restos]);
  reussit(r);
  return new Map(r.rows.map((l) => [l.restaurant_id, l]));
};

console.log('\nCe que montre une liste');
await test('la photo la plus aimée, pas la plus récente', async () => {
  const l = (await adresses(ALICE, ALICE, BIBO)).get(BIBO);
  assert.equal(l.photo, 'a/aimee.jpg');
  assert.equal(l.jaime, 2);
  assert.deepEqual(l.ressentis, ['🙂', '😍']);
});
await test('mes abonnements seulement, jamais un inconnu ni moi', async () => {
  const l = (await adresses(ALICE, ALICE, BIBO)).get(BIBO);
  assert.equal(l.proches, 2);
  assert.deepEqual([...l.visages_pseudos].sort(), ['bruno', 'chloe']);
});
await test('la photo dit sa publication, et chaque tête son compte', async () => {
  const l = (await adresses(ALICE, ALICE, BIBO)).get(BIBO);
  assert.equal(l.souvenir, ancienne);
  assert.equal(l.visages_ids.length, l.visages_pseudos.length);
  const parPseudo = Object.fromEntries(l.visages_pseudos.map((p, i) => [p, l.visages_ids[i]]));
  assert.deepEqual(parPseudo, { bruno: BRUNO, chloe: CHLOE });
});
await test('une adresse où personne n’est allé reste là, sans photo', async () => {
  const l = (await adresses(ALICE, ALICE, VIDE)).get(VIDE);
  assert.equal(l.photo, null);
  assert.equal(l.proches, 0);
  assert.deepEqual(l.categories, ['Brasserie']);
});
await test('un moment « Seulement… » se voit chez soi, pas chez les autres', async () => {
  assert.equal((await adresses(ALICE, ALICE, TUTTARA)).get(TUTTARA).photo, 'a/secrete.jpg');
  const l = (await adresses(DIANE, ALICE, TUTTARA)).get(TUTTARA);
  assert.equal(l.photo, null);
  assert.deepEqual(l.ressentis, []);
});
await test('un profil privé que je ne suis pas ne montre rien', async () => {
  const l = (await adresses(DIANE, CHLOE, BIBO)).get(BIBO);
  assert.equal(l.photo, null);
  assert.deepEqual(l.ressentis, []);
  assert.equal(l.proches, 0);
});
await test('un compte bloqué ne montre rien', async () => {
  await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [ALICE, DIANE]);
  const l = (await adresses(DIANE, ALICE, BIBO)).get(BIBO);
  assert.equal(l.photo, null);
  await db.query(`delete from public.blocages`);
});
await test('refusée sans compte', async () => {
  refuse(await en('anon', null, `select * from public.adresses_de_liste($1, $2)`, [ALICE, [BIBO]]), '42501');
});

console.log('\nLa couverture d’une liste');
const { id: LISTE } = await un(
  `insert into public.listes (auteur_id, nom, publique) values ($1, 'Dimanche', true) returning id`,
  [ALICE],
);
await test('son auteur choisit ses photos', async () => {
  const r = await lu(ALICE, `update public.listes set couverture = $1 where id = $2`, [['a/aimee.jpg', 'a/recente.jpg'], LISTE]);
  reussit(r);
  assert.equal(r.nb, 1);
});
await test('trois au plus, et pas de chemins sans fin', async () => {
  refuse(await lu(ALICE, `update public.listes set couverture = $1 where id = $2`, [['1', '2', '3', '4'], LISTE]), '23514');
  refuse(await lu(ALICE, `update public.listes set couverture = $1 where id = $2`, [['x'.repeat(1000)], LISTE]), '23514');
});
await test('personne d’autre', async () => {
  const r = await lu(BRUNO, `update public.listes set couverture = '{}' where id = $1`, [LISTE]);
  reussit(r);
  assert.equal(r.nb, 0);
});

console.log('\nUne couverture prise dans le téléphone');
// Comme dans la vraie base : la RLS décide, les droits sont donnés.
await db.query(`grant select, insert, delete on storage.objects to authenticated`);
const { id: PRIVEE } = await un(
  `insert into public.listes (auteur_id, nom, publique) values ($1, 'Envie à deux', false) returning id`,
  [ALICE],
);
const { id: DE_BRUNO } = await un(
  `insert into public.listes (auteur_id, nom, publique) values ($1, 'Brunchs', true) returning id`,
  [BRUNO],
);
const deposer = (qui, chemin) =>
  lu(qui, `insert into storage.objects (bucket_id, name, owner) values ('couvertures', $1, $2)`, [chemin, qui]);
const voir = (qui, chemin) =>
  lu(qui, `select name from storage.objects where bucket_id = 'couvertures' and name = $1`, [chemin]);
const PUBLIQUE_JPG = `${ALICE}/${LISTE}/a.jpg`;
const PRIVEE_JPG = `${ALICE}/${PRIVEE}/b.jpg`;
await test('l’auteur dépose dans son dossier, pour sa liste', async () => {
  reussit(await deposer(ALICE, PUBLIQUE_JPG));
  reussit(await deposer(ALICE, PRIVEE_JPG));
});
await test('jamais dans le dossier d’un autre, ni pour la liste d’un autre', async () => {
  refuse(await deposer(BRUNO, `${ALICE}/${LISTE}/x.jpg`), '42501');
  refuse(await deposer(ALICE, `${ALICE}/${DE_BRUNO}/x.jpg`), '42501');
  refuse(await deposer(ALICE, `${BRUNO}/${DE_BRUNO}/x.jpg`), '42501');
  refuse(await deposer(ALICE, `${ALICE}/pas-une-liste/x.jpg`), '42501');
});
await test('qui voit la liste voit sa couverture', async () => {
  for (const qui of [ALICE, BRUNO, DIANE]) {
    const r = await voir(qui, PUBLIQUE_JPG);
    reussit(r);
    assert.equal(r.rows.length, 1, qui);
  }
});
await test('une liste privée : son auteur seul', async () => {
  assert.equal((await voir(ALICE, PRIVEE_JPG)).rows.length, 1);
  assert.equal((await voir(BRUNO, PRIVEE_JPG)).rows.length, 0);
});
await test('un compte bloqué ne la voit plus', async () => {
  await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [ALICE, DIANE]);
  assert.equal((await voir(DIANE, PUBLIQUE_JPG)).rows.length, 0);
  await db.query(`delete from public.blocages where bloqueur_id = $1 and bloque_id = $2`, [ALICE, DIANE]);
});
await test('sans compte, rien', async () => {
  refuse(await en('anon', null, `select name from storage.objects where bucket_id = 'couvertures'`), '42501');
});
await test('son auteur la retire, personne d’autre', async () => {
  const autre = await lu(BRUNO, `delete from storage.objects where bucket_id = 'couvertures' and name = $1`, [PUBLIQUE_JPG]);
  reussit(autre);
  assert.equal(autre.nb, 0);
  const sienne = await lu(ALICE, `delete from storage.objects where bucket_id = 'couvertures' and name = $1`, [PUBLIQUE_JPG]);
  reussit(sienne);
  assert.equal(sienne.nb, 1);
});
await test('le chemin d’une couverture tient dans la liste', async () => {
  reussit(await lu(ALICE, `update public.listes set couverture = $1 where id = $2`, [[`couvertures/${PRIVEE_JPG}`, 'a/aimee.jpg'], PRIVEE]));
});

console.log('\nPlus de photos de villes');
await test('leur table est partie', async () => {
  const r = await un(`select to_regclass('public.villes_photos') as t`);
  assert.equal(r.t, null);
});

bilan();
