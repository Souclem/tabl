// Test PGlite du Feed lu par une fonction (migration
// 20261125100000_fil_du_reseau.sql) : `fil_du_reseau` rend exactement les
// moments que rendait la requête de l'app (mon réseau, sous la RLS), pour
// chaque compte et chaque limite — seul le temps change.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_fil_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

// ------------------------------------------------------------
//  Données (créées en superutilisateur, donc hors policies)
// ------------------------------------------------------------
const [MOI, SUIVI, INCONNU, AUTRE, PRIVE, BLOQUEUR] = [id(1), id(2), id(3), id(4), id(5), id(6)];
const comptes = [MOI, SUIVI, INCONNU, AUTRE, PRIVE, BLOQUEUR];
for (const [i, uid] of comptes.entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `compte${i}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, `compte${i}`]);
}
await db.query(`update public.profils set est_prive = (id = $1)`, [PRIVE]);
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values
     ($1, $2, 'accepte'), ($1, $3, 'en_attente'), ($1, $4, 'accepte'), ($2, $1, 'accepte')`,
  [MOI, SUIVI, PRIVE, BLOQUEUR],
);
// Il me suit encore, mais m'a bloqué : rien entre nous.
await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [BLOQUEUR, MOI]);

const RESTO = (await un(`insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`, [AUTRE])).id;
let minutes = 0;
const moment = async (auteur, visibilite = 'tout_le_monde', { statut = 'publie', souvenir = false, photo = null } = {}) =>
  (
    await un(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, est_souvenir, photo_url, cree_le)
       values ($1, $2, $3, $4, $5, $6, now() - make_interval(mins => $7)) returning id`,
      [auteur, RESTO, statut, visibilite, souvenir, photo, ++minutes],
    )
  ).id;
const adresser = (m, profil) =>
  db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [m, profil]);

await moment(MOI);
await moment(MOI, 'tout_le_monde', { statut: 'brouillon' });
await moment(MOI, 'tout_le_monde', { souvenir: true, photo: `${MOI}/p.jpg` });
await moment(SUIVI);
await adresser(await moment(SUIVI, 'sauf'), MOI); // « Sauf moi »
await adresser(await moment(SUIVI, 'sauf'), AUTRE);
await adresser(await moment(SUIVI, 'seulement'), MOI);
await adresser(await moment(SUIVI, 'seulement'), AUTRE);
await moment(INCONNU);
await adresser(await moment(INCONNU, 'seulement'), MOI);
await adresser(await moment(INCONNU, 'seulement'), AUTRE);
await moment(PRIVE);
await moment(BLOQUEUR);
// Un « Seulement… » d'un inconnu, adressé à une Table où je suis.
const TABLE = (await un(`insert into public.tables (nom, cree_par) values ('Les copains', $1) returning id`, [INCONNU])).id;
await db.query(`insert into public.membres_table (table_id, profil_id, statut) values ($1, $2, 'active'), ($1, $3, 'active')`, [
  TABLE,
  INCONNU,
  MOI,
]);
const parTable = await moment(INCONNU, 'seulement');
await db.query(`insert into public.associations_experience_table (souvenir_id, table_id, ajoute_par) values ($1, $2, $3)`, [
  parTable,
  TABLE,
  INCONNU,
]);
// Et quelques moments de plus de mon suivi, pour que la limite morde.
for (let i = 0; i < 6; i++) await moment(SUIVI);

// La requête de l'app jusqu'ici : mon réseau filtré côté app, sous la RLS.
const avant = async (uid, limite) => {
  const reseau = [uid, ...(await db.query(
    `select suivi_id from public.abonnements where suiveur_id = $1 and statut = 'accepte'`,
    [uid],
  )).rows.map((r) => r.suivi_id)];
  return (
    await lu(
      uid,
      `select id from public.souvenirs
       where statut = 'publie' and est_souvenir = false
         and (auteur_id = any($1::uuid[]) or visibilite = 'seulement')
       order by cree_le desc, id limit $2`,
      [reseau, limite],
    )
  ).rows.map((r) => r.id);
};
// La fonction, triée comme l'app la trie.
const apres = async (uid, limite) =>
  (await lu(uid, `select id from public.fil_du_reseau($1) order by cree_le desc, id`, [limite])).rows.map((r) => r.id);

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
console.log('\nLe Feed');

await test('les mêmes moments qu’avant, pour chacun et à chaque limite', async () => {
  for (const uid of comptes) {
    for (const limite of [1, 2, 3, 5, 8, 50]) {
      assert.deepEqual(await apres(uid, limite), await avant(uid, limite), `compte ${uid}, limite ${limite}`);
    }
  }
});

await test('mon Feed : ni brouillon, ni souvenir, ni « Sauf moi », ni ce qui ne m’est pas adressé', async () => {
  const vus = await apres(MOI, 50);
  const auteurs = (
    await db.query(`select auteur_id, visibilite from public.souvenirs where id = any($1)`, [vus])
  ).rows;
  assert.equal(vus.length, 1 + 1 + 1 + 1 + 6 + 1 + 1, 'moi, suivi (+ sauf autre, seulement moi, 6 de plus), inconnu adressé, par ma Table');
  assert.ok(!auteurs.some((a) => a.auteur_id === PRIVE), 'un profil privé qui ne m’a pas accepté');
  assert.ok(!auteurs.some((a) => a.auteur_id === BLOQUEUR), 'un compte qui m’a bloqué');
  assert.ok(vus.includes(parTable), 'par une Table où je suis');
});

await test('fermée sans compte, et toujours security definer', async () => {
  refuse(await en('anon', null, `select * from public.fil_du_reseau(5)`), '42501');
  const f = await un(`select prosecdef from pg_proc where proname = 'fil_du_reseau'`);
  assert.equal(f.prosecdef, true);
});

bilan();
