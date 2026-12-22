// Test PGlite : le lien d'un enregistrement (migration
// 20261207030000_lien_des_enregistrements.sql). Un enregistrement venu
// d'une publication partagée garde son lien et sa plateforme ; seulement
// un lien web, jamais trop long, une plateforme connue ; personne d'autre
// ne le lit ; un deuxième partage du même restaurant garde le premier.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_lien_enregistrement_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, lu, test, reussit, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const [MOI, AUTRE] = [id(1), id(2)];
for (const [i, uid] of [MOI, AUTRE].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `e${i}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, `compte${i}`]);
}
// L'autre me suit : même ainsi, il ne lit pas mes enregistrements.
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [AUTRE, MOI]);

let n = 0;
const restaurant = async () =>
  (await un(`insert into public.restaurants (nom, ville, cree_par) values ($1, 'Liège', $2) returning id`, [`Resto ${++n}`, MOI])).id;
const enregistrer = (qui, resto, url, plateforme) =>
  lu(qui, `insert into public.restaurants_sauvegardes (restaurant_id, profil_id, source_url, source_plateforme) values ($1, $2, $3, $4)`, [
    resto,
    qui,
    url,
    plateforme,
  ]);
const TIKTOK = 'https://www.tiktok.com/@bibo/video/7300000000000000000';

await test('depuis une publication : le lien et la plateforme sont gardés', async () => {
  const r = await restaurant();
  reussit(await enregistrer(MOI, r, TIKTOK, 'tiktok'));
  const l = await lu(MOI, `select source_url, source_plateforme from public.restaurants_sauvegardes where restaurant_id = $1`, [r]);
  assert.deepEqual(l.rows[0], { source_url: TIKTOK, source_plateforme: 'tiktok' });
});

await test('à la main : sans lien, comme avant', async () => {
  reussit(await enregistrer(MOI, await restaurant(), null, null));
});

await test('jamais autre chose qu’un lien web', async () => {
  for (const url of ['http://www.tiktok.com/x', 'javascript:alert(1)', 'tiktok.com/x', 'https://a b.com', 'https://']) {
    refuse(await enregistrer(MOI, await restaurant(), url, 'tiktok'), '23514');
  }
});

await test('jamais trop long', async () => {
  const long = `https://www.tiktok.com/${'a'.repeat(2048)}`;
  refuse(await enregistrer(MOI, await restaurant(), long, 'tiktok'), '23514');
});

await test('une plateforme connue, et l’un jamais sans l’autre', async () => {
  refuse(await enregistrer(MOI, await restaurant(), TIKTOK, 'myspace'), '23514');
  refuse(await enregistrer(MOI, await restaurant(), TIKTOK, null), '23514');
  refuse(await enregistrer(MOI, await restaurant(), null, 'tiktok'), '23514');
});

await test('personne d’autre ne lit mon lien, même un abonné', async () => {
  const r = await restaurant();
  reussit(await enregistrer(MOI, r, TIKTOK, 'tiktok'));
  const l = await lu(AUTRE, `select source_url from public.restaurants_sauvegardes where restaurant_id = $1`, [r]);
  assert.equal(l.rows.length, 0);
});

await test('le même restaurant chez l’autre : chacun son lien', async () => {
  const r = await restaurant();
  reussit(await enregistrer(MOI, r, TIKTOK, 'tiktok'));
  reussit(await enregistrer(AUTRE, r, 'https://www.instagram.com/reel/abc/', 'instagram'));
  const l = await lu(AUTRE, `select source_url from public.restaurants_sauvegardes where restaurant_id = $1`, [r]);
  assert.deepEqual(l.rows, [{ source_url: 'https://www.instagram.com/reel/abc/' }]);
});

await test('un deuxième partage du même restaurant garde le premier lien', async () => {
  const r = await restaurant();
  reussit(await enregistrer(MOI, r, TIKTOK, 'tiktok'));
  refuse(await enregistrer(MOI, r, 'https://youtube.com/shorts/x', 'youtube'), '23505');
  refuse(
    await lu(MOI, `update public.restaurants_sauvegardes set source_url = 'https://youtube.com/shorts/x' where restaurant_id = $1`, [r]),
    '42501',
  );
  const l = await un(`select source_url from public.restaurants_sauvegardes where restaurant_id = $1 and profil_id = $2`, [r, MOI]);
  assert.equal(l.source_url, TIKTOK);
});

await test('jamais au nom d’un autre', async () => {
  const r = await restaurant();
  refuse(
    await lu(AUTRE, `insert into public.restaurants_sauvegardes (restaurant_id, profil_id, source_url, source_plateforme) values ($1, $2, $3, 'tiktok')`, [
      r,
      MOI,
      TIKTOK,
    ]),
    '42501',
  );
});

bilan();
