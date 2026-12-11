// Test PGlite de « Modifier » sous un commentaire (migration
// 20261206000000_modifier_commentaire.sql) : on réécrit le texte des
// siens, rien d'autre, jamais celui des autres, et la longueur reste
// bornée.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_commentaires_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const MOI = id(1);
const LUI = id(2);
for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [LUI, 'lui'],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}
await db.query(`update public.profils set est_prive = false where id = any($1)`, [[MOI, LUI]]);
const RESTO = (
  await db.query(`insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`, [
    LUI,
  ])
).rows[0].id;
const MOMENT = (
  await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite)
     values ($1, $2, 'publie', 'tout_le_monde') returning id`,
    [LUI, RESTO],
  )
).rows[0].id;
async function commentaire(auteur, texte) {
  const r = await db.query(
    `insert into public.commentaires (souvenir_id, auteur_id, texte) values ($1, $2, $3) returning id`,
    [MOMENT, auteur, texte],
  );
  return r.rows[0].id;
}
const LE_MIEN = await commentaire(MOI, 'Trop bon');
const LE_SIEN = await commentaire(LUI, 'Merci !');
const texte = async (cid) =>
  (await db.query(`select texte from public.commentaires where id = $1`, [cid])).rows[0].texte;

await test('je réécris le texte du mien', async () => {
  const r = await lu(MOI, `update public.commentaires set texte = 'Trop bon, le tiramisu' where id = $1`, [LE_MIEN]);
  reussit(r);
  assert.equal(r.nb, 1);
  assert.equal(await texte(LE_MIEN), 'Trop bon, le tiramisu');
});

await test('le sien, je ne peux pas le réécrire', async () => {
  const r = await lu(MOI, `update public.commentaires set texte = 'Pirate' where id = $1`, [LE_SIEN]);
  reussit(r);
  assert.equal(r.nb, 0);
  assert.equal(await texte(LE_SIEN), 'Merci !');
});

await test('rien d’autre que le texte : ni le moment, ni l’auteur, ni la date, ni le fil', async () => {
  for (const colonne of [
    `souvenir_id = '${MOMENT}'`,
    `auteur_id = '${LUI}'`,
    `cree_le = now() - interval '1 year'`,
    `parent_id = '${LE_SIEN}'`,
    `id = gen_random_uuid()`,
  ]) {
    refuse(await lu(MOI, `update public.commentaires set ${colonne} where id = $1`, [LE_MIEN]), '42501');
  }
});

await test('la longueur reste bornée', async () => {
  refuse(await lu(MOI, `update public.commentaires set texte = repeat('a', 5000) where id = $1`, [LE_MIEN]), '23514');
});

await test('sans compte, rien', async () => {
  const r = await lu(null, `update public.commentaires set texte = 'x' where id = $1`, [LE_MIEN]);
  assert.ok(!r.ok || r.nb === 0, 'un visiteur sans compte ne réécrit rien');
});

bilan();
