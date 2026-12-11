// Test PGlite du filtre « Des proches » de l'Explorer (migration
// 20261207010000_carte_plusieurs_proches.sql) : `lieux_carte` prend
// plusieurs proches à la fois (`p_personnes`), garde `p_personne` (la
// carte d'une personne, et les versions installées), et ne montre jamais
// un moment que je ne peux pas voir.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_carte_proches_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const MOI = id(1);
const [EMMA, TOM, ZOE, INCONNU] = [2, 3, 4, 5].map(id);
for (const [i, uid] of [MOI, EMMA, TOM, ZOE, INCONNU].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, ['moi', 'emma', 'tom', 'zoe', 'inconnu'][i]],
  );
}
// Je suis Emma, Tom et Zoé ; l'inconnu est privé, je ne le suis pas.
for (const p of [EMMA, TOM, ZOE]) {
  await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, p]);
}
await db.query(`update public.profils set est_prive = true where id = $1`, [INCONNU]);

const resto = async (nom) =>
  (
    await un(
      `insert into public.restaurants (nom, ville, latitude, longitude, cree_par)
       values ($1, 'Liège', 50.64, 5.57, $2) returning id`,
      [nom, MOI],
    )
  ).id;
const [BIBO, COMPTOIR, PIZZA, SECRET] = await Promise.all(
  ['Bibo', 'Comptoir', 'Pizza', 'Secret'].map(resto),
);
const moment = (auteur, restaurant, visibilite = 'tout_le_monde') =>
  db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, emotion, date_visite)
     values ($1, $2, 'publie', $3, '😍', '2026-10-01')`,
    [auteur, restaurant, visibilite],
  );
await moment(EMMA, BIBO);
await moment(TOM, COMPTOIR);
await moment(ZOE, PIZZA);
await moment(INCONNU, SECRET);

const ZONE = '50.6, 5.5, 50.7, 5.6';
const noms = async (moi, arguments_ = '') =>
  (await lu(moi, `select nom from public.lieux_carte(${ZONE}${arguments_}) order by nom`)).rows.map((l) => l.nom);

await test('sans proche choisi : tous mes abonnements', async () => {
  assert.deepEqual(await noms(MOI), ['Bibo', 'Comptoir', 'Pizza']);
});

await test('un proche, par `p_personne` (comme avant)', async () => {
  assert.deepEqual(await noms(MOI, `, p_personne => '${EMMA}'`), ['Bibo']);
});

await test('deux proches à la fois : là où l’un ou l’autre est allé', async () => {
  assert.deepEqual(await noms(MOI, `, p_personnes => array['${EMMA}', '${TOM}']::uuid[]`), [
    'Bibo',
    'Comptoir',
  ]);
});

await test('avec un autre filtre : ET entre les filtres', async () => {
  const r = await noms(
    MOI,
    `, p_personnes => array['${EMMA}', '${TOM}']::uuid[], p_categories => array['Pizzeria']`,
  );
  assert.deepEqual(r, []);
});

await test('un compte privé que je ne suis pas, même demandé : rien', async () => {
  assert.deepEqual(await noms(MOI, `, p_personnes => array['${INCONNU}', '${ZOE}']::uuid[]`), ['Pizza']);
});

await test('fermée sans compte, et toujours security definer', async () => {
  refuse(await en('anon', null, `select * from public.lieux_carte(0, 0, 1, 1)`), '42501');
  const f = await un(`select prosecdef from pg_proc where proname = 'lieux_carte'`);
  assert.equal(f.prosecdef, true);
  const n = await un(`select count(*)::int as n from pg_proc where proname = 'lieux_carte'`);
  assert.equal(n.n, 1, 'une seule version : l’appel reste sans ambiguïté');
});

bilan();
