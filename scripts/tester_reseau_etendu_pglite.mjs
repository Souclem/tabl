// Test PGlite du réseau étendu sur la carte (migration
// 20261201000000_reseau_etendu.sql) : `lieux_reseau_etendu` montre les
// restaurants des abonnements de mes abonnements, en entier pour un
// compte qui me laisse voir le moment, réduits à un nombre pour les
// autres ; jamais un « Seulement… », un « Sauf moi », un compte bloqué,
// un brouillon, ni ce que mes abonnements font déjà voir.
// `moments_reseau_etendu` ne rend que ce que je peux voir.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_reseau_etendu_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

// ------------------------------------------------------------
//  Données (créées en superutilisateur, donc hors policies)
// ------------------------------------------------------------
const [MOI, SUIVI, PUBLIC, PRIVE, BLOQUE, DEJA, INCONNU, ATTENTE, AUTRE] = [1, 2, 3, 4, 5, 6, 7, 8, 9].map(id);
const pseudos = new Map([
  [MOI, 'moi'],
  [SUIVI, 'suivi'],
  [PUBLIC, 'lea'],
  [PRIVE, 'prive'],
  [BLOQUE, 'bloque'],
  [DEJA, 'deja'],
  [INCONNU, 'inconnu'],
  [ATTENTE, 'attente'],
  [AUTRE, 'autre'],
]);
for (const [uid, pseudo] of pseudos) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`, [
    uid,
    pseudo,
  ]);
}
// Tout le monde public, sauf PRIVE (le réglage par défaut de l'app).
await db.query(`update public.profils set est_prive = (id = $1)`, [PRIVE]);
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values
     ($1, $2, 'accepte'), ($1, $6, 'accepte'),
     ($2, $1, 'accepte'), ($2, $3, 'accepte'), ($2, $4, 'accepte'),
     ($2, $5, 'accepte'), ($2, $6, 'accepte'), ($2, $7, 'en_attente')`,
  [MOI, SUIVI, PUBLIC, PRIVE, BLOQUE, DEJA, ATTENTE],
);
await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [BLOQUE, MOI]);

const resto = async (nom, latitude, longitude, categories = ['Italian Restaurant']) =>
  (
    await un(
      `insert into public.restaurants (nom, ville, latitude, longitude, categories, cree_par)
       values ($1, 'Liège', $2, $3, $4, $5) returning id`,
      [nom, latitude, longitude, categories, AUTRE],
    )
  ).id;
const R1 = await resto('Bibo', 50.64, 5.57);
const R2 = await resto('Lvino', 50.641, 5.571, ['Wine Bar']);
const R3 = await resto('Le Thème', 50.642, 5.572);
const LOIN = await resto('À Namur', 50.46, 4.86);

let minutes = 0;
const moment = async (auteur, restaurant, { visibilite = 'tout_le_monde', statut = 'publie', emotion = null, photo = null } = {}) =>
  (
    await un(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, emotion, photo_url, date_visite, cree_le)
       values ($1, $2, $3, $4, $5, $6, current_date - $7::int, now() - make_interval(mins => $7)) returning id`,
      [auteur, restaurant, statut, visibilite, emotion, photo, ++minutes],
    )
  ).id;
const adresser = (m, profil) =>
  db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [m, profil]);

// R1 : un compte public et un compte privé du réseau étendu.
const publicR1 = await moment(PUBLIC, R1, { emotion: '😍', photo: `${PUBLIC}/r1.jpg` });
const priveR1 = await moment(PRIVE, R1, { emotion: '🤩', photo: `${PRIVE}/r1.jpg` });
// R2 : le compte privé seul, et un « Sauf… » qui ne m'exclut pas.
await moment(PRIVE, R2, { emotion: '😕' });
await adresser(await moment(PRIVE, R2, { visibilite: 'sauf' }), AUTRE);
// R3 : rien qui compte.
await adresser(await moment(PRIVE, R3, { visibilite: 'seulement' }), AUTRE);
await adresser(await moment(PRIVE, R3, { visibilite: 'sauf' }), MOI);
await moment(BLOQUE, R3);
await moment(INCONNU, R3);
await moment(ATTENTE, R3);
await moment(DEJA, R3);
await moment(SUIVI, R3);
await moment(PUBLIC, R3, { statut: 'brouillon' });
// Hors de la zone regardée.
await moment(PUBLIC, LOIN);

const LIEGE = [50.6, 5.5, 50.7, 5.6];
const lieux = async (uid, zone = LIEGE, categories = null) =>
  (
    await lu(uid, `select * from public.lieux_reseau_etendu($1, $2, $3, $4, $5) order by nom`, [...zone, categories])
  ).rows;

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
console.log('\nLe réseau étendu sur la carte');

await test('les restaurants des abonnements de mes abonnements, dans la zone', async () => {
  assert.deepEqual(
    (await lieux(MOI)).map((l) => l.nom),
    ['Bibo', 'Lvino'],
    'ni « Seulement… », ni « Sauf moi », ni bloqué, ni inconnu, ni demande en attente, ni mes abonnements, ni brouillon, ni hors zone',
  );
});

await test('un compte public en entier, un compte privé réduit à un nombre', async () => {
  const [bibo, lvino] = await lieux(MOI);
  assert.equal(bibo.personnes, 2);
  assert.deepEqual(bibo.ressentis, ['😍'], 'la note du seul compte public');
  assert.deepEqual(bibo.visages_pseudos, ['lea']);
  assert.equal(bibo.photo, `${PUBLIC}/r1.jpg`);
  assert.equal(lvino.personnes, 1, 'deux moments, une seule personne');
  assert.deepEqual(lvino.ressentis, []);
  assert.deepEqual(lvino.visages_pseudos, []);
  assert.equal(lvino.photo, null);
  assert.equal(lvino.derniere_visite, null, 'ni quand');
});

await test('le filtre de cuisine', async () => {
  assert.deepEqual(
    (await lieux(MOI, LIEGE, ['Wine Bar'])).map((l) => l.nom),
    ['Lvino'],
  );
});

await test('chacun son réseau étendu : rien pour qui ne suit personne', async () => {
  assert.deepEqual(await lieux(INCONNU), []);
});

await test('sur la fiche, seulement les publications que je peux voir', async () => {
  const vus = (await lu(MOI, `select id from public.moments_reseau_etendu($1)`, [R1])).rows.map((r) => r.id);
  assert.deepEqual(vus, [publicR1]);
  assert.ok(!vus.includes(priveR1));
  const r3 = (await lu(MOI, `select id from public.moments_reseau_etendu($1)`, [R3])).rows;
  assert.deepEqual(r3, [], 'ni brouillon, ni bloqué, ni mes abonnements, ni inconnu');
});

await test('fermées sans compte, et toujours security definer', async () => {
  refuse(await en('anon', null, `select * from public.lieux_reseau_etendu(0, 0, 1, 1)`), '42501');
  refuse(await en('anon', null, `select * from public.moments_reseau_etendu('${R1}')`), '42501');
  for (const nom of ['lieux_reseau_etendu', 'moments_reseau_etendu']) {
    const f = await un(`select prosecdef from pg_proc where proname = $1`, [nom]);
    assert.equal(f.prosecdef, true, nom);
  }
});

bilan();
