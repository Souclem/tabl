// Test PGlite des tags (migration 20261125040000_tags.sql) : 30
// personnes au plus par moment, même en une seule requête ; la personne
// taguée peut se retirer, pas retirer les autres ; l'auteur garde la main.
// Puis l'onglet des tags d'un profil (maquette « G », 2026-12-03) :
// `moments_ou_tague` (migration 20261204000000) ne montre que les moments
// d'un profil public, visibles par « Tout le monde », jamais ce que
// `peut_voir_souvenir` cache (blocages), 50 au plus ; personne sans
// compte ne l'appelle.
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

console.log('\nL’onglet des tags d’un profil');
// Léa est taguée par d'autres ; VOIR regarde son profil sans suivre
// personne.
const [LEA, VOIR, PRIVE, BLOQUEUR] = [id(4), id(5), id(6), id(7)];
for (const [i, uid] of [LEA, VOIR, PRIVE, BLOQUEUR].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `t${i}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, `tag${i}`]);
}
// Les profils sont privés par défaut : seul PRIVE le reste.
await db.query(`update public.profils set est_prive = (id = $1)`, [PRIVE]);
await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [BLOQUEUR, VOIR]);
// Léa suit PRIVE : elle voit ses moments, VOIR non.
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [LEA, PRIVE]);

const momentDe = async (auteur, visibilite = 'tout_le_monde', statut = 'publie') =>
  (
    await un(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite) values ($1, $2, $3, $4) returning id`,
      [auteur, RESTO, statut, visibilite],
    )
  ).id;
const tague = (souvenir, profil) =>
  db.query(`insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`, [souvenir, profil]);

const ouvert = await momentDe(AUTEUR);
const prive = await momentDe(PRIVE);
const seulement = await momentDe(AUTEUR, 'seulement');
const sauf = await momentDe(AUTEUR, 'sauf');
await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [seulement, LEA]);
const bloque = await momentDe(BLOQUEUR);
const brouillon = await momentDe(AUTEUR, 'tout_le_monde', 'brouillon');
const sien = await momentDe(LEA);
for (const m of [ouvert, prive, seulement, sauf, bloque, brouillon]) await tague(m, LEA);
// Un moment de Léa où elle est elle-même taguée n'est pas un tag reçu.
await tague(sien, LEA);
const sansTag = await momentDe(AUTEUR);

/** L'onglet des tags de Léa, vu par [qui] : ce que l'app demande
 * (`moments_ou_tague`, migration 20261204000000_moments_ou_tague.sql). */
const ongletTags = async (qui, profil = LEA) => {
  const r = await lu(qui, `select id from public.moments_ou_tague($1)`, [profil]);
  reussit(r);
  return new Set(r.rows.map((l) => l.id));
};

await test('un inconnu : seulement le moment ouvert à tous', async () => {
  const vus = await ongletTags(VOIR);
  attendre(vus.size === 1 && vus.has(ouvert), `${vus.size} moments vus`);
});
await test('jamais celui d’un compte privé qu’il ne suit pas, ni un « Seulement… » qui ne lui est pas adressé', async () => {
  const vus = await ongletTags(VOIR);
  attendre(!vus.has(prive) && !vus.has(seulement), 'trop de moments');
});
await test('jamais celui de quelqu’un qui l’a bloqué', async () => {
  attendre(!(await ongletTags(VOIR)).has(bloque), 'le moment bloqué passe');
});
await test('ni « Tout le monde sauf… »', async () => {
  attendre(!(await ongletTags(VOIR)).has(sauf), 'le moment « sauf » passe');
});
await test('Léa, sur son propre profil : ce que tout le monde voit, pas plus', async () => {
  const vus = await ongletTags(LEA);
  attendre(vus.size === 2 && vus.has(ouvert) && vus.has(bloque), `${vus.size} moments vus`);
});
await test('jamais le moment d’un compte privé, même pour qui le suit', async () => {
  // Léa suit PRIVE et voit son moment ailleurs, pas dans ses tags.
  const r = await lu(LEA, `select public.peut_voir_souvenir($1) v`, [prive]);
  attendre(r.ok && r.rows[0].v === true, 'Léa devrait voir ce moment ailleurs');
  attendre(!(await ongletTags(LEA)).has(prive), 'le moment privé passe');
});
await test('ni un « Seulement… », même adressé à Léa, ni ses moments, ni les brouillons', async () => {
  const vus = await ongletTags(LEA);
  attendre(
    ![seulement, sien, brouillon, sansTag].some((m) => vus.has(m)),
    'un moment de trop',
  );
});
await test('un tag retiré n’y est plus', async () => {
  reussit(await lu(LEA, `delete from public.souvenirs_amis_tagues where souvenir_id = $1 and profil_id = $2`, [ouvert, LEA]));
  attendre(!(await ongletTags(VOIR)).has(ouvert), 'le tag retiré reste');
});

await test('personne sans compte ne l’appelle', async () => {
  refuse(await en('anon', null, `select * from public.moments_ou_tague($1)`, [LEA]), '42501');
});
await test('50 au plus, les plus récents', async () => {
  const HUGO = id(8);
  await db.query(`insert into auth.users (id, email) values ($1, 'hugo@test.fr')`, [HUGO]);
  await db.query(`insert into public.profils (id, pseudo, est_prive) values ($1, 'hugo', false) on conflict (id) do update set est_prive = false`, [HUGO]);
  const ids = [];
  for (let i = 0; i < 55; i++) {
    const m = await momentDe(AUTEUR);
    await db.query(`update public.souvenirs set cree_le = now() - make_interval(mins => $2) where id = $1`, [m, 55 - i]);
    await tague(m, HUGO);
    ids.push(m);
  }
  const r = await lu(VOIR, `select id from public.moments_ou_tague($1)`, [HUGO]);
  reussit(r);
  attendre(r.rows.length === 50, `${r.rows.length} moments`);
  // Les 50 derniers créés, du plus récent au plus ancien.
  attendre(
    JSON.stringify(r.rows.map((l) => l.id)) === JSON.stringify(ids.slice(5).reverse()),
    'pas les plus récents',
  );
});

bilan();
