// Test PGlite des longueurs maximales (migration
// 20261125020000_longueurs_max.sql) : à la limite, ça passe ; un
// caractère de plus, c'est refusé (23514), à l'insertion comme à la
// modification. Les textes déjà plafonnés ne changent pas. Et pour les
// migrations à venir : toute colonne de texte, de liste ou de JSON que
// l'app peut écrire a sa limite (ou une liste fermée de valeurs).
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_longueurs_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const MOI = id(1);
await db.query(`insert into auth.users (id, email) values ($1, 'moi@test.fr')`, [MOI]);
await db.query(`insert into public.profils (id, pseudo) values ($1, 'moi') on conflict do nothing`, [MOI]);

const x = (n) => 'x'.repeat(n);
const RESTO = (
  await lu(MOI, `insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`, [
    MOI,
  ])
).rows[0].id;

/** Un moment à moi, avec [colonnes] en plus. */
const publier = (colonnes = {}) => {
  const noms = Object.keys(colonnes);
  const valeurs = Object.values(colonnes);
  return lu(
    MOI,
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite${noms.map((n) => `, ${n}`).join('')})
     values ($1, $2, 'publie', 'tout_le_monde'${noms.map((_, i) => `, $${i + 3}`).join('')})`,
    [MOI, RESTO, ...valeurs],
  );
};

/** À [limite], ça passe ; à [limite] + 1, c'est refusé. */
async function bornee(nom, essai, limite) {
  await test(`${nom} : ${limite} passent, ${limite + 1} non`, async () => {
    reussit(await essai(limite));
    refuse(await essai(limite + 1), '23514');
  });
}

console.log('\nUn moment');
await bornee('la légende', (n) => publier({ legende: x(n) }), 1000);
await bornee('la boisson', (n) => publier({ boisson_texte: x(n) }), 300);
await bornee('l’émotion', (n) => publier({ emotion: x(n) }), 16);
await bornee('le chemin de la photo', (n) => publier({ photo_url: x(n) }), 300);

await test('une légende trop longue ne passe pas non plus par une modification', async () => {
  const [{ id: souvenir }] = (
    await lu(
      MOI,
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite) values ($1, $2, 'publie', 'tout_le_monde') returning id`,
      [MOI, RESTO],
    )
  ).rows;
  refuse(await lu(MOI, `update public.souvenirs set legende = $1 where id = $2`, [x(1001), souvenir]), '23514');
});

await test('« ce qui ressort » : 20 au plus', async () => {
  reussit(await publier({ impressions: Array(20).fill('Le service') }));
  refuse(await publier({ impressions: Array(21).fill('Le service') }), '23514');
  refuse(await publier({ impressions: [x(1000)] }), '23514');
});

await test('les étoiles : cinq plats de 40 caractères passent, un roman non', async () => {
  const plats = Array.from({ length: 5 }, (_, i) => ({ nom: `${i}${x(39)}`, note: 5 }));
  reussit(await publier({ notes: JSON.stringify({ cuisine: 4, service: 5, cadre: 3, plats }) }));
  refuse(await publier({ notes: JSON.stringify({ roman: x(4000) }) }), '23514');
});

console.log('\nUn lieu');
const creerLieu = (colonnes) => {
  const noms = Object.keys(colonnes);
  return lu(
    MOI,
    `insert into public.restaurants (cree_par, ${noms.join(', ')}) values ($1, ${noms.map((_, i) => `$${i + 2}`).join(', ')})`,
    [MOI, ...Object.values(colonnes)],
  );
};
await bornee('le nom', (n) => creerLieu({ nom: x(n), ville: 'Liège' }), 200);
await bornee('la ville', (n) => creerLieu({ nom: 'Bibo', ville: x(n) }), 120);
await bornee('l’adresse', (n) => creerLieu({ nom: 'Bibo', ville: 'Liège', adresse: x(n) }), 300);

console.log('\nUn profil, une Table, un message à l’équipe');
await bornee(
  'le chemin de la photo de profil',
  (n) => lu(MOI, `update public.profils set photo_url = $1 where id = $2`, [x(n), MOI]),
  300,
);
await bornee('le nom d’une Table', (n) => lu(MOI, `insert into public.tables (nom, cree_par) values ($1, $2)`, [x(n), MOI]), 120);
await bornee(
  'le système joint à un message',
  (n) =>
    lu(MOI, `insert into public.retours (auteur_id, type, texte, systeme) values ($1, 'bug', 'Ça plante', $2)`, [
      MOI,
      x(n),
    ]),
  200,
);

console.log('\nCe qui était déjà plafonné');
await test('un commentaire : toujours 500', async () => {
  const [{ id: souvenir }] = (
    await lu(
      MOI,
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite) values ($1, $2, 'publie', 'tout_le_monde') returning id`,
      [MOI, RESTO],
    )
  ).rows;
  refuse(
    await lu(MOI, `insert into public.commentaires (souvenir_id, auteur_id, texte) values ($1, $2, $3)`, [
      souvenir,
      MOI,
      x(501),
    ]),
    '23514',
  );
});

console.log('\nPour les migrations à venir');
// Les colonnes de texte que `authenticated` peut écrire, sans check qui
// borne leur longueur (ou qui les ferme sur quelques valeurs).
const SANS_LIMITE = `
select c.table_name || '.' || c.column_name as colonne
from information_schema.columns c
where c.table_schema = 'public'
  and c.udt_name in ('text', 'varchar', 'json', 'jsonb', '_text', '_varchar')
  and exists (
    select 1 from information_schema.column_privileges p
    where p.table_schema = 'public' and p.table_name = c.table_name
      and p.column_name = c.column_name and p.grantee = 'authenticated'
      and p.privilege_type in ('INSERT', 'UPDATE'))
  and not exists (
    select 1 from pg_constraint k
    join pg_attribute a on a.attrelid = k.conrelid and a.attnum = any (k.conkey)
    where k.contype = 'c'
      and k.conrelid = format('public.%I', c.table_name)::regclass
      and a.attname = c.column_name
      and pg_get_constraintdef(k.oid) ~ '(char_length|length|cardinality|= ANY|IN [(])')
order by 1
`;

await test('toute colonne de texte que l’app peut écrire a sa limite', async () => {
  const { rows } = await db.query(SANS_LIMITE);
  if (rows.length) {
    throw new Error(`sans longueur maximale : ${rows.map((r) => r.colonne).join(', ')}`);
  }
});

await test('cette vérification voit une colonne oubliée', async () => {
  await db.exec(`
    create table public.essai_oubli (id uuid primary key, texte text);
    grant insert on public.essai_oubli to authenticated;
  `);
  const { rows } = await db.query(SANS_LIMITE);
  await db.exec('drop table public.essai_oubli');
  if (!rows.some((r) => r.colonne === 'essai_oubli.texte')) {
    throw new Error('la colonne sans limite est passée inaperçue');
  }
});

bilan();
