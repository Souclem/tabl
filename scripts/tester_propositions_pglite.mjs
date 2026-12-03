// Test PGlite de « On y va ? » (migration
// 20261203000000_proposer_un_restaurant.sql) : on ne propose un
// restaurant qu'à quelqu'un qu'on suit, en son nom, jamais un lieu
// personnel ; seuls les deux le voient ; il arrive dans les notifications
// de celui qui le reçoit ; bloquer coupe tout ; et pas sans fin.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_propositions_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const MOI = id(1);
const LEA = id(2); // je la suis
const TOM = id(3); // il me suit, je ne le suis pas
const TIERS = id(4); // personne

for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [LEA, 'lea'],
  [TOM, 'tom'],
  [TIERS, 'tiers'],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte'), ($3, $1, 'accepte')`,
  [MOI, LEA, TOM],
);
const RESTO = (
  await db.query(`insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`, [
    TIERS,
  ])
).rows[0].id;
const CHEZ_MOI = (
  await db.query(
    `insert into public.restaurants (nom, ville, cree_par, prive, genre) values ('Chez moi', '', $1, true, 'domicile') returning id`,
    [MOI],
  )
).rows[0].id;

const proposer = (auteur, destinataire, restaurant = RESTO, quand = 'ce_soir') =>
  lu(
    auteur,
    `insert into public.propositions_restaurant (destinataire_id, restaurant_id, quand) values ($1, $2, $3) returning id`,
    [destinataire, restaurant, quand],
  );

console.log('\nProposer');
await test('à quelqu’un que je suis : oui', async () => {
  const r = await proposer(MOI, LEA);
  reussit(r);
  const ligne = await db.query(`select auteur_id from public.propositions_restaurant where id = $1`, [r.rows[0].id]);
  assert.equal(ligne.rows[0].auteur_id, MOI);
});
await test('à quelqu’un qui me suit sans que je le suive : non', async () => {
  refuse(await proposer(MOI, TOM), '42501');
});
await test('à un inconnu : non', async () => {
  refuse(await proposer(MOI, TIERS), '42501');
});
await test('à moi-même : non', async () => {
  refuse(await proposer(MOI, MOI));
});
await test('au nom d’un autre : non', async () => {
  refuse(
    await lu(
      MOI,
      `insert into public.propositions_restaurant (auteur_id, destinataire_id, restaurant_id, quand) values ($1, $2, $3, 'demain')`,
      [TOM, LEA, RESTO],
    ),
    '42501',
  );
});
await test('un lieu personnel : non', async () => {
  refuse(await proposer(MOI, LEA, CHEZ_MOI), '42501');
});
await test('un « quand » hors de la liste : non', async () => {
  refuse(await proposer(MOI, LEA, RESTO, 'un jour peut-être'), '23514');
});
await test('sans compte : non', async () => {
  refuse(
    await en(
      'anon',
      null,
      `insert into public.propositions_restaurant (destinataire_id, restaurant_id, quand) values ($1, $2, 'demain')`,
      [LEA, RESTO],
    ),
  );
});

console.log('\nQui la voit');
await test('elle et moi, personne d’autre', async () => {
  assert.equal((await lu(MOI, `select id from public.propositions_restaurant`)).rows.length, 1);
  assert.equal((await lu(LEA, `select id from public.propositions_restaurant`)).rows.length, 1);
  assert.equal((await lu(TOM, `select id from public.propositions_restaurant`)).rows.length, 0);
  assert.equal((await lu(TIERS, `select id from public.propositions_restaurant`)).rows.length, 0);
});
await test('elle la reçoit dans ses notifications, avec le restaurant et quand', async () => {
  const r = await lu(LEA, `select type, acteur_id, restaurant_id, restaurant_nom, texte from public.mes_notifications()`);
  reussit(r);
  const p = r.rows.find((n) => n.type === 'proposition');
  assert.ok(p, JSON.stringify(r.rows));
  assert.equal(p.acteur_id, MOI);
  assert.equal(p.restaurant_id, RESTO);
  assert.equal(p.restaurant_nom, 'Bibo');
  assert.equal(p.texte, 'ce_soir');
});
await test('pas dans les miennes', async () => {
  const r = await lu(MOI, `select type from public.mes_notifications()`);
  reussit(r);
  assert.ok(!r.rows.some((n) => n.type === 'proposition'));
});
await test('elle ne peut pas la retirer à ma place, moi oui', async () => {
  const id = (await proposer(MOI, LEA, RESTO, 'week_end')).rows[0].id;
  assert.equal((await lu(LEA, `delete from public.propositions_restaurant where id = $1`, [id])).nb, 0);
  assert.equal((await lu(MOI, `delete from public.propositions_restaurant where id = $1`, [id])).nb, 1);
});
await test('la fonction Edge peut la relire', async () => {
  reussit(
    await en(
      'service_role',
      null,
      `select id, auteur_id, destinataire_id, restaurant_id, quand, cree_le from public.propositions_restaurant`,
    ),
  );
});

console.log('\nBloquer');
await test('elle me bloque : plus rien entre nous', async () => {
  reussit(await lu(LEA, `insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [LEA, MOI]));
  refuse(await proposer(MOI, LEA), '42501');
  assert.equal((await lu(LEA, `select id from public.propositions_restaurant`)).rows.length, 0);
  assert.equal((await lu(MOI, `select id from public.propositions_restaurant`)).rows.length, 0);
  const r = await lu(LEA, `select type from public.mes_notifications()`);
  assert.ok(!r.rows.some((n) => n.type === 'proposition'));
  reussit(await lu(LEA, `delete from public.blocages where bloqueur_id = $1`, [LEA]));
});

console.log('\nPas sans fin');
await test('30 par heure, pas une de plus', async () => {
  await db.query(`delete from public.propositions_restaurant`);
  for (let i = 0; i < 30; i++) reussit(await proposer(MOI, LEA, RESTO, 'plus_tard'));
  refuse(await proposer(MOI, LEA, RESTO, 'plus_tard'), '42501');
});

bilan();
