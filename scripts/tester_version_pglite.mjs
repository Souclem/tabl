// Test PGlite de la version minimale (migration
// 20261125050000_version_minimale.sql) : une seule ligne, lisible avec ou
// sans compte, que personne ne modifie depuis l'app.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_version_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const MOI = id(1);
await db.query(`insert into auth.users (id, email) values ($1, 'moi@test.fr')`, [MOI]);
await db.query(`insert into public.profils (id, pseudo) values ($1, 'moi') on conflict do nothing`, [MOI]);

const attendre = (condition, message) => {
  if (!condition) throw new Error(message);
};

console.log('\nLire');
await test('sans compte, on lit la version minimale (0 : rien n’est exigé)', async () => {
  const r = await en('anon', null, 'select build_minimal, lien_ios from public.version_app');
  reussit(r);
  attendre(r.rows.length === 1 && r.rows[0].build_minimal === 0, JSON.stringify(r.rows));
});
await test('connecté aussi', async () => {
  const r = await lu(MOI, 'select build_minimal from public.version_app');
  reussit(r);
  attendre(r.rows.length === 1, JSON.stringify(r.rows));
});

console.log('\nÉcrire');
await test('personne ne la change depuis l’app', async () => {
  refuse(await lu(MOI, 'update public.version_app set build_minimal = 99'), '42501');
  refuse(await en('anon', null, 'update public.version_app set build_minimal = 99'), '42501');
  refuse(await lu(MOI, 'delete from public.version_app'), '42501');
  refuse(await lu(MOI, 'insert into public.version_app (id) values (true)'), '42501');
});
await test('une seule ligne, même pour le propriétaire', async () => {
  let code;
  try {
    await db.query('insert into public.version_app (id) values (false)');
  } catch (e) {
    code = e.code;
  }
  attendre(code === '23514', `code ${code}`);
});
await test('le propriétaire la relève', async () => {
  await db.query(`update public.version_app set build_minimal = 11, lien_ios = 'itms-beta://'`);
  const r = await en('anon', null, 'select build_minimal, lien_ios from public.version_app');
  attendre(r.rows[0].build_minimal === 11 && r.rows[0].lien_ios === 'itms-beta://', JSON.stringify(r.rows));
});

bilan();
