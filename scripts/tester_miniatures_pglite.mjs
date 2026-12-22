// Test PGlite des miniatures des photos (migration
// 20261217060000_miniatures_des_photos.sql) : la miniature d'une photo se
// voit exactement comme elle, ni plus ni moins.
//   PGLITE_DIR=… node scripts/tester_miniatures_pglite.mjs
import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, lu, test, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const AUTEUR = id(1);
const [LEA, INCONNU] = [2, 3].map(id);
for (const [i, uid] of [AUTEUR, LEA, INCONNU].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `m${i}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, `mini${i}`]);
}
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [LEA, AUTEUR]);
await db.query(`update public.profils set est_prive = true where id = $1`, [AUTEUR]);
const { id: RESTO } = await un(
  `insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`,
  [AUTEUR],
);
await db.query(`grant select on storage.objects to authenticated`);

const photo = `${AUTEUR}/moment-1/0.jpg`;
const vignette = `${photo}-vignette.jpg`;
const { id: MOMENT } = await un(
  `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, photo_url)
   values ($1, $2, 'publie', 'tout_le_monde', $3) returning id`,
  [AUTEUR, RESTO, photo],
);
// La 2ᵉ photo de l'album (souvenirs_photos) et sa miniature.
const deuxieme = `${AUTEUR}/moment-1/1.jpg`;
await db.query(`insert into public.souvenirs_photos (souvenir_id, chemin, rang) values ($1, $2, 1)`, [MOMENT, deuxieme]);
// Une miniature qui ne correspond à aucune photo gardée en base.
const etrangere = `${AUTEUR}/autre/9.jpg-vignette.jpg`;
for (const nom of [photo, vignette, deuxieme, `${deuxieme}-vignette.jpg`, etrangere]) {
  await db.query(`insert into storage.objects (bucket_id, name) values ('souvenirs', $1)`, [nom]);
}
const lit = async (qui, nom) => {
  const r = await lu(qui, `select count(*)::int as n from storage.objects where bucket_id = 'souvenirs' and name = $1`, [nom]);
  assert.ok(r.ok, r.message);
  return r.rows[0].n === 1;
};

console.log('\nLes miniatures des photos');
await test('qui voit la photo voit sa miniature (aussi celle de l’album)', async () => {
  assert.equal(await lit(LEA, photo), true);
  assert.equal(await lit(LEA, vignette), true);
  assert.equal(await lit(LEA, `${deuxieme}-vignette.jpg`), true);
});
await test('qui ne voit pas la photo ne voit pas sa miniature', async () => {
  assert.equal(await lit(INCONNU, photo), false);
  assert.equal(await lit(INCONNU, vignette), false);
});
await test('une miniature sans photo en base ne se voit pas', async () => {
  assert.equal(await lit(LEA, etrangere), false);
});
await test('l’auteur voit tout son dossier', async () => {
  assert.equal(await lit(AUTEUR, etrangere), true);
});
await test('la photo d’origine d’une miniature', async () => {
  const r = await un(`select public.photo_d_origine($1) as o, public.photo_d_origine($2) as p`, [vignette, photo]);
  assert.equal(r.o, photo);
  assert.equal(r.p, photo);
});
await test('refusée sans compte', async () => {
  const r = await db.query(`select has_function_privilege('anon', 'public.photo_d_origine(text)', 'execute') as a`);
  assert.equal(r.rows[0].a, false);
});

bilan();
