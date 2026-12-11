// Test PGlite des réglages d'un compte (migration
// 20261211000000_preferences.sql) : chacun lit et écrit les siens, en un
// seul geste (`upsert` de PostgREST), jamais ceux d'un autre ; ils partent
// avec le compte.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_preferences_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const MOI = id(1);
const AUTRE = id(2);
for (const [uid, pseudo] of [[MOI, 'moi'], [AUTRE, 'autre']]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}

// Ce que PostgREST envoie pour `upsert({profil_id, langue})`.
const choisir = (qui, pour, langue) =>
  lu(qui, `insert into public.preferences (profil_id, langue) values ($1, $2)
    on conflict (profil_id) do update set profil_id = excluded.profil_id, langue = excluded.langue`, [pour, langue]);
const langueDe = async (uid) =>
  (await db.query(`select langue from public.preferences where profil_id = $1`, [uid])).rows;

await test('je choisis ma langue, puis j’en change, puis celle du téléphone', async () => {
  reussit(await choisir(MOI, MOI, 'de'));
  reussit(await choisir(MOI, MOI, 'it'));
  assert.deepEqual(await langueDe(MOI), [{ langue: 'it' }]);
  reussit(await choisir(MOI, MOI, null));
  assert.deepEqual(await langueDe(MOI), [{ langue: null }]);
});

await test('je lis la mienne, jamais celle d’un autre', async () => {
  reussit(await choisir(AUTRE, AUTRE, 'nl'));
  const r = await lu(MOI, `select profil_id from public.preferences`);
  reussit(r);
  assert.deepEqual(r.rows, [{ profil_id: MOI }]);
});

await test('je n’écris pas à la place d’un autre', async () => {
  refuse(await choisir(MOI, AUTRE, 'es'), '42501');
  refuse(await lu(MOI, `update public.preferences set profil_id = $1 where profil_id = $2`, [id(3), MOI]), '42501');
  assert.deepEqual(await langueDe(AUTRE), [{ langue: 'nl' }]);
});

await test('sans compte, rien ; personne n’efface ; pas de langue trop longue', async () => {
  refuse(await en('anon', null, `select * from public.preferences`), '42501');
  refuse(await lu(MOI, `delete from public.preferences`), '42501');
  refuse(await choisir(MOI, MOI, 'une-langue-inventee'), '23514');
});

await test('elles partent avec le compte', async () => {
  await db.query(`delete from public.profils where id = $1`, [AUTRE]);
  assert.deepEqual(await langueDe(AUTRE), []);
});

bilan();
