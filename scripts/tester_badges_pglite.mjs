// Test PGlite des chiffres des badges de la fiche (migration
// 20261202010000_badges_fiche.sql) : par restaurant, combien de mes
// abonnements y sont allés, combien y sont retournés, et leurs
// ressentis ; seulement les moments de mes abonnements que je peux voir,
// jamais un souvenir, un lieu personnel, mes propres moments, un
// abonnement en attente ni un compte bloqué.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_badges_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const [MOI, LEA, TOM, PRIVE, ATTENTE, BLOQUE, INCONNU] = [1, 2, 3, 4, 5, 6, 7].map(id);
for (const [i, uid] of [MOI, LEA, TOM, PRIVE, ATTENTE, BLOQUE, INCONNU].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, `personne${i}`],
  );
}
await db.query(`update public.profils set est_prive = false`);
await db.query(`update public.profils set est_prive = true where id = $1`, [PRIVE]);
const suivre = (qui, statut = 'accepte') =>
  db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, $3)`, [MOI, qui, statut]);
await suivre(LEA);
await suivre(TOM);
await suivre(PRIVE);
await suivre(ATTENTE, 'en_attente');
await suivre(BLOQUE);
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
const moment = (auteur, restaurant, { emotion = '😍', souvenir = false, visibilite = 'tout_le_monde' } = {}) =>
  db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite, est_souvenir, photo_url, emotion)
     values ($1, $2, 'publie', $3, '2026-03-01', $4, $5, $6)`,
    [auteur, restaurant, visibilite, souvenir, souvenir ? 'souvenir.jpg' : null, emotion],
  );
const chiffres = async (qui = MOI) =>
  new Map(
    (await lu(qui, `select restaurant, venus, revenus, ressentis from public.restaurants_de_mes_abonnements()`)).rows.map(
      (l) => [l.restaurant, { venus: l.venus, revenus: l.revenus, ressentis: [...l.ressentis].sort() }],
    ),
  );

console.log('\nLes chiffres des badges');
await test('venus, revenus et ressentis de mes abonnements', async () => {
  const r = await resto();
  await moment(LEA, r, { emotion: '🤩' });
  await moment(LEA, r, { emotion: '😍' });
  await moment(TOM, r, { emotion: '🙂' });
  await moment(PRIVE, r, { emotion: null });
  assert.deepEqual((await chiffres()).get(r), { venus: 3, revenus: 1, ressentis: ['😍', '🙂', '🤩'].sort() });
});
await test('jamais un souvenir, ni mes moments, ni un inconnu', async () => {
  const r = await resto();
  await moment(LEA, r, { souvenir: true });
  await moment(MOI, r);
  await moment(INCONNU, r);
  assert.equal((await chiffres()).has(r), false);
});
await test('jamais un abonnement en attente ni un compte bloqué', async () => {
  const r = await resto();
  await moment(ATTENTE, r);
  await moment(BLOQUE, r);
  assert.equal((await chiffres()).has(r), false);
});
await test('jamais un moment qui ne m’est pas adressé', async () => {
  const r = await resto();
  await moment(TOM, r, { visibilite: 'seulement' });
  assert.equal((await chiffres()).has(r), false);
});
await test('jamais un lieu personnel', async () => {
  const r = await resto(true);
  await moment(LEA, r);
  assert.equal((await chiffres()).has(r), false);
});
await test('chacun ses abonnements : un autre ne voit pas les miens', async () => {
  const r = await resto();
  await moment(LEA, r);
  assert.equal((await chiffres(TOM)).has(r), false);
});
await test('fermé sans compte', async () => {
  refuse(await en('anon', null, `select * from public.restaurants_de_mes_abonnements()`), '42501');
});

bilan();
