// Test PGlite de la migration 20261125090000_base_optimisee.sql : la carte
// rend exactement les mêmes lieux qu'avant (seul le temps change), un
// moment ne se pose jamais sur le lieu personnel d'un autre, les bornes,
// les index et le search_path.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_base_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, lu, test, refuse, reussit, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

// L'ancienne carte, telle qu'elle était avant cette migration, sous un
// autre nom : pour comparer les deux sur les mêmes données.
const racine = join(dirname(fileURLToPath(import.meta.url)), '..');
const ancienne = readFileSync(join(racine, 'supabase/migrations/20261117020000_carte_d_une_personne.sql'), 'utf8');
const debut = ancienne.indexOf('create or replace function public.lieux_carte(');
const fin = ancienne.indexOf('$$;', debut) + 3;
await db.exec(ancienne.slice(debut, fin).replace('public.lieux_carte(', 'public.lieux_carte_avant('));
await db.exec(`grant execute on function public.lieux_carte_avant to authenticated`);

// ------------------------------------------------------------
//  Données (créées en superutilisateur, donc hors policies)
// ------------------------------------------------------------
const [MOI, SUIVI, INCONNU, AUTRE] = [id(1), id(2), id(3), id(4)];
for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [SUIVI, 'suivi'],
  [INCONNU, 'inconnu'],
  [AUTRE, 'autre'],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}
await db.query(`update public.profils set est_prive = false`);
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, SUIVI]);

// Six restaurants à Liège, un par cas.
const resto = async (nom, i) =>
  (
    await un(
      `insert into public.restaurants (nom, ville, cree_par, latitude, longitude) values ($1, 'Liège', $2, $3, 5.57) returning id`,
      [nom, AUTRE, 50.6 + i / 100],
    )
  ).id;
const [R_MOI, R_SUIVI, R_ADRESSE, R_PAS_ADRESSE, R_TABLE, R_TABLE_QUITTEE] = [
  await resto('Le mien', 1),
  await resto('Celui du suivi', 2),
  await resto('Adressé', 3),
  await resto('Pas adressé', 4),
  await resto('Par ma Table', 5),
  await resto('Par une Table quittée', 6),
];
const moment = async (auteur, restaurant, visibilite = 'tout_le_monde') =>
  (
    await un(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite) values ($1, $2, 'publie', $3) returning id`,
      [auteur, restaurant, visibilite],
    )
  ).id;
await moment(MOI, R_MOI);
await moment(SUIVI, R_SUIVI);
const adresse = await moment(INCONNU, R_ADRESSE, 'seulement');
await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [adresse, MOI]);
const pasAdresse = await moment(INCONNU, R_PAS_ADRESSE, 'seulement');
await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [pasAdresse, AUTRE]);
// Une Table où je suis, une que j'ai quittée.
const table = async (statut) => {
  const t = (await un(`insert into public.tables (nom, cree_par) values ('Les copains', $1) returning id`, [INCONNU])).id;
  await db.query(`insert into public.membres_table (table_id, profil_id, statut) values ($1, $2, $3)`, [t, MOI, statut]);
  return t;
};
const [MA_TABLE, TABLE_QUITTEE] = [await table('active'), await table('parti')];
for (const [restaurant, t] of [
  [R_TABLE, MA_TABLE],
  [R_TABLE_QUITTEE, TABLE_QUITTEE],
]) {
  const m = await moment(INCONNU, restaurant, 'seulement');
  await db.query(`insert into public.associations_experience_table (souvenir_id, table_id, ajoute_par) values ($1, $2, $3)`, [
    m,
    t,
    INCONNU,
  ]);
}

const carte = async (uid, fonction, mode = 'cercle', personne = null) =>
  (
    await lu(
      uid,
      `select restaurant_id, amis, visites, visite_par_moi, est_envie, ressentis, visages_pseudos, mes_visites
       from public.${fonction}(50, 5, 51, 6, $1::uuid, null, null, false, false, false, false, null, 300, null, $2)
       order by restaurant_id`,
      [personne, mode],
    )
  ).rows;
const lieux = async (uid, mode = 'cercle') => (await carte(uid, 'lieux_carte', mode)).map((l) => l.restaurant_id);

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
console.log('\nLa carte');

await test('mes suivis, ce qui m’est adressé, ce qui passe par ma Table', async () => {
  const vus = await lieux(MOI);
  assert.deepEqual(vus, [R_SUIVI, R_ADRESSE, R_TABLE].sort());
  assert.ok(!vus.includes(R_PAS_ADRESSE), 'un « Seulement… » adressé à un autre');
  assert.ok(!vus.includes(R_TABLE_QUITTEE), 'une Table que j’ai quittée');
});

await test('la même carte qu’avant, pour chacun et dans chaque mode', async () => {
  for (const uid of [MOI, SUIVI, INCONNU, AUTRE]) {
    for (const mode of ['cercle', 'moi', 'envies']) {
      assert.deepEqual(await carte(uid, 'lieux_carte', mode), await carte(uid, 'lieux_carte_avant', mode), `${uid} ${mode}`);
    }
    for (const personne of [INCONNU, SUIVI]) {
      assert.deepEqual(
        await carte(uid, 'lieux_carte', 'cercle', personne),
        await carte(uid, 'lieux_carte_avant', 'cercle', personne),
        `${uid} carte de ${personne}`,
      );
    }
  }
});

await test('toujours security definer, et fermée sans compte', async () => {
  const f = await un(
    `select prosecdef, has_function_privilege('anon', oid, 'execute') anon from pg_proc where proname = 'lieux_carte'`,
  );
  assert.equal(f.prosecdef, true);
  assert.equal(f.anon, false);
});

console.log('\nUn lieu personnel est à son auteur');
const perso = async (auteur) =>
  (
    await un(
      `insert into public.restaurants (nom, ville, cree_par, prive, genre) values ('Chez moi', '', $1, true, 'domicile') returning id`,
      [auteur],
    )
  ).id;
const [MON_CHEZ_MOI, SON_CHEZ_LUI] = [await perso(MOI), await perso(INCONNU)];
const publier = (restaurant) =>
  lu(
    MOI,
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite) values ($1, $2, 'publie', 'tout_le_monde') returning id`,
    [MOI, restaurant],
  );

