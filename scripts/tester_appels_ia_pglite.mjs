// Test PGlite des appels à l'IA (migration 20261209000000_appels_ia.sql) :
// la fonction `identifier-restaurant` (service role) compte les appels d'un
// compte et en ajoute un ; personne d'autre n'y lit ni n'y écrit ; ni la
// date ni l'identifiant ne se choisissent ; supprimer un compte efface ses
// appels.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_appels_ia_pglite.mjs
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

const service = (sql, params) => en('service_role', null, sql, params);

await test('la fonction ajoute un appel, puis compte ceux du jour', async () => {
  reussit(await service(`insert into public.appels_ia (profil_id) values ($1)`, [MOI]));
  reussit(await service(`insert into public.appels_ia (profil_id) values ($1)`, [MOI]));
  reussit(await service(`insert into public.appels_ia (profil_id) values ($1)`, [AUTRE]));
  const r = await service(
    `select count(*)::int as n from public.appels_ia
     where profil_id = $1 and cree_le >= now() - interval '24 hours'`,
    [MOI],
  );
  reussit(r);
  assert.equal(r.rows[0].n, 2);
});

await test('la fonction ne choisit ni la date ni l’identifiant, et ne modifie rien', async () => {
  refuse(
    await service(`insert into public.appels_ia (profil_id, cree_le) values ($1, now() - interval '2 days')`, [MOI]),
    '42501',
  );
  refuse(
    await service(`insert into public.appels_ia (id, profil_id) values (gen_random_uuid(), $1)`, [MOI]),
    '42501',
  );
  refuse(await service(`update public.appels_ia set cree_le = now() - interval '2 days'`), '42501');
  refuse(await service(`delete from public.appels_ia`), '42501');
});

await test('l’app ne lit ni n’écrit les appels, même les siens', async () => {
  refuse(await lu(MOI, `select * from public.appels_ia`), '42501');
  refuse(await lu(MOI, `insert into public.appels_ia (profil_id) values ($1)`, [MOI]), '42501');
  refuse(await lu(MOI, `delete from public.appels_ia where profil_id = $1`, [MOI]), '42501');
  refuse(await en('anon', null, `select * from public.appels_ia`), '42501');
  refuse(await en('anon', null, `insert into public.appels_ia (profil_id) values ($1)`, [MOI]), '42501');
});

await test('supprimer un compte efface ses appels', async () => {
  await db.query(`delete from public.profils where id = $1`, [AUTRE]);
  const r = await db.query(`select count(*)::int as n from public.appels_ia where profil_id = $1`, [AUTRE]);
  assert.equal(r.rows[0].n, 0);
});

bilan();
