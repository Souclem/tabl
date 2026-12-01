// Test PGlite des réactions par émoji (migration 20261130000000_reactions_emoji.sql) :
// une réaction porte un émoji de la liste, 😍 quand rien n'est dit (les
// versions installées) ; on change le sien, jamais celui d'un autre, ni
// rien d'autre que l'émoji ; un moment qu'on ne voit plus (bloqué) ne se
// touche plus.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_reactions_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const MOI = id(1);
const AUTRE = id(2);
const LEA = id(3); // publie, suivie par MOI et AUTRE

for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [AUTRE, 'autre'],
  [LEA, 'lea'],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}
for (const suiveur of [MOI, AUTRE]) {
  await db.query(
    `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`,
    [suiveur, LEA],
  );
}
const RESTO = (
  await db.query(
    `insert into public.restaurants (nom, ville, cree_par) values ('Kumo', 'Liège', $1) returning id`,
    [LEA],
  )
).rows[0].id;
const MOMENT = (
  await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite)
     values ($1, $2, 'publie', 'tout_le_monde') returning id`,
    [LEA, RESTO],
  )
).rows[0].id;

const emojiDe = async (uid) =>
  (
    await db.query(
      `select emoji from public.reactions where souvenir_id = $1 and profil_id = $2`,
      [MOMENT, uid],
    )
  ).rows[0]?.emoji;

console.log('\nRéagir');

await test("sans émoji (une version installée), c'est 😍", async () => {
  reussit(
    await lu(MOI, `insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`, [MOMENT, MOI]),
  );
  assert.equal(await emojiDe(MOI), '😍');
});

await test('avec un émoji de la liste', async () => {
  reussit(
    await lu(
      AUTRE,
      `insert into public.reactions (souvenir_id, profil_id, emoji) values ($1, $2, '🔥')`,
      [MOMENT, AUTRE],
    ),
  );
  assert.equal(await emojiDe(AUTRE), '🔥');
});

await test("un émoji hors de la liste, ou du texte, est refusé", async () => {
  await db.query(`delete from public.reactions where profil_id = $1`, [AUTRE]);
  for (const emoji of ['💩', 'nul', '😍😍😍😍😍😍😍😍😍']) {
    refuse(
      await lu(
        AUTRE,
        `insert into public.reactions (souvenir_id, profil_id, emoji) values ($1, $2, $3)`,
        [MOMENT, AUTRE, emoji],
      ),
      '23514',
    );
  }
  reussit(
    await lu(
      AUTRE,
      `insert into public.reactions (souvenir_id, profil_id, emoji) values ($1, $2, '🔥')`,
      [MOMENT, AUTRE],
    ),
  );
});

console.log("\nChanger d'émoji");

const changer = (uid, emoji, cible = uid) =>
  lu(
    uid,
    `update public.reactions set emoji = $3 where souvenir_id = $1 and profil_id = $2 returning emoji`,
    [MOMENT, cible, emoji],
  );

await test('on change le sien', async () => {
  const r = await changer(MOI, '😋');
  reussit(r);
  assert.equal(r.rows.length, 1);
  assert.equal(await emojiDe(MOI), '😋');
});

await test("celui d'un autre ne bouge pas", async () => {
  const r = await changer(MOI, '😂', AUTRE);
  reussit(r);
  assert.equal(r.rows.length, 0, 'aucune ligne touchée');
  assert.equal(await emojiDe(AUTRE), '🔥');
});

await test('hors de la liste, refusé', async () => {
  refuse(await changer(MOI, '💩'), '23514');
  assert.equal(await emojiDe(MOI), '😋');
});

await test("rien d'autre que l'émoji ne se change", async () => {
  for (const colonne of [
    `profil_id = '${AUTRE}'`,
    `souvenir_id = '${MOMENT}'`,
    `cree_le = now() - interval '1 day'`,
  ]) {
    refuse(
      await lu(
        MOI,
        `update public.reactions set ${colonne} where souvenir_id = $1 and profil_id = $2`,
        [MOMENT, MOI],
      ),
      '42501',
    );
  }
});

await test("bloqué par l'autrice : sa réaction ne se change plus", async () => {
  await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [LEA, MOI]);
  const r = await changer(MOI, '🤤');
  assert.ok(!r.ok || r.rows.length === 0, 'refusé ou sans effet');
  assert.equal(await emojiDe(MOI), '😋');
});

await test("et l'autrice ne la voit plus, seulement celle de l'autre", async () => {
  const r = await lu(LEA, `select profil_id, emoji from public.reactions where souvenir_id = $1`, [MOMENT]);
  reussit(r);
  assert.deepEqual(r.rows, [{ profil_id: AUTRE, emoji: '🔥' }]);
});

await test('sans blocage, retirer la sienne marche', async () => {
  reussit(
    await lu(AUTRE, `delete from public.reactions where souvenir_id = $1 and profil_id = $2`, [MOMENT, AUTRE]),
  );
  assert.equal(await emojiDe(AUTRE), undefined);
});

bilan();
