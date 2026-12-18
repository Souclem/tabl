// Test PGlite : chaque limite d'écriture demandée existe. Une policy « pas
// d'écriture sans fin » (ou une fonction) appelle ecriture_permise('x') ;
// sans un cas `when 'x'` dans la fonction, elle répond « non » à tout le
// monde (le `else false`) et la table devient impossible à écrire. Arrive
// quand une migration recrée la fonction depuis une version ancienne
// (relecture du 2026-12-18 : la branche recettes-partagees aurait effacé
// sept cas).
//   PGLITE_DIR=… node scripts/tester_ecriture_permise_pglite.mjs
import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, test, bilan } = await bancSupabase();

const demandees = new Set();
const cherche = (texte) => {
  for (const m of (texte ?? '').matchAll(/ecriture_permise\(\s*'([a-z_]+)'/g)) demandees.add(m[1]);
};
for (const p of (await db.query(`select qual, with_check from pg_policies`)).rows) {
  cherche(p.qual);
  cherche(p.with_check);
}
for (const f of (await db.query(
  `select prosrc from pg_proc where prosrc like '%ecriture_permise(%' and proname <> 'ecriture_permise'`,
)).rows) {
  cherche(f.prosrc);
}
const definition = (await db.query(
  `select pg_get_functiondef('public.ecriture_permise(text)'::regprocedure) as d`,
)).rows[0].d;

console.log('\nLes limites d’écriture');
await test('au moins une policy en demande une', async () => {
  assert.ok(demandees.size > 5, [...demandees].join(', '));
});
for (const quoi of [...demandees].sort()) {
  await test(`ecriture_permise('${quoi}') a son cas`, async () => {
    assert.ok(definition.includes(`when '${quoi}'`), `pas de « when '${quoi}' » : tout serait refusé`);
  });
}

bilan();
