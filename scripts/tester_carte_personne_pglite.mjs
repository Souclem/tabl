// Test PGlite de la carte d'une personne, depuis son profil
// (migration 20261117020000_carte_d_une_personne.sql) : rejoue toutes les
// migrations avec de faux éléments Supabase, puis vérifie ce que
// `lieux_carte(p_personne => …)` montre et cache.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_carte_personne_pglite.mjs
//
// PGLITE_DIR change le dossier où PGlite est installé (défaut /tmp/tabl-pglite).
// Ne touche jamais à la vraie base : tout vit en mémoire.

import { createRequire } from 'node:module';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { readdirSync, readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import assert from 'node:assert/strict';

const dossierPglite = process.env.PGLITE_DIR ?? '/tmp/tabl-pglite';
const req = createRequire(join(dossierPglite, 'package.json'));
const charger = (spec) => import(pathToFileURL(req.resolve(spec)).href);
const { PGlite } = await charger('@electric-sql/pglite');
const { unaccent } = await charger('@electric-sql/pglite/contrib/unaccent');
const { pg_trgm } = await charger('@electric-sql/pglite/contrib/pg_trgm');

const racine = join(dirname(fileURLToPath(import.meta.url)), '..');
const dossierMigrations = join(racine, 'supabase', 'migrations');

const db = new PGlite({ extensions: { unaccent, pg_trgm } });

// ------------------------------------------------------------
//  Faux Supabase
// ------------------------------------------------------------
await db.exec(`
  create role anon nologin;
  create role authenticated nologin;
  create role service_role nologin;
  create schema extensions;
  create schema auth;
  create schema storage;
  grant usage on schema public, extensions to anon, authenticated, service_role;
  grant usage on schema auth, storage to anon, authenticated, service_role;

  create table auth.users (id uuid primary key, email text);

  create function auth.uid() returns uuid language sql stable as $$
    select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
  $$;
  grant execute on function auth.uid() to anon, authenticated, service_role;

  create table storage.buckets (
    id text primary key, name text, public boolean default false,
    file_size_limit bigint, allowed_mime_types text[]
  );
  create table storage.objects (
    id uuid primary key default gen_random_uuid(),
    bucket_id text, name text,
    created_at timestamptz not null default now(), owner uuid
  );
  alter table storage.objects enable row level security;
  create function storage.foldername(name text) returns text[]
    language sql immutable as $$ select string_to_array(name, '/') $$;
`);
// unaccent / pg_trgm sont créés par les migrations (`create extension … with
// schema extensions`) : on laisse faire, sinon on les installe d'avance.
const migrations = readdirSync(dossierMigrations).filter((f) => f.endsWith('.sql')).sort();
for (const f of migrations) {
  try {
    await db.exec(readFileSync(join(dossierMigrations, f), 'utf8'));
  } catch (e) {
    console.error(`Migration en échec : ${f}\n  ${e.message}`);
    process.exit(2);
  }
}
console.log(`${migrations.length} migrations rejouées.`);

// ------------------------------------------------------------
//  Outils de test
// ------------------------------------------------------------
async function en(role, uid, sql, params = []) {
  await db.exec(`set role ${role}`);
  try {
    await db.query(`select set_config('request.jwt.claim.sub', $1, false)`, [uid ?? '']);
    try {
      const r = await db.query(sql, params);
      return { ok: true, rows: r.rows, nb: r.affectedRows ?? r.rows.length };
    } catch (e) {
      return { ok: false, code: e.code, message: e.message };
    }
  } finally {
    await db.exec('reset role');
  }
}
const lu = (uid, sql, params) => en('authenticated', uid, sql, params);

let nbTests = 0;
async function test(nom, f) {
  try {
    await f();
    nbTests++;
    console.log(`  ok   ${nom}`);
  } catch (e) {
    console.error(`  ECHEC ${nom}\n        ${e.message}`);
    process.exitCode = 1;
  }
}
const refuse = (r, code) => {
  assert.equal(r.ok, false, `devait être refusé, a réussi : ${JSON.stringify(r.rows)}`);
  if (code) assert.equal(r.code, code, `code ${r.code} (${r.message})`);
};
const reussit = (r) => assert.equal(r.ok, true, `${r.code} ${r.message}`);

// ------------------------------------------------------------
//  Données (créées en superutilisateur)
// ------------------------------------------------------------
const id = (n) => `00000000-0000-0000-0000-${String(n).padStart(12, '0')}`;
const PRIVE = id(1); // profil privé
const ABONNE = id(2); // abonné accepté de PRIVE
const ETRANGER = id(3); // ne suit personne
const OUVERT = id(5); // profil public
const NOMME = id(6); // à qui un moment « Seulement… » est adressé
const BIBO = id(100); // où PRIVE est allé
const TUTTARA = id(101); // où OUVERT est allé (tout le monde)
const SECRET = id(102); // où OUVERT est allé (« Seulement… » NOMME)
const PROJET = id(103); // brouillon d'OUVERT

for (const [n, pseudo] of [[1, 'prive'], [2, 'abonne'], [3, 'etranger'], [5, 'ouvert'], [6, 'nomme']]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [id(n), `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [id(n), pseudo]);
}
await db.query(`update public.profils set est_prive = true where id = $1`, [PRIVE]);
await db.query(`update public.profils set est_prive = false where id = $1`, [OUVERT]);
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`,
  [ABONNE, PRIVE],
);
for (const [r, nom, lat] of [[BIBO, 'Bibo', 50.64], [TUTTARA, 'Tuttara', 50.65], [SECRET, 'Secret', 50.66], [PROJET, 'Projet', 50.67]]) {
  await db.query(
    `insert into public.restaurants (id, nom, ville, cree_par, latitude, longitude) values ($1, $2, 'Liège', $3, $4, 5.57)`,
    [r, nom, OUVERT, lat],
  );
}
async function moment(auteur, lieu, { statut = 'publie', visibilite = 'tout_le_monde' } = {}) {
  const r = await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite)
     values ($1, $2, $3, $4) returning id`,
    [auteur, lieu, statut, visibilite],
  );
  return r.rows[0].id;
}
await moment(PRIVE, BIBO);
await moment(OUVERT, TUTTARA);
const secret = await moment(OUVERT, SECRET, { visibilite: 'seulement' });
await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [secret, NOMME]);
await moment(OUVERT, PROJET, { statut: 'brouillon' });

const carte = async (moi, personne) => {
  const r = await lu(
    moi,
    `select nom from public.lieux_carte(-90, -180, 90, 180, p_personne => $1::uuid, p_limite => 5000) order by nom`,
    [personne],
  );
  reussit(r);
  return r.rows.map((x) => x.nom);
};

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
console.log('La carte d\'une personne');
await test('un profil public que je ne suis pas : ses moments ouverts à tous', async () => {
  assert.deepEqual(await carte(ETRANGER, OUVERT), ['Tuttara']);
});
await test('jamais son « Seulement… » qui ne m\'est pas adressé, ni ses brouillons', async () => {
  const lieux = await carte(ETRANGER, OUVERT);
  assert.ok(!lieux.includes('Secret'));
  assert.ok(!lieux.includes('Projet'));
});
await test('à qui il est adressé, le « Seulement… » se voit', async () => {
  assert.deepEqual(await carte(NOMME, OUVERT), ['Secret', 'Tuttara']);
});
await test('un profil privé que je ne suis pas : rien', async () => {
  assert.deepEqual(await carte(ETRANGER, PRIVE), []);
});
await test('un profil privé que je suis : ses moments', async () => {
  assert.deepEqual(await carte(ABONNE, PRIVE), ['Bibo']);
});
await test('sans personne demandée, rien ne change : pas les inconnus', async () => {
  assert.deepEqual(await carte(ETRANGER, null), []);
});
await test('pas pour un visiteur non connecté', async () => {
  const r = await en('anon', null, `select * from public.lieux_carte(-90, -180, 90, 180, p_personne => $1::uuid)`, [OUVERT]);
  refuse(r);
});

console.log(`\n${nbTests} tests réussis.`);
