// Test PGlite des listes de restaurants et du style de couverture du profil
// (migrations 20261117000000_style_couverture.sql et 20261117010000_listes.sql) :
// rejoue toutes les migrations avec de faux éléments Supabase, puis teste accès
// permis et refusés.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_listes_pglite.mjs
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
const AUTEUR = id(1); // profil privé
const ABONNE = id(2); // abonné accepté de l'auteur
const ETRANGER = id(3); // aucun lien
const DEMANDEUR = id(4); // demande en attente
const OUVERT = id(5); // profil public
const BIBO = id(100);
const TUTTARA = id(101);
const CHEZ_MOI = id(102);
const L = { publique: id(201), privee: id(202), ouverte: id(203), ouverteP: id(204) };

for (const [n, pseudo] of [[1, 'auteur'], [2, 'abonne'], [3, 'etranger'], [4, 'demandeur'], [5, 'ouvert']]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [id(n), `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [id(n), pseudo]);
}
await db.query(`update public.profils set est_prive = true where id = $1`, [AUTEUR]);
await db.query(`update public.profils set est_prive = false where id = $1`, [OUVERT]);
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte'), ($3, $2, 'en_attente')`,
  [ABONNE, AUTEUR, DEMANDEUR],
);
await db.query(
  `insert into public.restaurants (id, nom, ville, cree_par) values ($1, 'Bibo', 'Liège', $3), ($2, 'Tuttara', 'Liège', $3)`,
  [BIBO, TUTTARA, AUTEUR],
);
await db.query(
  `insert into public.restaurants (id, nom, ville, cree_par, prive, genre) values ($1, 'Chez moi', '', $2, true, 'domicile')`,
  [CHEZ_MOI, AUTEUR],
);

// ------------------------------------------------------------
//  Style de couverture
// ------------------------------------------------------------
console.log('Style de couverture');
await test('par défaut, l\'affiche ivoire ; lisible par tous', async () => {
  const r = await lu(ETRANGER, `select style_couverture from public.profils where id = $1`, [AUTEUR]);
  reussit(r);
  assert.equal(r.rows[0].style_couverture, 'affiche_ivoire');
});
await test('je change le mien', async () => {
  const r = await lu(AUTEUR, `update public.profils set style_couverture = 'ardoise_verte' where id = $1`, [AUTEUR]);
  reussit(r);
  const v = await lu(ABONNE, `select style_couverture from public.profils where id = $1`, [AUTEUR]);
  assert.equal(v.rows[0].style_couverture, 'ardoise_verte');
});
await test('pas celui d\'un autre', async () => {
  const r = await lu(ETRANGER, `update public.profils set style_couverture = 'ardoise_noire' where id = $1`, [AUTEUR]);
  reussit(r);
  const v = await lu(AUTEUR, `select style_couverture from public.profils where id = $1`, [AUTEUR]);
  assert.equal(v.rows[0].style_couverture, 'ardoise_verte');
});
await test('un style inconnu est refusé', async () => {
  refuse(await lu(AUTEUR, `update public.profils set style_couverture = 'neon' where id = $1`, [AUTEUR]), '23514');
});

// ------------------------------------------------------------
//  Listes
// ------------------------------------------------------------
console.log('Listes');
await test('je crée mes listes, publique et privée', async () => {
  reussit(await lu(AUTEUR, `insert into public.listes (id, auteur_id, nom, publique) values ($1, $3, 'Liège, mes préférés', true), ($2, $3, 'Secret', false)`, [L.publique, L.privee, AUTEUR]));
  reussit(await lu(OUVERT, `insert into public.listes (id, auteur_id, nom, publique) values ($1, $3, 'Brunchs', true), ($2, $3, 'Pour moi', false)`, [L.ouverte, L.ouverteP, OUVERT]));
});
await test('pas une liste au nom d\'un autre', async () => {
  refuse(await lu(ETRANGER, `insert into public.listes (auteur_id, nom) values ($1, 'Pirate')`, [AUTEUR]), '42501');
});
await test('un nom vide est refusé', async () => {
  refuse(await lu(AUTEUR, `insert into public.listes (auteur_id, nom) values ($1, '   ')`, [AUTEUR]), '23514');
});
await test('j\'y range des restaurants, dans mon ordre', async () => {
  reussit(await lu(AUTEUR, `insert into public.listes_restaurants (liste_id, restaurant_id, rang) values ($1, $2, 0), ($1, $3, 1), ($4, $2, 0)`, [L.publique, BIBO, TUTTARA, L.privee]));
  reussit(await lu(AUTEUR, `update public.listes_restaurants set rang = 5 where liste_id = $1 and restaurant_id = $2`, [L.publique, BIBO]));
});
await test('jamais un lieu personnel', async () => {
  refuse(await lu(AUTEUR, `insert into public.listes_restaurants (liste_id, restaurant_id) values ($1, $2)`, [L.publique, CHEZ_MOI]), '42501');
});
await test('deux fois le même restaurant : refusé', async () => {
  refuse(await lu(AUTEUR, `insert into public.listes_restaurants (liste_id, restaurant_id) values ($1, $2)`, [L.publique, BIBO]), '23505');
});
await test('personne d\'autre ne touche à ma liste', async () => {
  refuse(await lu(ABONNE, `insert into public.listes_restaurants (liste_id, restaurant_id) values ($1, $2)`, [L.publique, TUTTARA]), '42501');
  const m = await lu(ABONNE, `update public.listes set nom = 'Volée' where id = $1`, [L.publique]);
  reussit(m);
  assert.equal(m.nb, 0);
  const s = await lu(ABONNE, `delete from public.listes_restaurants where liste_id = $1`, [L.publique]);
  reussit(s);
  assert.equal(s.nb, 0);
});
const voit = async (uid, liste) => (await lu(uid, `select id from public.listes where id = $1`, [liste])).rows.length === 1;
const voitRestos = async (uid, liste) => (await lu(uid, `select restaurant_id from public.listes_restaurants where liste_id = $1`, [liste])).rows.length;
await test('profil privé : la liste publique pour ses abonnés acceptés seulement', async () => {
  assert.equal(await voit(AUTEUR, L.publique), true);
  assert.equal(await voit(ABONNE, L.publique), true);
  assert.equal(await voitRestos(ABONNE, L.publique), 2);
  assert.equal(await voit(ETRANGER, L.publique), false);
  assert.equal(await voit(DEMANDEUR, L.publique), false);
  assert.equal(await voitRestos(ETRANGER, L.publique), 0);
});
await test('une liste privée : son auteur seul', async () => {
  assert.equal(await voit(AUTEUR, L.privee), true);
  assert.equal(await voit(ABONNE, L.privee), false);
  assert.equal(await voitRestos(ABONNE, L.privee), 0);
});
await test('profil public : la liste publique pour tous, la privée pour lui seul', async () => {
  assert.equal(await voit(ETRANGER, L.ouverte), true);
  assert.equal(await voit(ETRANGER, L.ouverteP), false);
});
await test('enregistrer une liste qu\'on voit, pas la sienne ni une invisible', async () => {
  reussit(await lu(ABONNE, `insert into public.listes_enregistrees (profil_id, liste_id) values ($1, $2)`, [ABONNE, L.publique]));
  refuse(await lu(AUTEUR, `insert into public.listes_enregistrees (profil_id, liste_id) values ($1, $2)`, [AUTEUR, L.publique]), '42501');
  refuse(await lu(ETRANGER, `insert into public.listes_enregistrees (profil_id, liste_id) values ($1, $2)`, [ETRANGER, L.publique]), '42501');
  refuse(await lu(ETRANGER, `insert into public.listes_enregistrees (profil_id, liste_id) values ($1, $2)`, [ABONNE, L.ouverte]), '42501');
});
await test('je vois seulement mes enregistrements', async () => {
  assert.equal((await lu(ABONNE, `select * from public.listes_enregistrees`)).rows.length, 1);
  assert.equal((await lu(AUTEUR, `select * from public.listes_enregistrees`)).rows.length, 0);
});
await test('une liste repassée en privée disparaît aussi de chez qui l\'a enregistrée', async () => {
  reussit(await lu(AUTEUR, `update public.listes set publique = false where id = $1`, [L.publique]));
  assert.equal(await voit(ABONNE, L.publique), false);
  reussit(await lu(AUTEUR, `update public.listes set publique = true where id = $1`, [L.publique]));
});
await test('supprimer sa liste emporte ses restaurants et ses enregistrements', async () => {
  reussit(await lu(AUTEUR, `delete from public.listes where id = $1`, [L.publique]));
  const r = await db.query(`select count(*)::int n from public.listes_restaurants where liste_id = $1`, [L.publique]);
  assert.equal(r.rows[0].n, 0);
  const e = await db.query(`select count(*)::int n from public.listes_enregistrees where liste_id = $1`, [L.publique]);
  assert.equal(e.rows[0].n, 0);
});
await test('supprimer un compte emporte ses listes', async () => {
  await db.query(`delete from public.profils where id = $1`, [OUVERT]);
  const r = await db.query(`select count(*)::int n from public.listes where auteur_id = $1`, [OUVERT]);
  assert.equal(r.rows[0].n, 0);
});

console.log(`\n${nbTests} tests réussis.`);
