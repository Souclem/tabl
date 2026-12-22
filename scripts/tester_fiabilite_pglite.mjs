// Test PGlite de la fiabilité de chacun (migration
// 20261203010000_fiabilite.sql) : « Pas d'accord », l'historique des avis,
// le verdict des autres à la même époque, le score de chacun et le poids
// de ses réponses dans les comptes d'une fiche. Règles dans
// docs/decisions.md (« La fiabilité de chacun ») ; chaque faille trouvée
// le 2026-12-03 a son test (A à H).
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_fiabilite_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const P = Array.from({ length: 130 }, (_, i) => id(i + 1));
for (const [i, uid] of P.entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, `personne${i}`],
  );
}
const [MOI, SOUVENIR_SEUL] = P;
let n = 0;
const resto = async () =>
  (
    await un(
      `insert into public.restaurants (nom, ville, latitude, longitude, cree_par) values ($1, 'Liège', 50.64, 5.57, $2) returning id`,
      [`Resto ${++n}`, MOI],
    )
  ).id;

// Des gens différents à chaque test : personne n'est jugé par erreur d'un
// test à l'autre.
let suivant = 2;
const gens = (combien) => {
  const g = P.slice(suivant, suivant + combien);
  suivant += combien;
  assert.equal(g.length, combien, 'plus assez de personnes');
  return g;
};

// Un avis franc donné il y a `jours` jours (sans RLS, pour bâtir un
// passé), et la réponse courante qui va avec.
const dire = async (qui, r, info, oui, jours = 0) => {
  await db.query(
    `insert into public.avis_infos (restaurant_id, auteur_id, info, oui, cree_le)
     values ($1, $2, $3, $4, now() - make_interval(days => $5)) on conflict do nothing`,
    [r, qui, info, oui, jours],
  );
  await db.query(
    `insert into public.infos_restaurants (restaurant_id, auteur_id, montrees, vues, contre, repondu_le)
     values ($1, $2, array[$3], $4, $5, current_date - $6::int)
     on conflict (restaurant_id, auteur_id) do update
       set montrees = excluded.montrees, vues = excluded.vues, contre = excluded.contre,
           repondu_le = excluded.repondu_le`,
    [r, qui, info, oui ? [info] : [], oui ? [] : [info], jours],
  );
};
const oui = (qui, r, info, jours = 0) => dire(qui, r, info, true, jours);
const non = (qui, r, info, jours = 0) => dire(qui, r, info, false, jours);

const fiabilite = async (qui) =>
  un(`select justes, jugees, round(poids, 3)::float as poids from public.fiabilite_des($1)`, [[qui]]);
const infos = async (r, qui = MOI) =>
  Object.fromEntries(
    (await lu(qui, `select * from public.infos_du_restaurant($1)`, [r])).rows.map((l) => [
      l.info,
      {
        oui: l.oui,
        sur: l.sur,
        contre: l.contre,
        fiables: l.oui_fiables,
        ouiPoids: Number(l.oui_poids),
        surPoids: Number(l.sur_poids),
        contrePoids: Number(l.contre_poids),
      },
    ]),
  );

console.log('\nDonner son avis');
const BIBO = await resto();
await db.query(
  `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite)
   values ($1, $2, 'publie', 'tout_le_monde', '2026-10-01')`,
  [MOI, BIBO],
);
const garder = (info, sens) =>
  en('authenticated', MOI, `insert into public.avis_infos (restaurant_id, info, oui) values ($1, $2, $3)`, [
    BIBO,
    info,
    sens,
  ]);
const repondre = (montrees, vues, contre) =>
  en(
    'authenticated',
    MOI,
    `insert into public.infos_restaurants (restaurant_id, auteur_id, montrees, vues, contre)
     values ($1, $2, $3, $4, $5)
     on conflict (restaurant_id, auteur_id) do update
       set restaurant_id = excluded.restaurant_id, auteur_id = excluded.auteur_id,
           montrees = excluded.montrees, vues = excluded.vues, contre = excluded.contre,
           repondu_le = excluded.repondu_le`,
    [BIBO, MOI, montrees, vues, contre],
  );
