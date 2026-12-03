// Test PGlite du tampon « Découvert par » (migration
// 20261202000000_decouverte_restaurant.sql) : le premier moment publié
// dans un restaurant, jamais un souvenir ni un lieu personnel ; son auteur
// seulement si je peux voir ce moment, sinon l'année seule ; jamais ce qui
// ne m'est pas adressé, ni un compte bloqué.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_decouverte_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const [MOI, AMI, PRIVE, INCONNU, BLOQUE, FAN] = [1, 2, 3, 4, 5, 6].map(id);
for (const [i, uid] of [MOI, AMI, PRIVE, INCONNU, BLOQUE, FAN].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, `personne${i}`],
  );
}
await db.query(`update public.profils set est_prive = (id = $1)`, [PRIVE]);
await db.query(`update public.profils set photo_url = 'portrait.jpg' where id = $1`, [AMI]);
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, AMI]);
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [FAN, PRIVE]);
await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [BLOQUE, MOI]);

let n = 0;
const resto = async (prive = false) =>
  (
    await un(
      prive
        ? `insert into public.restaurants (nom, ville, cree_par, prive, genre) values ($1, '', $2, true, 'domicile') returning id`
        : `insert into public.restaurants (nom, ville, latitude, longitude, cree_par) values ($1, 'Liège', 50.64, 5.57, $2) returning id`,
      [`Resto ${++n}`, MOI],
    )
  ).id;
// Un moment publié le [jour] de mars 2026 (l'ordre des moments).
const moment = async (auteur, restaurant, jour, { visibilite = 'tout_le_monde', souvenir = false, annee = 2026 } = {}) =>
  (
    await un(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite, est_souvenir, photo_url, cree_le)
       values ($1, $2, 'publie', $3, $4::text::date, $5, $6, $4::text::timestamptz) returning id`,
      [auteur, restaurant, visibilite, `${annee}-03-${String(jour).padStart(2, '0')}`, souvenir, souvenir ? 'souvenir.jpg' : null],
    )
  ).id;
const adresser = (souvenir, profil) =>
  db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [souvenir, profil]);
const tampon = async (restaurant, qui = MOI) =>
  (await lu(qui, `select auteur, pseudo, photo_url, annee, mois from public.decouverte_restaurant($1)`, [restaurant])).rows;

console.log('\nLe premier moment');
await test('personne n’y est allé : rien', async () => {
  assert.deepEqual(await tampon(await resto()), []);
});
await test('un souvenir ajouté après coup ne compte pas', async () => {
  const r = await resto();
  await moment(AMI, r, 1, { souvenir: true, annee: 2023 });
  assert.deepEqual(await tampon(r), []);
  await moment(INCONNU, r, 9);
  assert.deepEqual(await tampon(r), [{ auteur: INCONNU, pseudo: 'personne3', photo_url: null, annee: 2026, mois: 3 }]);
});
await test('le premier publié, avec son pseudo et sa photo', async () => {
  const r = await resto();
  await moment(INCONNU, r, 8);
  await moment(AMI, r, 2);
  await moment(MOI, r, 5);
  assert.deepEqual(await tampon(r), [{ auteur: AMI, pseudo: 'personne1', photo_url: 'portrait.jpg', annee: 2026, mois: 3 }]);
});
await test('moi le premier', async () => {
  const r = await resto();
  await moment(MOI, r, 1, { visibilite: 'seulement' });
  await moment(AMI, r, 2);
  assert.equal((await tampon(r))[0].auteur, MOI);
});
await test('un compte privé que je ne suis pas : l’année, sans nom ni mois ; ses abonnés le voient', async () => {
  const r = await resto();
  await moment(PRIVE, r, 1);
  await moment(AMI, r, 2);
  assert.deepEqual(await tampon(r), [{ auteur: null, pseudo: null, photo_url: null, annee: 2026, mois: null }]);
  assert.equal((await tampon(r, FAN))[0].auteur, PRIVE);
});
await test('un « Seulement… » ne compte que s’il m’est adressé', async () => {
  const r = await resto();
  const cache = await moment(INCONNU, r, 1, { visibilite: 'seulement' });
  await moment(AMI, r, 2);
  assert.equal((await tampon(r))[0].auteur, AMI);
  await adresser(cache, MOI);
  assert.equal((await tampon(r))[0].auteur, INCONNU);
});
await test('un « Sauf… » qui m’exclut ne compte pas', async () => {
  const r = await resto();
  const sauf = await moment(INCONNU, r, 1, { visibilite: 'sauf' });
  await adresser(sauf, MOI);
  await moment(AMI, r, 2);
  assert.equal((await tampon(r))[0].auteur, AMI);
});
await test('un compte bloqué, dans un sens ou dans l’autre, ne compte pas', async () => {
  const r = await resto();
  await moment(BLOQUE, r, 1);
  await moment(AMI, r, 2);
  assert.equal((await tampon(r))[0].auteur, AMI);
  assert.equal((await tampon(r, BLOQUE))[0].auteur, BLOQUE);
});
await test('jamais un lieu personnel', async () => {
  const r = await resto(true);
  await moment(MOI, r, 1);
  assert.deepEqual(await tampon(r), []);
});
await test('fermé sans compte', async () => {
  refuse(await en('anon', null, `select * from public.decouverte_restaurant($1)`, [await resto()]), '42501');
});

bilan();
