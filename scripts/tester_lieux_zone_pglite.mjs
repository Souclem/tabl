// Test PGlite de la carte où l'on choisit un restaurant (migrations
// 20261203020000_lieux_zone.sql puis 20261203030000_lieux_zone_groupes.sql) :
// `lieux_zone` rend, pour la zone regardée, les lieux un par un là où ils
// sont épars et un groupe chiffré là où ils sont serrés — chaque lieu
// compté une fois, jamais un lieu personnel ; les groupes ne bougent pas
// quand la carte se déplace et s'ouvrent en zoomant ; une zone immense
// est ramenée autour de son centre. Personne sans compte ne l'appelle.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_lieux_zone_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

// ------------------------------------------------------------
//  Données (créées en superutilisateur, donc hors policies)
// ------------------------------------------------------------
const MOI = id(1);
const AUTRE = id(2);
for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [AUTRE, 'autre'],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}

// Liège, place Saint-Lambert.
const LAT = 50.6455;
const LNG = 5.5733;

let n = 0;
const lignes = [];
/** Un lieu de l'annuaire (inséré par paquets plus bas). */
function annuaire(nom, lat, lng) {
  lignes.push([`fsq-${++n}`, nom, lat, lng]);
  return `fsq-${n}`;
}

// Le centre, serré : 600 lieux dans un carré de ~150 m (un pâté de maisons
// dense, comme le Carré), tirés toujours de la même façon.
let graine = 7;
const hasard = () => ((graine = (graine * 16807) % 2147483647) / 2147483647);
for (let i = 0; i < 600; i++) {
  annuaire(`Serré ${i}`, LAT + (hasard() - 0.5) * 0.0014, LNG + (hasard() - 0.5) * 0.002);
}
// À l'écart (~600 m à l'est) : deux lieux seuls, loin l'un de l'autre.
annuaire('Seul A', LAT + 0.002, LNG + 0.009);
annuaire('Seul B', LAT - 0.003, LNG + 0.0085);
// Trois au même endroit (une galerie), loin du reste.
for (const nom of ['Galerie 1', 'Galerie 2', 'Galerie 3']) annuaire(nom, LAT - 0.004, LNG - 0.008);
// Deux voisins de palier, loin du reste : sous le seuil, chacun son nom.
annuaire('Palier 1', LAT + 0.004, LNG - 0.008);
annuaire('Palier 2', LAT + 0.004, LNG - 0.008);
// Loin (5 km au nord).
annuaire('Loin', LAT + 0.05, LNG);

for (let i = 0; i < lignes.length; i += 200) {
  const paquet = lignes.slice(i, i + 200);
  await db.query(
    `insert into public.lieux_reference (fsq_place_id, nom, ville, pays, latitude, longitude, nom_recherche)
     values ${paquet.map((_, j) => `($${j * 4 + 1}, $${j * 4 + 2}, 'Liège', 'BE', $${j * 4 + 3}, $${j * 4 + 4}, lower($${j * 4 + 2}))`).join(', ')}`,
    paquet.flat(),
  );
}

// Un restaurant de Tabl, recopié de l'annuaire (même fsq_place_id), à
// l'écart : rendu une fois, avec son id.
const fsqBibo = annuaire('Bibo', LAT - 0.0035, LNG + 0.0045);
await db.query(
  `insert into public.lieux_reference (fsq_place_id, nom, ville, pays, latitude, longitude, nom_recherche)
   values ($1, 'Bibo', 'Liège', 'BE', $2, $3, 'bibo')`,
  [fsqBibo, LAT - 0.0035, LNG + 0.0045],
);
await db.query(
  `insert into public.restaurants (nom, ville, cree_par, fsq_place_id, latitude, longitude)
   values ('Bibo', 'Liège', $1, $2, $3, $4)`,
  [AUTRE, fsqBibo, LAT - 0.0035, LNG + 0.0045],
);
// Un lieu personnel (sans position, comme la contrainte l'exige).
await db.query(
  `insert into public.restaurants (nom, ville, cree_par, prive, genre) values ('Chez mes parents', '', $1, true, 'ailleurs')`,
  [MOI],
);
const TOTAL_PROCHES = 600 + 2 + 3 + 2 + 1; // tout sauf « Loin »

// La zone d'un écran (élargie de moitié, comme l'app) au zoom 16 autour du
// centre : ~0,012° de haut, ~0,016° de large.
const zone = { sud: LAT - 0.006, ouest: LNG - 0.0105, nord: LAT + 0.006, est: LNG + 0.0105 };
const decalee = (z, dLat, dLng) => ({ sud: z.sud + dLat, ouest: z.ouest + dLng, nord: z.nord + dLat, est: z.est + dLng });

const appel = (uid, z, zoom = 16) =>
  lu(uid, `select * from public.lieux_zone($1, $2, $3, $4, $5)`, [z.sud, z.ouest, z.nord, z.est, zoom]);
