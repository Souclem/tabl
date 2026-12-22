// Test PGlite de la langue des téléphones (migration
// 20261210000000_langue_des_appareils.sql) : l'app la donne en
// enregistrant son jeton, une app d'avant (deux valeurs) l'appelle
// toujours et garde la langue connue ; personne n'écrit la colonne à la
// main ; la fonction `notifier` (service role) la lit.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_langue_appareils_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const MOI = id(1);
const AUTRE = id(2);
for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [AUTRE, 'autre'],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}

const JETON = 'a'.repeat(64);
const service = (sql, params) => en('service_role', null, sql, params);
const langue = async () =>
  (await db.query(`select langue, profil_id from public.appareils where jeton = $1`, [JETON])).rows[0];

await test('l’app donne sa langue avec son jeton', async () => {
  reussit(await lu(MOI, `select public.enregistrer_appareil($1, 'ios', 'en')`, [JETON]));
  assert.deepEqual(await langue(), { langue: 'en', profil_id: MOI });
});

await test('une app d’avant (deux valeurs) garde la langue connue', async () => {
  reussit(await lu(MOI, `select public.enregistrer_appareil($1, 'ios')`, [JETON]));
  assert.equal((await langue()).langue, 'en');
  reussit(await lu(MOI, `select public.enregistrer_appareil(p_jeton => $1, p_plateforme => 'ios')`, [JETON]));
  assert.equal((await langue()).langue, 'en');
});

await test('changer de langue, ou de compte sur le même téléphone', async () => {
  reussit(await lu(AUTRE, `select public.enregistrer_appareil($1, 'ios', 'fr')`, [JETON]));
  assert.deepEqual(await langue(), { langue: 'fr', profil_id: AUTRE });
});

await test('une langue trop longue est refusée', async () => {
  refuse(await lu(AUTRE, `select public.enregistrer_appareil($1, 'ios', 'une-langue-inventee')`, [JETON]), '23514');
});

await test('personne n’écrit la langue à la main, ni sans compte', async () => {
  refuse(await lu(AUTRE, `update public.appareils set langue = 'en' where jeton = $1`, [JETON]), '42501');
  refuse(await en('anon', null, `select public.enregistrer_appareil($1, 'ios', 'en')`, [JETON]), '42501');
});

await test('la fonction notifier lit la langue avec le jeton', async () => {
  const r = await service(`select jeton, environnement, langue from public.appareils where profil_id = $1`, [AUTRE]);
  reussit(r);
  assert.equal(r.rows[0].langue, 'fr');
});

bilan();
