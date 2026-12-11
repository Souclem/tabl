// Le banc d'essai PGlite partagé : un faux Supabase en mémoire (rôles,
// auth.uid(), stockage), toutes les migrations rejouées, et de quoi
// tester les accès permis et refusés. Ne touche jamais à la vraie base.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   const banc = await bancSupabase();
//
// PGLITE_DIR change le dossier où PGlite est installé (défaut /tmp/tabl-pglite).
// `bancSupabase({ avant: '20261208000000' })` : seulement les migrations
// plus anciennes, pour mesurer une migration avant et après.

import { createRequire } from 'node:module';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { readdirSync, readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import assert from 'node:assert/strict';

export async function bancSupabase({ avant } = {}) {
  const dossierPglite = process.env.PGLITE_DIR ?? '/tmp/tabl-pglite';
  const req = createRequire(join(dossierPglite, 'package.json'));
  const charger = (spec) => import(pathToFileURL(req.resolve(spec)).href);
  const { PGlite } = await charger('@electric-sql/pglite');
  const { unaccent } = await charger('@electric-sql/pglite/contrib/unaccent');
  const { pg_trgm } = await charger('@electric-sql/pglite/contrib/pg_trgm');

  const racine = join(dirname(fileURLToPath(import.meta.url)), '..');
  const dossierMigrations = join(racine, 'supabase', 'migrations');
  const db = new PGlite({ extensions: { unaccent, pg_trgm } });

  // Les éléments de Supabase dont les migrations ont besoin, comme sur la
  // vraie base (`storage.objects.created_at` est daté par le stockage).
  await db.exec(`
    create role anon nologin;
    create role authenticated nologin;
    create role service_role nologin bypassrls; -- comme Supabase : la clé de service passe la RLS (les droits restent vérifiés)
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

    -- Comme sur la vraie base : chaque table créée par postgres donne
    -- d'office ces droits d'administration (pg_default_acl).
    alter default privileges for role postgres in schema public
      grant truncate, references, trigger, maintain on tables
      to anon, authenticated, service_role;
  `);
  const migrations = readdirSync(dossierMigrations)
    .filter((f) => f.endsWith('.sql') && (!avant || f < avant))
    .sort();
  for (const f of migrations) {
    try {
      await db.exec(readFileSync(join(dossierMigrations, f), 'utf8'));
    } catch (e) {
      console.error(`Migration en échec : ${f}\n  ${e.message}`);
      process.exit(2);
    }
  }
  console.log(`${migrations.length} migrations rejouées.`);

  /** Exécute [sql] sous [role], connecté comme [uid] (ou personne). */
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

  let nbTests = 0;
  let echecs = 0;
  async function test(nom, f) {
    try {
      await f();
      nbTests++;
      console.log(`  ok   ${nom}`);
    } catch (e) {
      echecs++;
      console.error(`  ECHEC ${nom}\n        ${e.message}`);
      process.exitCode = 1;
    }
  }

  return {
    db,
    en,
    /** Comme l'app : un utilisateur connecté. */
    lu: (uid, sql, params) => en('authenticated', uid, sql, params),
    test,
    refuse(r, code) {
      assert.equal(r.ok, false, `devait être refusé, a réussi : ${JSON.stringify(r.rows)}`);
      if (code) assert.equal(r.code, code, `code ${r.code} (${r.message})`);
    },
    reussit: (r) => assert.equal(r.ok, true, `${r.code} ${r.message}`),
    /** Un uuid lisible : id(1) = 00000000-…-000000000001. */
    id: (n) => `00000000-0000-0000-0000-${String(n).padStart(12, '0')}`,
    bilan() {
      console.log(`\n${nbTests} tests réussis${echecs ? `, ${echecs} en échec` : ''}.`);
    },
  };
}
