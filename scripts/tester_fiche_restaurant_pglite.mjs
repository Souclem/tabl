// Test PGlite de la fiche d'un restaurant (migration
// 20261201020000_fiche_restaurant.sql) : on ne répond qu'où l'on est allé,
// une fois, sur ce qui a été proposé ; personne ne lit la réponse d'un
// autre, les comptes attendent trois personnes et oublient les réponses de
// plus de deux ans ; le classement compte tout le monde, sans montrer que
// moi et mes abonnements, ni compter ce qui ne m'est pas adressé.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_fiche_restaurant_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const [MOI, AMI, AMIE, INCONNU, PRIVE, BLOQUE, SANS_VISITE] = [1, 2, 3, 4, 5, 6, 7].map(id);
for (const [i, uid] of [MOI, AMI, AMIE, INCONNU, PRIVE, BLOQUE, SANS_VISITE].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, `personne${i}`],
  );
}
await db.query(`update public.profils set est_prive = (id = $1)`, [PRIVE]);
for (const p of [AMI, AMIE]) {
  await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, p]);
}
await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [BLOQUE, MOI]);

const resto = async (nom, prive = false) =>
  (
    await un(
      prive
        ? `insert into public.restaurants (nom, ville, cree_par, prive, genre) values ($1, '', $2, true, 'chez_moi') returning id`
        : `insert into public.restaurants (nom, ville, latitude, longitude, cree_par) values ($1, 'Liège', 50.64, 5.57, $2) returning id`,
      [nom, MOI],
    )
  ).id;
const BIBO = await resto('Bibo');
const AILLEURS = await resto('Ailleurs');
const moment = async (auteur, restaurant, n = 1, visibilite = 'tout_le_monde') => {
  let dernier;
  for (let i = 0; i < n; i++) {
    dernier = (
      await un(
        `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite)
         values ($1, $2, 'publie', $3, '2026-10-01') returning id`,
        [auteur, restaurant, visibilite],
      )
    ).id;
  }
  return dernier;
};
await moment(MOI, BIBO, 2);
await moment(AMI, BIBO, 3);
await moment(AMIE, BIBO, 1);
await moment(INCONNU, BIBO, 5);
await moment(PRIVE, BIBO, 1);
await moment(BLOQUE, BIBO, 9);

// Comme l'app : chaque avis franc est gardé d'abord (20261203010000).
const repondre = async (qui, restaurant, { prix = null, montrees = [], vues = [], le = 'current_date' } = {}) => {
  for (const info of vues) {
    await en(
      'authenticated',
      qui,
      `insert into public.avis_infos (restaurant_id, info, oui) values ($1, $2, true) on conflict do nothing`,
      [restaurant, info],
    );
  }
  return en(
    'authenticated',
    qui,
    `insert into public.infos_restaurants (restaurant_id, auteur_id, prix, montrees, vues, repondu_le)
     values ($1, $2, $3, $4, $5, ${le})
     on conflict (restaurant_id, auteur_id) do update
       set restaurant_id = excluded.restaurant_id, auteur_id = excluded.auteur_id,
           prix = excluded.prix, montrees = excluded.montrees, vues = excluded.vues,
           repondu_le = excluded.repondu_le`,
    [restaurant, qui, prix, montrees, vues],
  );
};

console.log('\nRépondre');
await test('où l’on est allé, oui ; ailleurs, non', async () => {
  reussit(await repondre(MOI, BIBO, { prix: 2, montrees: ['terrasse', 'parking'], vues: ['terrasse'] }));
  refuse(await repondre(MOI, AILLEURS, { prix: 2 }), '42501');
  refuse(await repondre(SANS_VISITE, BIBO, { prix: 2 }), '42501');
});
await test('pas au nom d’un autre', async () => {
  refuse(
    await en('authenticated', MOI, `insert into public.infos_restaurants (restaurant_id, auteur_id, prix) values ($1, $2, 1)`, [
      BIBO,
      AMI,
    ]),
    '42501',
  );
});
await test('refaire sa réponse la remplace : une par personne', async () => {
  reussit(await repondre(MOI, BIBO, { prix: 3, montrees: ['terrasse', 'parking'], vues: ['parking'] }));
  const { rows } = await db.query(`select prix, vues from public.infos_restaurants where auteur_id = $1`, [MOI]);
  assert.deepEqual(rows, [{ prix: 3, vues: ['parking'] }]);
});
await test('on ne coche que ce qui a été proposé, et la date est celle du jour', async () => {
  refuse(await repondre(AMI, BIBO, { montrees: ['terrasse'], vues: ['parking'] }), '23514');
  refuse(await repondre(AMI, BIBO, { prix: 5 }), '23514');
  refuse(await repondre(AMI, BIBO, { prix: 2, le: `current_date - 400` }), '42501');
  refuse(await repondre(AMI, BIBO, { montrees: ['x'.repeat(1600)] }), '23514');
});
await test('ni l’identifiant ni la date de création ne se réécrivent', async () => {
  refuse(await en('authenticated', MOI, `update public.infos_restaurants set cree_le = now() - interval '1 year'`), '42501');
  refuse(await en('authenticated', MOI, `update public.infos_restaurants set id = gen_random_uuid()`), '42501');
});
await test('personne ne lit la réponse d’un autre, ni sans compte', async () => {
  assert.equal((await lu(AMI, `select * from public.infos_restaurants`)).rows.length, 0);
  assert.equal((await lu(MOI, `select * from public.infos_restaurants`)).rows.length, 1);
  refuse(await en('anon', null, `select * from public.infos_restaurants`), '42501');
});

