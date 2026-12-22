// Test PGlite de l'aperçu d'un restaurant sur la carte (migration
// 20261201010000_apercu_carte.sql) : `lieux_carte` et
// `lieux_reseau_etendu` rendent le jour de chaque ressenti (dans le même
// ordre) et quatre visages ; rien de ce que je ne peux pas voir n'y
// apparaît, et les deux restent fermées sans compte.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_apercu_carte_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const MOI = id(1);
const PROCHES = [2, 3, 4, 5, 6].map(id);
const [LEA, PRIVE] = [7, 8].map(id);
for (const [i, uid] of [MOI, ...PROCHES, LEA, PRIVE].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, `proche${i}`],
  );
}
// Le réseau étendu : Léa, publique, et un compte privé.
await db.query(`update public.profils set est_prive = (id = $1)`, [PRIVE]);
for (const p of PROCHES) {
  await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, p]);
}
for (const e of [LEA, PRIVE]) {
  await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [
    PROCHES[0],
    e,
  ]);
}

const resto = async (nom) =>
  (
    await un(
      `insert into public.restaurants (nom, ville, latitude, longitude, cree_par)
       values ($1, 'Liège', 50.64, 5.57, $2) returning id`,
      [nom, MOI],
    )
  ).id;
const BIBO = await resto('Bibo');
const ETENDU = await resto('Étendu');
const moment = (auteur, restaurant, jour, emotion, visibilite = 'tout_le_monde') =>
  db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, emotion, date_visite)
     values ($1, $2, 'publie', $3, $4, $5)`,
    [auteur, restaurant, visibilite, emotion, jour],
  );
await moment(PROCHES[0], BIBO, '2025-06-01', '😞');
await moment(PROCHES[0], BIBO, '2026-09-01', '🤩');
await moment(PROCHES[1], BIBO, '2026-08-01', '😍');
// Sans ressenti : pas de jour non plus.
await moment(PROCHES[2], BIBO, '2026-07-01', null);
await moment(PROCHES[3], BIBO, '2024-01-01', '🙂');
await moment(PROCHES[4], BIBO, '2023-01-01', null);
// Le mien, et un moment qui ne m'est pas adressé : ils ne comptent pas.
await moment(MOI, BIBO, '2026-10-01', '😕');
await moment(PROCHES[4], BIBO, '2026-10-02', '😕', 'seulement');
await moment(LEA, ETENDU, '2026-05-01', '😍');
await moment(PRIVE, ETENDU, '2026-06-01', '😞');

const jours = `array(select to_char(d, 'YYYY-MM-DD') from unnest(ressentis_dates) with ordinality as t(d, n) order by n) as jours`;
const ZONE = '50.6, 5.5, 50.7, 5.6';

await test('le jour de chaque ressenti, dans le même ordre', async () => {
  const [l] = (await lu(MOI, `select *, ${jours} from public.lieux_carte(${ZONE})`)).rows;
  assert.equal(l.nom, 'Bibo');
  assert.deepEqual(l.ressentis, ['🤩', '😍', '😞', '🙂']);
  assert.deepEqual(l.jours, ['2026-09-01', '2026-08-01', '2025-06-01', '2024-01-01']);
});

await test('quatre visages, les plus fidèles d’abord', async () => {
  const [l] = (await lu(MOI, `select * from public.lieux_carte(${ZONE})`)).rows;
  assert.equal(l.amis, 5);
  assert.deepEqual(l.visages_pseudos, ['proche1', 'proche2', 'proche3', 'proche4']);
  assert.equal(l.visages_photos.length, 4);
  // Le compte de chacun, dans le même ordre : sa tête ouvre son profil.
  assert.deepEqual(l.visages_ids, PROCHES.slice(0, 4));
});

await test('le réseau étendu : jamais le jour d’un compte privé', async () => {
  const [l] = (await lu(MOI, `select *, ${jours} from public.lieux_reseau_etendu(${ZONE})`)).rows;
  assert.equal(l.nom, 'Étendu');
  assert.equal(l.personnes, 2);
  assert.deepEqual(l.ressentis, ['😍']);
  assert.deepEqual(l.jours, ['2026-05-01']);
  assert.deepEqual(l.visages_pseudos, ['proche6']);
  assert.deepEqual(l.visages_ids, [LEA], 'jamais celui d’un compte privé');
});

await test('un lieu sans ressenti : des listes vides, pas de null', async () => {
  const [l] = (await lu(PROCHES[1], `select * from public.lieux_carte(${ZONE}, p_mode => 'moi')`)).rows;
  assert.deepEqual(l.ressentis, []);
  assert.deepEqual(l.ressentis_dates, []);
  assert.deepEqual(l.visages_ids, []);
});

await test('fermées sans compte, et toujours security definer', async () => {
  for (const nom of ['lieux_carte', 'lieux_reseau_etendu']) {
    refuse(await en('anon', null, `select * from public.${nom}(0, 0, 1, 1)`), '42501');
    const f = await un(`select prosecdef from pg_proc where proname = $1`, [nom]);
    assert.equal(f.prosecdef, true, nom);
  }
});

bilan();