await test('sur un restaurant, ou chez moi : oui', async () => {
  reussit(await publier(R_MOI));
  reussit(await publier(MON_CHEZ_MOI));
});
await test('sur le « chez moi » de quelqu’un d’autre : non', async () => {
  refuse(await publier(SON_CHEZ_LUI), '42501');
});
await test('ni en modifiant le moment après coup', async () => {
  const r = await publier(R_MOI);
  const m = r.rows[0].id;
  refuse(await lu(MOI, `update public.souvenirs set restaurant_id = $1 where id = $2`, [SON_CHEZ_LUI, m]), '42501');
  reussit(await lu(MOI, `update public.souvenirs set restaurant_id = $1 where id = $2`, [MON_CHEZ_MOI, m]));
});

console.log('\nBornes');
await test('des coordonnées sur la Terre', async () => {
  refuse(
    await lu(MOI, `insert into public.restaurants (nom, ville, cree_par, latitude, longitude) values ('Nulle part', 'X', $1, 95, 5)`, [
      MOI,
    ]),
    '23514',
  );
  refuse(
    await lu(MOI, `insert into public.restaurants (nom, ville, cree_par, latitude, longitude) values ('Nulle part', 'X', $1, 50, 190)`, [
      MOI,
    ]),
    '23514',
  );
});
await test('un repas après 1900', async () => {
  refuse(
    await lu(
      MOI,
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite) values ($1, $2, 'publie', 'tout_le_monde', '1850-01-01')`,
      [MOI, R_MOI],
    ),
    '23514',
  );
});
await test('un rang de liste positif', async () => {
  const liste = (await un(`insert into public.listes (auteur_id, nom) values ($1, 'Mes adresses') returning id`, [MOI])).id;
  refuse(
    await lu(MOI, `insert into public.listes_restaurants (liste_id, restaurant_id, rang) values ($1, $2, -1)`, [liste, R_MOI]),
    '23514',
  );
  reussit(await lu(MOI, `insert into public.listes_restaurants (liste_id, restaurant_id, rang) values ($1, $2, 0)`, [liste, R_MOI]));
});

console.log('\nIndex et search_path');
await test('les clés étrangères vers les profils et les restaurants ont leur index', async () => {
  const { rows } = await db.query(`
    select c.conrelid::regclass::text as t, a.attname as col
    from pg_constraint c
    join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
    where c.contype = 'f' and c.connamespace = 'public'::regnamespace
      and c.confrelid in ('public.profils'::regclass, 'public.restaurants'::regclass)
      and not exists (select 1 from pg_index i where i.indrelid = c.conrelid and i.indkey[0] = c.conkey[1])
    order by 1, 2`);
  // Celles du système de Tables attendent ce chantier.
  const tables = ['associations_experience_table', 'confirmations_proposition', 'disponibilites_proposition',
    'disponibilites_soumises', 'interets_proposition', 'messages_organisation', 'table_propositions', 'tables'];
  const sansIndex = rows.filter((r) => !tables.includes(r.t)).map((r) => `${r.t}.${r.col}`);
  assert.deepEqual(sansIndex, []);
});
await test('plus d’index en double', async () => {
  const { rows } = await db.query(`
    select indrelid::regclass::text as t from pg_index
    where indrelid in (select oid from pg_class where relnamespace = 'public'::regnamespace)
    group by indrelid, indkey::text, coalesce(indexprs::text, ''), coalesce(indpred::text, '')
    having count(*) > 1`);
  assert.deepEqual(rows, []);
});
// Sauf `souvenirs_visibles` (20261217000000_carte_rapide) : sans lui,
// Postgres fond la règle de visibilité dans la requête qui l'appelle
// (avec lui, le Fil et les photos étaient trois fois plus lents). Tous ses
// noms disent leur schéma, et l'app ne peut pas l'appeler.
await test('toute fonction de public a son search_path', async () => {
  const { rows } = await db.query(`
    select proname from pg_proc p
    where pronamespace = 'public'::regnamespace and prokind = 'f'
      and not exists (select 1 from unnest(coalesce(proconfig, '{}')) c where c like 'search_path=%')
      and proname <> 'lieux_carte_avant'
      and not (
        proname = 'souvenirs_visibles'
        and not has_function_privilege('anon', p.oid, 'execute')
        and not has_function_privilege('authenticated', p.oid, 'execute')
      )`);
  assert.deepEqual(rows.map((r) => r.proname), []);
});

bilan();
