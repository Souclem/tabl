// Test PGlite des listes par ville et par cuisine modifiables (migration
// 20261212020000_listes_par_regle.sql) : une liste par règle et par
// auteur, ses restaurants retirés, supprimée sans être perdue, privée ;
// ce que les autres en voient, et rien de plus.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_listes_par_regle_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const MOI = id(1);
const [ABONNE, INCONNU, BLOQUE] = [2, 3, 4].map(id);
for (const [i, uid] of [MOI, ABONNE, INCONNU, BLOQUE].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, ['moi', 'abonne', 'inconnu', 'bloque'][i]],
  );
}
// Mon profil est privé : l'abonné me voit, l'inconnu non.
await db.query(`update public.profils set est_prive = true where id = $1`, [MOI]);
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [ABONNE, MOI]);
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [BLOQUE, MOI]);
await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [MOI, BLOQUE]);

const resto = async (nom) =>
  (await un(`insert into public.restaurants (nom, ville, latitude, longitude, cree_par)
             values ($1, 'Liège', 50.64, 5.57, $2) returning id`, [nom, MOI])).id;
const [BIBO, TUTTARA, AILLEURS] = [await resto('Bibo'), await resto('Tuttara'), await resto('Ailleurs')];
const autre = (await un(`select source from public.restaurants where id = $1`, [AILLEURS])).source === 'google'
  ? 'foursquare'
  : 'google';
await db.query(`update public.restaurants set source = $1 where id = $2`, [autre, AILLEURS]);

const creer = (auteur, colonnes, valeurs) =>
  lu(auteur, `insert into public.listes (auteur_id, nom, publique${colonnes}) values ($1, $2, $3${valeurs}) returning id`,
    [auteur, 'Liège', true]);

let liege;
let maison;

await test('une liste par règle : ma ville, une seule fois', async () => {
  const r = await creer(MOI, ', regle, regle_valeur', `, 'ville', 'Liège'`);
  reussit(r);
  liege = r.rows[0].id;
  refuse(await creer(MOI, ', regle, regle_valeur', `, 'ville', 'Liège'`), '23505');
  // Une autre règle, ou la même chez quelqu'un d'autre : permis.
  reussit(await creer(MOI, ', regle, regle_valeur', `, 'cuisine', 'italien'`));
  reussit(await creer(ABONNE, ', regle, regle_valeur', `, 'ville', 'Liège'`));
  maison = (await creer(MOI, '', '')).rows[0].id;
});

await test('une règle connue et complète, qui ne change jamais', async () => {
  refuse(await creer(MOI, ', regle, regle_valeur', `, 'pays', 'Belgique'`), '23514');
  refuse(await creer(MOI, ', regle', `, 'ville'`), '23514');
  refuse(await lu(MOI, `update public.listes set regle_valeur = 'Namur' where id = $1`, [liege]), '42501');
});

await test('supprimée : seulement une liste par règle, et je la rétablis', async () => {
  refuse(await lu(MOI, `update public.listes set supprimee_le = now() where id = $1`, [maison]), '23514');
  reussit(await lu(MOI, `update public.listes set supprimee_le = now() where id = $1`, [liege]));
  assert.equal((await lu(MOI, `select id from public.listes where id = $1`, [liege])).rows.length, 1);
  assert.equal((await lu(ABONNE, `select id from public.listes where id = $1`, [liege])).rows.length, 0);
  reussit(await lu(MOI, `update public.listes set supprimee_le = null where id = $1`, [liege]));
  assert.equal((await lu(ABONNE, `select id from public.listes where id = $1`, [liege])).rows.length, 1);
});

await test('retirer un restaurant : seulement de ma liste par règle', async () => {
  const retirer = (qui, liste, resto_) =>
    lu(qui, `insert into public.listes_retraits (liste_id, restaurant_id) values ($1, $2)`, [liste, resto_]);
  reussit(await retirer(MOI, liege, BIBO));
  refuse(await retirer(MOI, liege, BIBO), '23505');
  refuse(await retirer(MOI, maison, BIBO), '42501');
  refuse(await retirer(ABONNE, liege, TUTTARA), '42501');
  // L'autre annuaire reste dehors.
  refuse(await retirer(MOI, liege, AILLEURS), '42501');
});

await test('ceux qui voient la liste voient ce qu’elle a retiré ; pas les autres', async () => {
  const retraits = async (qui) =>
    (await lu(qui, `select restaurant_id from public.listes_retraits where liste_id = $1`, [liege])).rows.length;
  assert.equal(await retraits(MOI), 1);
  assert.equal(await retraits(ABONNE), 1);
  assert.equal(await retraits(INCONNU), 0);
  assert.equal(await retraits(BLOQUE), 0);
  reussit(await lu(MOI, `update public.listes set publique = false where id = $1`, [liege]));
  assert.equal(await retraits(ABONNE), 0);
  reussit(await lu(MOI, `update public.listes set publique = true where id = $1`, [liege]));
});

await test('remettre : mon geste, pas celui d’un autre', async () => {
  const remettre = (qui) =>
    lu(qui, `delete from public.listes_retraits where liste_id = $1 and restaurant_id = $2`, [liege, BIBO]);
  assert.equal((await remettre(ABONNE)).nb, 0);
  assert.equal((await remettre(MOI)).nb, 1);
});

await test('les règles masquées : à mes abonnés seulement, ni à un inconnu ni à un bloqué', async () => {
  reussit(await lu(MOI, `update public.listes set publique = false where id = $1`, [liege]));
  const masquees = async (qui) =>
    (await lu(qui, `select regle, regle_valeur from public.listes_masquees($1) order by 1, 2`, [MOI])).rows;
  assert.deepEqual(await masquees(MOI), [{ regle: 'ville', regle_valeur: 'Liège' }]);
  assert.deepEqual(await masquees(ABONNE), [{ regle: 'ville', regle_valeur: 'Liège' }]);
  assert.deepEqual(await masquees(INCONNU), []);
  assert.deepEqual(await masquees(BLOQUE), []);
  // Une liste publique et rétablie n'est pas masquée.
  reussit(await lu(MOI, `update public.listes set publique = true where id = $1`, [liege]));
  assert.deepEqual(await masquees(ABONNE), []);
});

await test('fermée sans compte', async () => {
  refuse(await en('anon', null, `select * from public.listes_masquees('${MOI}')`), '42501');
  refuse(await en('anon', null, `select * from public.listes_retraits`), '42501');
});

bilan();
