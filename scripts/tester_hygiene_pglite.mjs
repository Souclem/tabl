// Test PGlite de l'hygiène des droits (migration
// 20261125030000_hygiene_droits.sql) : sondages de dates entre membres,
// fonctions security definer fermées sans compte, pas de droits
// d'administration des tables, l'heure de lecture des notifications
// rendue à soi seul. Et pour les migrations à venir : aucune fonction
// definer ouverte à anon, aucune nouvelle table tronquable.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_hygiene_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const [ALICE, BRUNO, CHLOE] = [id(1), id(2), id(3)];
for (const [uid, pseudo] of [
  [ALICE, 'alice'],
  [BRUNO, 'bruno'],
  [CHLOE, 'chloe'],
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}

// Une Table d'Alice et Bruno, un sondage : tous deux partants, Alice a
// répondu. Chloé n'en est pas.
const un = async (sql, params) => (await db.query(sql, params)).rows[0];
const { id: RESTO } = await un(`insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`, [ALICE]);
const { id: TABLE } = await un(`insert into public.tables (nom, cree_par) values ('Les gars', $1) returning id`, [ALICE]);
await db.query(`insert into public.membres_table (table_id, profil_id, statut) values ($1, $2, 'active'), ($1, $3, 'active')`, [TABLE, ALICE, BRUNO]);
const { id: PROPOSITION } = await un(
  `insert into public.table_propositions (table_id, restaurant_id, cree_par, etat) values ($1, $2, $3, 'polling') returning id`,
  [TABLE, RESTO, ALICE],
);
await db.query(`insert into public.interets_proposition (proposition_id, profil_id, interet) values ($1, $2, 'go'), ($1, $3, 'go')`, [PROPOSITION, ALICE, BRUNO]);
const { id: DATE } = await un(`insert into public.dates_candidates_proposition (proposition_id, date_locale) values ($1, '2026-12-05') returning id`, [PROPOSITION]);
await db.query(`insert into public.disponibilites_proposition (date_candidate_id, profil_id) values ($1, $2)`, [DATE, ALICE]);
await db.query(`insert into public.disponibilites_soumises (proposition_id, profil_id) values ($1, $2)`, [PROPOSITION, ALICE]);

/** [r], une fois vérifié qu'il a réussi. */
const ok = (r) => {
  reussit(r);
  return r;
};

const attendre = (condition, message) => {
  if (!condition) throw new Error(message);
};

console.log('\nUn sondage de dates');
await test('un membre voit où en est le sondage', async () => {
  const r = ok(await lu(BRUNO, `select * from public.progression_disponibilite($1)`, [PROPOSITION]));
  attendre(r.rows[0]?.soumis === 1 && r.rows[0]?.eligibles === 2, JSON.stringify(r.rows));
});
await test('un membre voit les résultats', async () => {
  const r = ok(await lu(BRUNO, `select * from public.resultats_disponibilite($1)`, [PROPOSITION]));
  attendre(r.rows.length === 1 && r.rows[0].disponibles === 1, JSON.stringify(r.rows));
});
await test('hors de la Table, rien', async () => {
  const p = ok(await lu(CHLOE, `select * from public.progression_disponibilite($1)`, [PROPOSITION]));
  const r = ok(await lu(CHLOE, `select * from public.resultats_disponibilite($1)`, [PROPOSITION]));
  attendre(p.rows.length === 0 && r.rows.length === 0, JSON.stringify([p.rows, r.rows]));
});

console.log('\nSans compte');
const fonctions = [
  `public.comptes_reseau_etendu(array[]::uuid[])`,
  `public.est_admin_actif_table('${TABLE}')`,
  `public.est_commentaire_racine('${id(9)}', '${id(9)}')`,
  `public.est_membre_table('${TABLE}')`,
  `public.lieu_personnel_visible('${RESTO}')`,
  `public.peut_gerer_proposition('${PROPOSITION}')`,
  `public.peut_voir_souvenir('${id(9)}')`,
  `public.progression_disponibilite('${PROPOSITION}')`,
  `public.resultats_disponibilite('${PROPOSITION}')`,
  `public.suggestions_amis()`,
  `public.mes_notifications_vues_le()`,
];
await test(`les ${fonctions.length} fonctions sont refusées`, async () => {
  for (const f of fonctions) refuse(await en('anon', null, `select * from ${f}`), '42501');
});
await test('connecté, elles répondent toujours', async () => {
  for (const f of fonctions) reussit(await lu(ALICE, `select * from ${f}`));
});

console.log('\nDroits d’administration des tables');
await test('ni anon ni un compte ne vident une table', async () => {
  refuse(await en('anon', null, 'truncate public.souvenirs'), '42501');
  refuse(await lu(ALICE, 'truncate public.souvenirs'), '42501');
});
await test('aucune table ne garde ces droits', async () => {
  const { rows } = await db.query(`
    select table_name, grantee, privilege_type from information_schema.role_table_grants
    where table_schema = 'public' and grantee in ('anon', 'authenticated')
      and privilege_type in ('TRUNCATE', 'REFERENCES', 'TRIGGER', 'MAINTAIN')`);
  attendre(rows.length === 0, rows.map((r) => `${r.table_name}:${r.grantee}:${r.privilege_type}`).join(', '));
});

console.log('\nMes notifications vues le…');
await test('chacun lit la sienne, et seulement la sienne', async () => {
  reussit(await lu(ALICE, `update public.profils set notifications_vues_le = '2026-11-25 10:00+00' where id = $1`, [ALICE]));
  const a = ok(await lu(ALICE, `select public.mes_notifications_vues_le() as vue`));
  const b = ok(await lu(BRUNO, `select public.mes_notifications_vues_le() as vue`));
  attendre(a.rows[0].vue !== null && b.rows[0].vue === null, JSON.stringify([a.rows, b.rows]));
});

console.log('\nPour les migrations à venir');
await test('aucune fonction security definer ne s’exécute sans compte', async () => {
  const { rows } = await db.query(`
    select p.proname from pg_proc p
    where p.pronamespace = 'public'::regnamespace and p.prosecdef
      and p.prorettype <> 'trigger'::regtype
      and has_function_privilege('anon', p.oid, 'execute')
    order by 1`);
  attendre(rows.length === 0, `ouvertes à anon : ${rows.map((r) => r.proname).join(', ')}`);
});
await test('une nouvelle table ne donne pas ces droits', async () => {
  await db.exec('create table public.essai_defaut (id int)');
  const { rows } = await db.query(`
    select has_table_privilege('authenticated', 'public.essai_defaut', 'TRUNCATE') as compte,
           has_table_privilege('anon', 'public.essai_defaut', 'TRIGGER') as anon`);
  await db.exec('drop table public.essai_defaut');
  attendre(!rows[0].compte && !rows[0].anon, JSON.stringify(rows));
});
await test('ces vérifications voient un oubli', async () => {
  await db.exec(`
    create function public.essai_ouverte() returns int language sql security definer as $$ select 1 $$;
    grant truncate on public.souvenirs to authenticated;`);
  const f = await db.query(`select 1 from pg_proc where proname = 'essai_ouverte' and has_function_privilege('anon', oid, 'execute')`);
  const t = await db.query(`select has_table_privilege('authenticated', 'public.souvenirs', 'TRUNCATE') as t`);
  await db.exec(`drop function public.essai_ouverte(); revoke truncate on public.souvenirs from authenticated;`);
  attendre(f.rows.length === 1 && t.rows[0].t, 'un oubli est passé inaperçu');
});

bilan();