await test('une réponse ne dit oui ou non que si l’avis est gardé d’abord', async () => {
  refuse(await repondre(['terrasse'], ['terrasse'], []), '42501');
  reussit(await garder('terrasse', true));
  reussit(await repondre(['terrasse', 'parking'], ['terrasse'], []));
  refuse(await repondre(['terrasse', 'parking'], ['terrasse'], ['parking']), '42501');
  reussit(await garder('parking', false));
  reussit(await repondre(['terrasse', 'parking'], ['terrasse'], ['parking']));
});
await test('jamais à la fois vue et contestée, ni hors de ce qui est montré', async () => {
  reussit(await garder('parking', true));
  refuse(await repondre(['parking'], ['parking'], ['parking']), '23514');
  refuse(await repondre(['terrasse'], ['terrasse'], ['parking']), '23514');
});
await test('B. un avis gardé ne se change ni ne se retire', async () => {
  refuse(await en('authenticated', MOI, `update public.avis_infos set oui = false`), '42501');
  refuse(await en('authenticated', MOI, `update public.avis_infos set cree_le = now() + interval '1 year'`), '42501');
  refuse(await en('authenticated', MOI, `delete from public.avis_infos`), '42501');
});
await test('une fois par info, par sens et par année', async () => {
  refuse(await garder('terrasse', true), '23505');
  refuse(await garder('x'.repeat(41), true), '23514');
});
await test('chacun ne lit que ses avis, et rien sans compte', async () => {
  assert.equal((await lu(MOI, `select * from public.avis_infos`)).rows.length, 3);
  assert.equal((await lu(P[5], `select * from public.avis_infos`)).rows.length, 0);
  refuse(await en('anon', null, `select * from public.avis_infos`), '42501');
});
await test('G. un souvenir (ajouté après coup) n’ouvre pas les réponses', async () => {
  await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite, est_souvenir, photo_url)
     values ($1, $2, 'publie', 'tout_le_monde', '2025-10-01', true, 'x/photo.jpg')`,
    [SOUVENIR_SEUL, BIBO],
  );
  refuse(
    await en(
      'authenticated',
      SOUVENIR_SEUL,
      `insert into public.avis_infos (restaurant_id, info, oui) values ($1, 'terrasse', true)`,
      [BIBO],
    ),
    '42501',
  );
});

console.log('\nLe verdict des autres');
await test('H. personne n’est jugé au départ : un nouveau venu pèse 0,75', async () => {
  assert.deepEqual(await fiabilite(gens(1)[0]), { justes: 0, jugees: 0, poids: 0.75 });
});
await test('un « oui » que trois autres corrigent : faux', async () => {
  const r = await resto();
  const [menteur, ...autres] = gens(4);
  await oui(menteur, r, 'parking', 10);
  for (const p of autres) await non(p, r, 'parking', 5);
  assert.deepEqual(await fiabilite(menteur), { justes: 0, jugees: 1, poids: 0.75 });
});
await test('B. retourner sa veste n’efface pas le premier avis', async () => {
  const r = await resto();
  const [menteur, ...autres] = gens(4);
  await oui(menteur, r, 'parking', 10);
  for (const p of autres) await non(p, r, 'parking', 5);
  await non(menteur, r, 'parking', 0);
  assert.deepEqual(await fiabilite(menteur), { justes: 0, jugees: 1, poids: 0.75 });
});
await test('A. le restaurant a changé : ceux qui le disent ne sont pas punis', async () => {
  const r = await resto();
  const anciens = gens(30);
  for (const p of anciens) await oui(p, r, 'terrasse', 300);
  const recents = gens(3);
  for (const p of recents) await non(p, r, 'terrasse', 0);
  // Jugés par ce qui se disait dans les six mois autour : pas assez pour
  // un verdict, donc rien contre eux.
  assert.equal((await fiabilite(recents[0])).jugees, 0);
  // Les premiers anciens avaient raison à leur époque.
  assert.equal((await fiabilite(anciens[0])).justes, 1);
  // Et la fiche fait peser les réponses récentes : 30 × 0,75 × 0,32 ≈ 7,2
  // contre 3 × 0,75 = 2,3.
  const t = (await infos(r)).terrasse;
  assert.ok(t.ouiPoids < 8 && t.contrePoids > 2, JSON.stringify(t));
});
await test('C. dire ce que trois autres ont déjà dit ne rapporte rien', async () => {
  const premiers = gens(3);
  const [suiveur] = gens(1);
  for (let i = 0; i < 8; i++) {
    const r = await resto();
    for (const p of premiers) await oui(p, r, 'cocktails', 2);
    await oui(suiveur, r, 'cocktails', 1);
  }
  assert.deepEqual(await fiabilite(suiveur), { justes: 0, jugees: 0, poids: 0.75 });
  // Les premiers à l'avoir dit, si.
  assert.equal((await fiabilite(premiers[0])).justes, 8);
});
await test('C. … mais suivre une erreur coûte', async () => {
  const r = await resto();
  const [a, b, c, suiveur, x, y, z] = gens(7);
  for (const p of [a, b, c]) await oui(p, r, 'chiensAcceptes', 20);
  await oui(suiveur, r, 'chiensAcceptes', 19);
  for (const p of [x, y, z]) await non(p, r, 'chiensAcceptes', 18);
  assert.deepEqual(await fiabilite(suiveur), { justes: 0, jugees: 1, poids: 0.75 });
});
await test('D. trois complices ne se jugent pas entre eux (sans soi, deux autres)', async () => {
  const complices = gens(3);
  for (let i = 0; i < 6; i++) {
    const r = await resto();
    for (const p of complices) await oui(p, r, 'vegan', 3);
  }
  assert.deepEqual(await fiabilite(complices[0]), { justes: 0, jugees: 0, poids: 0.75 });
});
await test('F. une info subjective (calme, animé…) n’est jamais jugée', async () => {
  const r = await resto();
  const [seul, ...autres] = gens(4);
  await oui(seul, r, 'calme', 10);
  for (const p of autres) await non(p, r, 'calme', 5);
  assert.deepEqual(await fiabilite(seul), { justes: 0, jugees: 0, poids: 0.75 });
});
await test('« Pas d’accord » sur une info vraie : faux seulement presque seul', async () => {
  const r1 = await resto();
  const [seul] = gens(1);
  for (const p of gens(9)) await oui(p, r1, 'groupes', 5);
  await non(seul, r1, 'groupes', 0);
  assert.deepEqual(await fiabilite(seul), { justes: 0, jugees: 1, poids: 0.75 });
  // Quatre oui, deux contre : pas seul, pas jugé.
  const r2 = await resto();
  for (const p of gens(4)) await oui(p, r2, 'groupes', 5);
  await non(seul, r2, 'groupes', 0);
  await non(gens(1)[0], r2, 'groupes', 0);
  assert.equal((await fiabilite(seul)).jugees, 1);
});

console.log('\nLe score et le poids');
// Des menteurs : cinq « oui » faux chacun, avant que trois autres corrigent.
const menteurs = gens(3);
const correcteurs = gens(3);
for (const m of menteurs) {
  for (let i = 0; i < 5; i++) {
    const r = await resto();
    await oui(m, r, 'halal', 30);
    for (const c of correcteurs) await non(c, r, 'halal', 20);
  }
}
await test('cinq « oui » faux : 33 %, la réponse pèse 0,44', async () => {
  assert.deepEqual(await fiabilite(menteurs[0]), { justes: 0, jugees: 5, poids: 0.444 });
});
await test('E. trois menteurs seuls ne font plus apparaître une info', async () => {
  const r = await resto();
  for (const m of menteurs) await oui(m, r, 'casher', 0);
  const c = (await infos(r)).casher;
  assert.equal(c.oui, 3);
  assert.equal(c.fiables, 0); // personne de fiable : l'app ne l'affiche pas
});
await test('trois nouveaux venus, si : fiables, pesés 0,75 chacun', async () => {
  const r = await resto();
  for (const p of gens(3)) await oui(p, r, 'casher', 0);
  const c = (await infos(r)).casher;
  assert.deepEqual([c.oui, c.fiables, c.ouiPoids], [3, 3, 2.3]);
});
await test('les « Pas d’accord » sortent dans les comptes, pesés', async () => {
  const r = await resto();
  for (const p of gens(3)) await oui(p, r, 'chaiseHaute', 0);
  await non(menteurs[1], r, 'chaiseHaute', 0);
  const c = (await infos(r)).chaiseHaute;
  assert.deepEqual([c.oui, c.sur, c.contre, c.contrePoids], [3, 4, 1, 0.4]);
});
await test('toujours rien avant trois « oui »', async () => {
  const r = await resto();
  for (const p of gens(2)) await oui(p, r, 'vinBio', 0);
  for (const p of gens(3)) await non(p, r, 'vinBio', 0);
  assert.deepEqual(await infos(r), {});
});
await test('une réponse de plus de deux ans ne compte plus', async () => {
  const r = await resto();
  const [vieux, ...autres] = gens(4);
  await oui(vieux, r, 'menuEnfant', 800);
  for (const p of autres) await non(p, r, 'menuEnfant', 795);
  assert.deepEqual(await fiabilite(vieux), { justes: 0, jugees: 0, poids: 0.75 });
});

console.log('\nLe score gardé la nuit');
// Comme dans Supabase : la clé de service passe outre la RLS.
await db.query(`alter role service_role bypassrls`);
await test('un score frais est lu tel quel ; plus de deux jours, recalculé', async () => {
  const r = await resto();
  const trois = gens(3);
  for (const p of trois) await oui(p, r, 'bieresArtisanales', 0);
  await db.query(`insert into public.fiabilites (profil_id, justes, jugees, poids) values ($1, 0, 9, 0.2)`, [trois[0]]);
  let b = (await infos(r)).bieresArtisanales;
  assert.deepEqual([b.fiables, b.ouiPoids], [2, 1.7]); // 0,2 + 0,75 + 0,75
  await db.query(`update public.fiabilites set calcule_le = now() - interval '3 days' where profil_id = $1`, [trois[0]]);
  b = (await infos(r)).bieresArtisanales;
  assert.deepEqual([b.fiables, b.ouiPoids], [3, 2.3]);
});
await test('la fonction Edge lit et écrit les scores ; personne d’autre', async () => {
  reussit(await en('service_role', null, `select * from public.fiabilite_des($1)`, [[MOI]]));
  reussit(await en('service_role', null, `select id from public.profils order by id limit 200`));
  reussit(
    await en(
      'service_role',
      null,
      `insert into public.fiabilites (profil_id, justes, jugees, poids) values ($1, 1, 1, 0.75)
       on conflict (profil_id) do update set poids = excluded.poids, calcule_le = excluded.calcule_le`,
      [MOI],
    ),
  );
  refuse(await lu(MOI, `select * from public.fiabilites`), '42501');
  refuse(await lu(MOI, `select * from public.fiabilite_des($1)`, [[MOI]]), '42501');
  refuse(await en('anon', null, `select * from public.fiabilite_des($1)`, [[MOI]]), '42501');
  refuse(await en('anon', null, `select * from public.infos_du_restaurant($1)`, [BIBO]), '42501');
  refuse(await en('anon', null, `select * from public.reglages_fiabilite()`), '42501');
});

bilan();
