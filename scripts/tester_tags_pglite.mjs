// Test PGlite des tags (migration 20261125040000_tags.sql) : 30
// personnes au plus par moment, même en une seule requête ; la personne
// taguée peut se retirer, pas retirer les autres ; l'auteur garde la main.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_tags_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

const AUTEUR = id(1);
const [TAGUE, AUTRE] = [id(2), id(3)];
// 40 comptes à taguer.
const comptes = Array.from({ length: 40 }, (_, i) => id(100 + i));
for (const [i, uid] of [AUTEUR, TAGUE, AUTRE, ...comptes].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `c${i}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, `compte${i}`]);
}

const un = async (sql, params) => (await db.query(sql, params)).rows[0];
const { id: RESTO } = await un(
  `insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`,
  [AUTEUR],
);
const moment = async () =>
  (
    await un(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite) values ($1, $2, 'publie', 'tout_le_monde') returning id`,
      [AUTEUR, RESTO],
    )
  ).id;

/** L'auteur tague [ids] sur [souvenir], en une seule requête. */
const taguer = (souvenir, ids) =>
  lu(
    AUTEUR,
    `insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) select $1, unnest($2::uuid[])`,
    [souvenir, ids],
  );
const nbTags = async (souvenir) =>
  Number((await un(`select count(*) n from public.souvenirs_amis_tagues where souvenir_id = $1`, [souvenir])).n);
const attendre = (condition, message) => {
  if (!condition) throw new Error(message);
};

console.log('\nUne limite par moment');
await test('30 personnes passent', async () => {
  const s = await moment();
  reussit(await taguer(s, comptes.slice(0, 30)));
  attendre((await nbTags(s)) === 30, `${await nbTags(s)} tags`);
});
await test('la 31ᵉ est refusée', async () => {
  const s = await moment();
  reussit(await taguer(s, comptes.slice(0, 30)));
  refuse(await taguer(s, [comptes[30]]), '42501');
});
await test('31 d’un coup aussi, et rien n’est écrit', async () => {
  const s = await moment();
  refuse(await taguer(s, comptes.slice(0, 31)), '42501');
  attendre((await nbTags(s)) === 0, `${await nbTags(s)} tags`);
});
await test('après un retrait, il y a de nouveau de la place', async () => {
  const s = await moment();
  reussit(await taguer(s, comptes.slice(0, 30)));
  reussit(await lu(AUTEUR, `delete from public.souvenirs_amis_tagues where souvenir_id = $1 and profil_id = $2`, [s, comptes[0]]));
  reussit(await taguer(s, [comptes[30]]));
});

console.log('\nSe retirer');
// On se retire d'un moment qu'on voit : la personne taguée suit l'auteur.
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [TAGUE, AUTEUR]);
const S = await moment();
reussit(await taguer(S, [TAGUE, AUTRE]));
await test('la personne taguée se retire', async () => {
  const r = await lu(TAGUE, `delete from public.souvenirs_amis_tagues where souvenir_id = $1 and profil_id = $2`, [S, TAGUE]);
  reussit(r);
  attendre(r.nb === 1, `${r.nb} ligne retirée`);
});
await test('elle ne retire personne d’autre', async () => {
  const r = await lu(TAGUE, `delete from public.souvenirs_amis_tagues where souvenir_id = $1`, [S]);
  reussit(r);
  attendre(r.nb === 0 && (await nbTags(S)) === 1, `${r.nb} retirées, ${await nbTags(S)} restent`);
});
await test('elle ne se retague pas', async () => {
  refuse(await lu(TAGUE, `insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`, [S, TAGUE]), '42501');
});
await test('l’auteur retire toujours qui il veut', async () => {
  const r = await lu(AUTEUR, `delete from public.souvenirs_amis_tagues where souvenir_id = $1 and profil_id = $2`, [S, AUTRE]);
  attendre(r.ok && r.nb === 1, JSON.stringify(r));
});
await test('sans compte, rien', async () => {
  refuse(await en('anon', null, `select public.place_pour_un_tag($1)`, [S]), '42501');
  refuse(await en('anon', null, `delete from public.souvenirs_amis_tagues`), '42501');
});

bilan();