console.log('\nCe que tous ont vu');
const infos = async (qui = MOI) =>
  Object.fromEntries(
    (await lu(qui, `select * from public.infos_du_restaurant($1) order by info`, [BIBO])).rows.map((r) => [
      r.info,
      [r.oui, r.sur],
    ]),
  );
await test('rien à deux personnes', async () => {
  reussit(await repondre(AMI, BIBO, { prix: 3, montrees: ['parking', 'terrasse'], vues: ['parking'] }));
  assert.deepEqual(await infos(), {});
});
await test('à trois : combien l’ont coché, sur combien à qui c’était proposé', async () => {
  reussit(await repondre(AMIE, BIBO, { prix: 1, montrees: ['parking', 'terrasse'], vues: ['parking'] }));
  reussit(await repondre(INCONNU, BIBO, { montrees: ['parking'], vues: [] }));
  assert.deepEqual(await infos(), { parking: [3, 4], prix_1: [1, 3], prix_3: [2, 3] });
});
await test('pareil pour quelqu’un qui n’y est jamais allé', async () => {
  assert.deepEqual(await infos(SANS_VISITE), await infos());
});
await test('une réponse de plus de deux ans ne compte plus', async () => {
  await db.query(`update public.infos_restaurants set repondu_le = current_date - 800 where auteur_id = $1`, [AMIE]);
  assert.deepEqual(await infos(), {});
});
await test('fermé sans compte', async () => {
  for (const f of ['infos_du_restaurant', 'classement_restaurant', 'suis_alle_au_restaurant']) {
    refuse(await en('anon', null, `select * from public.${f}($1)`, [BIBO]), '42501');
  }
});

console.log('\nLe classement');
const classement = async (qui = MOI) =>
  (
    await lu(qui, `select personne, visites, rang, jusqua, total from public.classement_restaurant($1) order by rang, personne`, [
      BIBO,
    ])
  ).rows.map((r) => [r.personne, r.visites, r.rang, r.jusqua, r.total]);
await test('mes abonnements et moi, parmi tous ; un compte bloqué ne compte pas', async () => {
  // L'inconnu (5), l'ami (3), moi (2), l'amie et le compte privé (1).
  assert.deepEqual(await classement(), [
    [AMI, 3, 2, 2, 5],
    [MOI, 2, 3, 3, 5],
    [AMIE, 1, 4, 5, 5],
  ]);
});
await test('un « Seulement… » qui ne m’est pas adressé ne compte pas', async () => {
  const caches = await moment(AMIE, BIBO, 6, 'seulement');
  assert.deepEqual((await classement()).find((r) => r[0] === AMIE), [AMIE, 1, 4, 5, 5]);
  await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [caches, MOI]);
  assert.deepEqual((await classement()).find((r) => r[0] === AMIE), [AMIE, 2, 3, 4, 5]);
});
await test('un « Sauf… » qui m’exclut ne compte pas', async () => {
  const sauf = await moment(INCONNU, BIBO, 1, 'sauf');
  await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [sauf, MOI]);
  assert.deepEqual((await classement()).find((r) => r[0] === AMI), [AMI, 3, 2, 2, 5]);
});
await test('un souvenir ajouté après coup ne compte pas', async () => {
  for (let i = 0; i < 4; i++) {
    await db.query(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite, est_souvenir, photo_url)
       values ($1, $2, 'publie', 'tout_le_monde', '2023-05-01', true, 'souvenir.jpg')`,
      [AMIE, BIBO],
    );
  }
  assert.deepEqual((await classement()).find((r) => r[0] === AMIE), [AMIE, 2, 3, 4, 5]);
});
await test('qui ne suit personne et n’y est pas allé ne voit rien', async () => {
  assert.deepEqual(await classement(SANS_VISITE), []);
});

bilan();