const somme = (rows) => rows.reduce((s, l) => s + l.nombre, 0);
const groupes = (rows) => rows.filter((l) => l.nombre > 1);
const seuls = (rows) => rows.filter((l) => l.nombre === 1);

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
await test('chaque lieu de la zone compté une fois, seul ou dans un groupe', async () => {
  const r = await appel(MOI, zone);
  reussit(r);
  assert.equal(somme(r.rows), TOTAL_PROCHES);
  assert.ok(!r.rows.some((l) => l.nom === 'Loin'));
});

await test('serrés : des groupes chiffrés, peu de lignes', async () => {
  const r = await appel(MOI, zone);
  const g = groupes(r.rows);
  assert.ok(g.length > 0);
  assert.ok(g.every((l) => l.nom === null && l.restaurant_id === null && l.fsq_place_id === null));
  // 608 lieux, mais une poignée de lignes : la carte ne charge pas tout.
  assert.ok(r.rows.length < 80, `${r.rows.length} lignes`);
  console.log(`       ${r.rows.length} lignes : ${seuls(r.rows).length} seuls, ${g.length} groupes`);
  const serresSeuls = seuls(r.rows).filter((l) => l.nom.startsWith('Serré'));
  assert.ok(serresSeuls.length < 30, `${serresSeuls.length} serrés montrés un par un`);
});

await test('épars : chacun son nom ; au-delà du seuil, un groupe', async () => {
  const r = await appel(MOI, zone);
  const noms = seuls(r.rows).map((l) => l.nom);
  for (const nom of ['Seul A', 'Seul B', 'Palier 1', 'Palier 2', 'Bibo']) assert.ok(noms.includes(nom), nom);
  assert.ok(!noms.some((nom) => nom.startsWith('Galerie')));
  assert.ok(groupes(r.rows).some((l) => l.nombre === 3 && Math.abs(l.latitude - (LAT - 0.004)) < 1e-9));
});

await test('un restaurant de Tabl rendu une fois, avec son id', async () => {
  const r = await appel(MOI, zone);
  const bibo = r.rows.filter((l) => l.fsq_place_id === fsqBibo);
  assert.equal(bibo.length, 1);
  assert.ok(bibo[0].restaurant_id);
});

await test('déplacer la carte : les mêmes groupes, au même endroit', async () => {
  const a = await appel(MOI, zone);
  const b = await appel(MOI, decalee(zone, 0.0013, -0.0021));
  const cle = (l) => `${l.nombre}@${l.latitude.toFixed(9)},${l.longitude.toFixed(9)}`;
  // Les groupes du centre, loin des bords des deux zones.
  const auCentre = (rows) =>
    new Set(groupes(rows).filter((l) => Math.abs(l.latitude - LAT) < 0.002 && Math.abs(l.longitude - LNG) < 0.003).map(cle));
  assert.deepEqual(auCentre(b.rows), auCentre(a.rows));
});

await test('en zoomant, les groupes s\'ouvrent', async () => {
  const petite = { sud: LAT - 0.0008, ouest: LNG - 0.0012, nord: LAT + 0.0008, est: LNG + 0.0012 };
  const z16 = await appel(MOI, petite, 16);
  const z19 = await appel(MOI, petite, 19);
  assert.ok(seuls(z19.rows).length > seuls(z16.rows).length);
  assert.ok(groupes(z19.rows).length > groupes(z16.rows).length);
  console.log(`       zoom 16 : ${seuls(z16.rows).length} seuls, ${groupes(z16.rows).length} groupes ; zoom 19 : ${seuls(z19.rows).length} seuls, ${groupes(z19.rows).length} groupes`);
});

await test('une zone immense est ramenée autour de son centre', async () => {
  const immense = { sud: LAT - 5, ouest: LNG - 5, nord: LAT + 5, est: LNG + 5 };
  const r = await appel(MOI, immense, 12);
  reussit(r);
  // Ramenée à ± 0,125° : « Loin » (0,05°) y est, tout est compté.
  assert.equal(somme(r.rows), TOTAL_PROCHES + 1);
  assert.ok(r.rows.length < 20, `${r.rows.length} lignes`);
  const tresLoin = decalee(immense, 0.2, 0);
  assert.equal((await appel(MOI, tresLoin, 12)).rows.length, 0);
});

await test('jamais un lieu personnel', async () => {
  const r = await appel(MOI, { sud: -89, ouest: -179, nord: 89, est: 179 }, 10);
  assert.ok(!r.rows.some((l) => l.nom === 'Chez mes parents'));
});

await test('personne sans compte ne l\'appelle', async () => {
  refuse(await en('anon', null, `select * from public.lieux_zone(50, 5, 51, 6, 14)`), '42501');
});

bilan();
