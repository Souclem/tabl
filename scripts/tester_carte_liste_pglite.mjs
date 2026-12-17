// Test PGlite de « Voir sur la carte » d'une liste (migration
// 20261212010000_carte_d_une_liste.sql) : `lieux_carte` prend la liste
// des restaurants à montrer (`p_restaurants`), les montre tous, même là où
// aucun proche n'est allé, avec ce que mon réseau en dit, et rien de ce
// que je ne peux pas voir ni de l'autre annuaire.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_carte_liste_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const MOI = id(1);
const [EMMA, INCONNU] = [2, 3].map(id);
for (const [i, uid] of [MOI, EMMA, INCONNU].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, ['moi', 'emma', 'inconnu'][i]],
  );
}
// Je suis Emma ; l'inconnu est privé, je ne le suis pas.
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, EMMA]);
await db.query(`update public.profils set est_prive = true where id = $1`, [INCONNU]);

const resto = async (nom, { latitude = 50.64, longitude = 5.57 } = {}) =>
  (
    await un(
      `insert into public.restaurants (nom, ville, latitude, longitude, cree_par)
       values ($1, 'Liège', $2, $3, $4) returning id`,
      [nom, latitude, longitude, MOI],
    )
  ).id;
const BIBO = await resto('Bibo');
const COMPTOIR = await resto('Comptoir');
const JAMAIS = await resto('Jamais vu');
const SECRET = await resto('Secret');
const AILLEURS = await resto('Ailleurs');
const moment = (auteur, restaurant) =>
  db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, emotion, date_visite)
     values ($1, $2, 'publie', 'tout_le_monde', '😍', '2026-10-01')`,
    [auteur, restaurant],
  );
await moment(EMMA, BIBO);
await moment(EMMA, COMPTOIR);
await moment(INCONNU, SECRET);
// « Ailleurs » appartient à l'autre annuaire.
const autre = (await un(`select source from public.restaurants where id = $1`, [AILLEURS])).source === 'google'
  ? 'foursquare'
  : 'google';
await db.query(`update public.restaurants set source = $1 where id = $2`, [autre, AILLEURS]);

const ZONE = '50.6, 5.5, 50.7, 5.6';
const liste = (...ids) => `, p_restaurants => array[${ids.map((i) => `'${i}'`).join(', ')}]::uuid[]`;
const lignes = async (arguments_ = '') =>
  (await lu(MOI, `select nom, amis from public.lieux_carte(${ZONE}${arguments_}) order by nom`)).rows;
const noms = async (arguments_ = '') => (await lignes(arguments_)).map((l) => l.nom);

await test('sans liste : comme avant, là où mes proches sont allés', async () => {
  assert.deepEqual(await noms(), ['Bibo', 'Comptoir']);
});

await test('une liste : tous ses restaurants, même là où personne n’est allé', async () => {
  assert.deepEqual(await lignes(liste(BIBO, JAMAIS)), [
    { nom: 'Bibo', amis: 1 },
    { nom: 'Jamais vu', amis: 0 },
  ]);
});

await test('un moment que je ne peux pas voir n’y compte pas', async () => {
  assert.deepEqual(await lignes(liste(SECRET)), [{ nom: 'Secret', amis: 0 }]);
});

await test('l’autre annuaire reste dehors', async () => {
  assert.deepEqual(await noms(liste(BIBO, AILLEURS)), ['Bibo']);
});

await test('les autres filtres s’y ajoutent', async () => {
  assert.deepEqual(await noms(`${liste(BIBO, JAMAIS)}, p_personne => '${EMMA}'`), ['Bibo']);
  assert.deepEqual(await noms(`${liste(BIBO, JAMAIS)}, p_mode => 'envies'`), ['Bibo', 'Jamais vu']);
});

await test('hors de la zone regardée : rien', async () => {
  const r = await lu(MOI, `select nom from public.lieux_carte(10, 10, 11, 11${liste(BIBO)})`);
  assert.deepEqual(r.rows, []);
});

await test('fermée sans compte, toujours security definer, une seule version', async () => {
  refuse(await en('anon', null, `select * from public.lieux_carte(0, 0, 1, 1)`), '42501');
  const f = await un(`select prosecdef from pg_proc where proname = 'lieux_carte'`);
  assert.equal(f.prosecdef, true);
  const n = await un(`select count(*)::int as n from pg_proc where proname = 'lieux_carte'`);
  assert.equal(n.n, 1, 'une seule version : l’appel reste sans ambiguïté');
});

bilan();
