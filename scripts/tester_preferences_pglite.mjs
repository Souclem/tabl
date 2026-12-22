// Test PGlite des réglages d'un compte (migrations
// 20261211000000_preferences.sql et 20261218030000_notifications_choisies.sql) :
// chacun lit et écrit les siens, en un seul geste (`upsert` de PostgREST),
// jamais ceux d'un autre ; ils partent avec le compte. La fonction
// `notifier` (service_role) lit les notifications coupées.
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

// Ce que PostgREST envoie pour `upsert({profil_id, notifications_coupees})`.
const couper = (qui, familles) =>
  lu(qui, `insert into public.preferences (profil_id, notifications_coupees) values ($1, $2)
    on conflict (profil_id) do update set profil_id = excluded.profil_id,
      notifications_coupees = excluded.notifications_coupees`, [qui, familles]);

await test('je coupe des notifications ; ma langue reste', async () => {
  reussit(await choisir(MOI, MOI, 'de'));
  reussit(await couper(MOI, ['jaime', 'sorties']));
  const r = await db.query(
    `select langue, notifications_coupees from public.preferences where profil_id = $1`, [MOI]);
  assert.deepEqual(r.rows, [{ langue: 'de', notifications_coupees: ['jaime', 'sorties'] }]);
  reussit(await choisir(MOI, MOI, 'fr'));
  const apres = await db.query(
    `select notifications_coupees from public.preferences where profil_id = $1`, [MOI]);
  assert.deepEqual(apres.rows, [{ notifications_coupees: ['jaime', 'sorties'] }]);
});

await test('une famille inconnue est refusée ; vide par défaut', async () => {
  refuse(await couper(MOI, ['tout']), '23514');
  await db.query(`insert into auth.users (id, email) values ($1, 'neuf@test.fr')`, [id(4)]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, 'neuf') on conflict do nothing`, [id(4)]);
  reussit(await choisir(id(4), id(4), 'en'));
  const r = await db.query(`select notifications_coupees from public.preferences where profil_id = $1`, [id(4)]);
  assert.deepEqual(r.rows, [{ notifications_coupees: [] }]);
});

await test('la fonction notifier (service_role) lit le choix, sans pouvoir l’écrire', async () => {
  const r = await en('service_role', null,
    `select notifications_coupees from public.preferences where profil_id = $1`, [MOI]);
  reussit(r);
  assert.deepEqual(r.rows, [{ notifications_coupees: ['jaime', 'sorties'] }]);
  refuse(await en('service_role', null,
    `update public.preferences set notifications_coupees = '{}' where profil_id = $1`, [MOI]), '42501');
});

await test('elles partent avec le compte', async () => {
  await db.query(`delete from public.profils where id = $1`, [AUTRE]);
  assert.deepEqual(await langueDe(AUTRE), []);
});

bilan();
