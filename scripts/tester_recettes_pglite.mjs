// Test PGlite des recettes (migrations 20261124000000_recettes.sql et
// 20261207000000_recettes_photos.sql, plusieurs photos) :
// rejoue toutes les migrations avec de faux éléments Supabase, puis vérifie
// qui lit, écrit, change et supprime une recette, et qui voit sa photo dans
// le stockage.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_recettes_pglite.mjs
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
const AUTEUR = id(1); // profil privé, qui cuisine
const ABONNE = id(2); // abonné accepté d'AUTEUR
const ETRANGER = id(3); // ne suit personne
const MAISON = id(100);

for (const [n, pseudo] of [[1, 'auteur'], [2, 'abonne'], [3, 'etranger']]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [id(n), `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [id(n), pseudo]);
}
await db.query(`update public.profils set est_prive = true where id = $1`, [AUTEUR]);
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`,
  [ABONNE, AUTEUR],
);
await db.query(
  `insert into public.restaurants (id, nom, ville, cree_par, prive, genre) values ($1, 'Chez moi', '', $2, true, 'domicile')`,
  [MAISON, AUTEUR],
);
const photoRecette = `${AUTEUR}/m1-recette.jpg`;
async function momentChezMoi(statut = 'publie') {
  const r = await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite)
     values ($1, $2, $3, 'tout_le_monde') returning id`,
    [AUTEUR, MAISON, statut],
  );
  return r.rows[0].id;
}
const moment = await momentChezMoi();
const brouillon = await momentChezMoi('brouillon');
const momentSansRecette = await momentChezMoi();
// Une photo posée dans le dossier de quelqu'un d'autre, référencée par une
// recette de l'auteur : jamais lisible par ce biais.
const photoBrouillon = `${AUTEUR}/m2-recette.jpg`;
const photoAutreDossier = `${ETRANGER}/vol.jpg`;
const momentVol = await momentChezMoi();
// Plusieurs photos : `photos` les garde toutes, `photo_url` la première.
const momentPhotos = await momentChezMoi();
const photosPlusieurs = [0, 1, 2].map((n) => `${AUTEUR}/m5-recette-${n}.jpg`);
const photoVoleePhotos = `${ETRANGER}/vol-2.jpg`;
await db.query(`grant select on storage.objects to authenticated`);
for (const nom of [
  photoRecette,
  photoBrouillon,
  photoAutreDossier,
  ...photosPlusieurs,
  photoVoleePhotos,
]) {
  await db.query(`insert into storage.objects (bucket_id, name) values ('souvenirs', $1)`, [nom]);
}

const ecrit = (uid, souvenir, auteur, texte, photo) =>
  lu(
    uid,
    `insert into public.recettes (souvenir_id, auteur_id, texte, photo_url) values ($1, $2, $3, $4)`,
    [souvenir, auteur, texte, photo],
  );

const voit = async (moi, nom) => {
  const r = await lu(moi, `select name from storage.objects where bucket_id = 'souvenirs' and name = $1`, [nom]);
  reussit(r);
  return r.rows.length === 1;
};
const texteVu = async (moi, souvenir) => {
  const r = await lu(moi, `select texte from public.recettes where souvenir_id = $1`, [souvenir]);
  reussit(r);
  return r.rows[0]?.texte;
};

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
console.log('Les recettes');
await test('l\'auteur joint une recette à son moment', async () => {
  reussit(await ecrit(AUTEUR, moment, AUTEUR, 'Pâte, tomates, basilic.', photoRecette));
  reussit(await ecrit(AUTEUR, brouillon, AUTEUR, null, photoBrouillon));
  reussit(await ecrit(AUTEUR, momentVol, AUTEUR, 'Volée', photoAutreDossier));
});
await test('une seule recette par moment', async () => {
  refuse(await ecrit(AUTEUR, moment, AUTEUR, 'Deuxième', null), '23505');
});
await test('personne d\'autre n\'en joint une à son moment', async () => {
  refuse(await ecrit(ABONNE, momentSansRecette, ABONNE, 'Intrus', null));
  refuse(await ecrit(ABONNE, momentSansRecette, AUTEUR, 'Au nom de l\'auteur', null));
});
await test('ni vide, ni trop longue', async () => {
  refuse(await ecrit(AUTEUR, momentSansRecette, AUTEUR, null, null), '23514');
  const r = await lu(
    AUTEUR,
    `insert into public.recettes (souvenir_id, auteur_id, texte) values ($1, $2, repeat('a', 4001))`,
    [momentSansRecette, AUTEUR],
  );
  refuse(r, '23514');
});
await test('son abonné lit la recette et voit sa photo', async () => {
  assert.equal(await texteVu(ABONNE, moment), 'Pâte, tomates, basilic.');
  assert.equal(await voit(ABONNE, photoRecette), true);
});
await test('un inconnu ni l\'une ni l\'autre (profil privé)', async () => {
  assert.equal(await texteVu(ETRANGER, moment), undefined);
  assert.equal(await voit(ETRANGER, photoRecette), false);
});
await test('la recette d\'un brouillon : l\'auteur seulement', async () => {
  const r = await lu(AUTEUR, `select id from public.recettes where souvenir_id = $1`, [brouillon]);
  reussit(r);
  assert.equal(r.rows.length, 1);
  assert.equal(await voit(ABONNE, photoBrouillon), false);
  const r2 = await lu(ABONNE, `select id from public.recettes where souvenir_id = $1`, [brouillon]);
  assert.equal(r2.rows.length, 0);
});
await test('un chemin hors du dossier de l\'auteur ne s\'ouvre pas par la recette', async () => {
  assert.equal(await voit(ABONNE, photoAutreDossier), false);
});
await test('l\'auteur change sa recette, personne d\'autre', async () => {
  const r = await lu(AUTEUR, `update public.recettes set texte = 'Autre' where souvenir_id = $1`, [moment]);
  reussit(r);
  assert.equal(r.nb, 1);
  const r2 = await lu(ABONNE, `update public.recettes set texte = 'Piratée' where souvenir_id = $1`, [moment]);
  assert.equal(r2.ok && r2.nb > 0, false);
  assert.equal(await texteVu(AUTEUR, moment), 'Autre');
});
await test('une recette ne change pas de moment', async () => {
  const r = await lu(AUTEUR, `update public.recettes set souvenir_id = $2 where souvenir_id = $1`, [moment, momentSansRecette]);
  refuse(r, '42501');
});
await test('personne d\'autre ne la supprime', async () => {
  const r = await lu(ABONNE, `delete from public.recettes where souvenir_id = $1`, [moment]);
  assert.equal(r.ok && r.nb > 0, false);
});
console.log('Plusieurs photos');
const ecritPhotos = (uid, souvenir, photos) =>
  lu(
    uid,
    `insert into public.recettes (souvenir_id, auteur_id, photo_url, photos) values ($1, $2, $3, $4)`,
    [souvenir, AUTEUR, photos[0] ?? null, photos],
  );
await test('une recette de photos seules, sans texte', async () => {
  reussit(await ecritPhotos(AUTEUR, momentPhotos, photosPlusieurs));
});
await test('son abonné voit chacune de ses photos, un inconnu aucune', async () => {
  for (const nom of photosPlusieurs) {
    assert.equal(await voit(ABONNE, nom), true, nom);
    assert.equal(await voit(ETRANGER, nom), false, nom);
  }
});
await test('l\'auteur en retire une : elle ne se voit plus', async () => {
  const r = await lu(
    AUTEUR,
    `update public.recettes set photos = $2, photo_url = $3 where souvenir_id = $1`,
    [momentPhotos, photosPlusieurs.slice(1), photosPlusieurs[1]],
  );
  reussit(r);
  assert.equal(r.nb, 1);
  assert.equal(await voit(ABONNE, photosPlusieurs[0]), false);
  assert.equal(await voit(ABONNE, photosPlusieurs[2]), true);
});
await test('une photo d\'un autre dossier dans `photos` ne s\'ouvre pas', async () => {
  reussit(
    await lu(AUTEUR, `update public.recettes set photos = $2 where souvenir_id = $1`, [
      momentPhotos,
      [...photosPlusieurs.slice(1), photoVoleePhotos],
    ]),
  );
  assert.equal(await voit(ABONNE, photoVoleePhotos), false);
});
await test('douze photos au plus, des chemins de taille raisonnable', async () => {
  const treize = Array.from({ length: 13 }, (_, n) => `${AUTEUR}/x-${n}.jpg`);
  refuse(
    await lu(AUTEUR, `update public.recettes set photos = $2 where souvenir_id = $1`, [momentPhotos, treize]),
    '23514',
  );
  refuse(
    await lu(AUTEUR, `update public.recettes set photos = $2 where souvenir_id = $1`, [
      momentPhotos,
      [`${AUTEUR}/${'a'.repeat(4100)}.jpg`],
    ]),
    '23514',
  );
});
await test('toujours ni vide : ni texte, ni photo_url, ni photos', async () => {
  refuse(
    await lu(AUTEUR, `update public.recettes set photos = '{}', photo_url = null, texte = null where souvenir_id = $1`, [
      momentPhotos,
    ]),
    '23514',
  );
});
await test('personne d\'autre ne change ses photos', async () => {
  const r = await lu(ABONNE, `update public.recettes set photos = '{}' where souvenir_id = $1`, [momentPhotos]);
  assert.equal(r.ok && r.nb > 0, false);
});

await test('elle part avec son moment', async () => {
  reussit(await lu(AUTEUR, `delete from public.souvenirs where id = $1`, [moment]));
  const r = await db.query(`select count(*)::int as n from public.recettes where souvenir_id = $1`, [moment]);
  assert.equal(r.rows[0].n, 0);
});

console.log(`\n${nbTests} tests réussis.`);
