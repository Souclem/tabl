// Test PGlite : deux mondes séparés (migrations
// 20261208000000_sources_separees.sql et 20261208010000_mondes_separes.sql).
// Un seul interrupteur en base (`annuaire_actif`) dit le monde en cours ;
// chaque restaurant appartient au monde où il a été créé, ceux écrits à la
// main et les lieux personnels compris. Ce qui vient de l'autre monde
// disparaît partout (restaurants, moments, les siens compris, envies,
// carte, compteurs, recherche), et revient quand on rebascule.
// Un lieu de Google n'entre qu'une fois, avec son seul identifiant.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_sources_separees_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, reussit, refuse, id, bilan } = await bancSupabase();
const un = async (sql, p) => (await db.query(sql, p)).rows[0];

const [MOI, AMI] = [id(1), id(2)];
for (const [i, uid] of [MOI, AMI].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `e${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, `compte${i}`],
  );
}
await db.query(`update public.profils set est_prive = false`);
await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [MOI, AMI]);

/** Le monde en cours : l'interrupteur, basculé par le propriétaire. */
const annuaire = (source = 'foursquare') =>
  db.query(`update public.annuaire_actif set source = $1, change_le = now()`, [source]);

const resto = async (nom, colonnes = {}) => {
  const tout = { nom, ville: 'Liège', latitude: 50.64, longitude: 5.57, nom_recherche: nom.toLowerCase(), cree_par: AMI, ...colonnes };
  const noms = Object.keys(tout);
  return (
    await un(
      `insert into public.restaurants (${noms.join(', ')}) values (${noms.map((_, i) => '$' + (i + 1)).join(', ')}) returning id`,
      Object.values(tout),
    )
  ).id;
};
const lienGoogle = async (placeId) =>
  (await un(`insert into public.lieux_google (place_id, cree_par) values ($1, $2) returning id`, [placeId, AMI])).id;
const moment = async (auteur, restaurant) =>
  (
    await un(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite)
       values ($1, $2, 'publie', 'tout_le_monde', '2026-03-01') returning id`,
      [auteur, restaurant],
    )
  ).id;

// Le monde Foursquare d'abord : ce qui existe avant la bascule.
await annuaire('foursquare');
const FSQ = await resto('Bibo', { fsq_place_id: 'fsq-bibo' });
const MANUEL = await resto('Chez Léon');
const MON_DOMICILE = await resto('Chez moi', {
  prive: true, genre: 'domicile', latitude: null, longitude: null, ville: '', cree_par: MOI,
});
// Puis le monde Google.
await annuaire('google');
const GOOGLE = await resto('Bibo', { lieu_google_id: await lienGoogle('ChIJbibo') });
const GOOGLE2 = await resto('Bistrot', { lieu_google_id: await lienGoogle('ChIJbistrot') });
await annuaire('foursquare');
await db.query(
  `insert into public.lieux_reference (fsq_place_id, nom, ville, pays, latitude, longitude, nom_recherche)
   values ('fsq-bibonne', 'Bibonne', 'Liège', 'BE', 50.6401, 5.5701, 'bibonne')`,
);

const MOMENT_FSQ = await moment(AMI, FSQ);
const MOMENT_GOOGLE = await moment(AMI, GOOGLE);
await moment(AMI, GOOGLE2);
const MOMENT_MANUEL = await moment(AMI, MANUEL);
const MON_MOMENT_FSQ = await moment(MOI, FSQ);
const MON_MOMENT_CHEZ_MOI = await moment(MOI, MON_DOMICILE);
await db.query(`insert into public.restaurants_sauvegardes (restaurant_id, profil_id) values ($1, $3), ($2, $3)`, [
  FSQ,
  GOOGLE,
  MOI,
]);

const ids = async (sql, params = []) => {
  const r = await lu(MOI, sql, params);
  reussit(r);
  return r.rows.map((l) => Object.values(l)[0]).sort();
};
const tries = (...x) => [...x].sort();

await test("l'interrupteur : Foursquare par défaut, lu par tous, écrit par personne", async () => {
  await annuaire();
  for (const role of ['anon', 'authenticated']) {
    const r = await en(role, role === 'anon' ? null : MOI, 'select source from public.annuaire_actif');
    reussit(r);
    assert.deepEqual(r.rows, [{ source: 'foursquare' }]);
  }
  refuse(await lu(MOI, `update public.annuaire_actif set source = 'google'`), '42501');
  refuse(await lu(MOI, `insert into public.annuaire_actif (id, source) values (false, 'google')`), '42501');
  refuse(await en('anon', null, `update public.annuaire_actif set source = 'google'`), '42501');
  // Une seule ligne, une source connue.
  refuse(await db.query(`insert into public.annuaire_actif (id) values (false)`).then(() => ({ ok: true }), (e) => ({ ok: false, code: e.code })), '23514');
  refuse(await db.query(`update public.annuaire_actif set source = 'yelp'`).then(() => ({ ok: true }), (e) => ({ ok: false, code: e.code })), '23514');
  // Sans ligne du tout : Foursquare, jamais une erreur.
  await db.query('delete from public.annuaire_actif');
  assert.equal((await lu(MOI, 'select public.source_active() as s')).rows[0].s, 'foursquare');
  await db.query('insert into public.annuaire_actif default values');
});

await test('Foursquare : ses restaurants, ceux écrits à la main et mes lieux créés là', async () => {
  await annuaire('foursquare');
  assert.deepEqual(await ids('select id from public.restaurants'), tries(FSQ, MANUEL, MON_DOMICILE));
});

await test('Google : on repart de zéro, rien de commun', async () => {
  await annuaire('google');
  assert.deepEqual(await ids('select id from public.restaurants'), tries(GOOGLE, GOOGLE2));
});

await test('la source : posée par la base, jamais vide, jamais choisie par l’app', async () => {
  const sources = (await db.query(`select id, source from public.restaurants`)).rows;
  const de = (r) => sources.find((l) => l.id === r).source;
  assert.equal(de(FSQ), 'foursquare');
  assert.equal(de(GOOGLE), 'google');
  assert.equal(de(MANUEL), 'foursquare');
  assert.equal(de(MON_DOMICILE), 'foursquare');
  assert.equal((await un(`select count(*)::int as n from public.restaurants where source is null`)).n, 0);
  // Créé en mode Google sans rien dire : Google.
  await annuaire('google');
  const cree = await lu(MOI, `insert into public.restaurants (nom, ville, cree_par) values ('Nouveau', 'Liège', $1) returning source`, [MOI]);
  reussit(cree);
  assert.equal(cree.rows[0].source, 'google');
  // Une autre source envoyée par l'app : refusée.
  refuse(await lu(MOI, `insert into public.restaurants (nom, ville, cree_par, source) values ('X', 'Liège', $1, 'foursquare')`, [MOI]), '42501');
  // Un lien Foursquare ne vit jamais dans le monde Google.
  refuse(
    await db.query(`insert into public.restaurants (nom, ville, cree_par, fsq_place_id, source) values ('Y', 'Liège', $1, 'fsq-z', 'google')`, [MOI])
      .then(() => ({ ok: true }), (e) => ({ ok: false, code: e.code })),
    '23514',
  );
  // Et la source ne se change pas.
  refuse(await lu(MOI, `update public.restaurants set source = 'foursquare' where id = $1`, [GOOGLE]), '42501');
});

await test('écrit à la main dans chaque monde : deux restaurants, chacun chez soi', async () => {
  await annuaire('google');
  const r = await lu(MOI, `insert into public.restaurants (nom, ville, nom_recherche, cree_par) values ('Chez Léon', 'Liège', 'chez leon', $1) returning id`, [MOI]);
  reussit(r);
  const LEON_GOOGLE = r.rows[0].id;
  // Ce que l'app cherche avant d'en créer un (même nom, même ville).
  const meme = `select id from public.restaurants where fsq_place_id is null and not prive and nom ilike 'Chez Léon' and ville ilike 'Liège'`;
  assert.deepEqual(await ids(meme), [LEON_GOOGLE]);
  await annuaire('foursquare');
  assert.deepEqual(await ids(meme), [MANUEL]);
});

await test('« Chez moi » : un par monde', async () => {
  const mesLieux = `select id from public.restaurants where prive and cree_par = '${MOI}'`;
  await annuaire('foursquare');
  assert.deepEqual(await ids(mesLieux), [MON_DOMICILE]);
  await annuaire('google');
  assert.deepEqual(await ids(mesLieux), []);
  const r = await lu(MOI, `insert into public.restaurants (nom, ville, nom_recherche, cree_par, prive, genre) values ('Chez moi', '', 'chez moi', $1, true, 'domicile') returning id`, [MOI]);
  reussit(r);
  assert.deepEqual(await ids(mesLieux), [r.rows[0].id]);
});

await test("les moments : ceux du monde en cours, les miens compris", async () => {
  await annuaire('foursquare');
  assert.deepEqual(
    await ids('select id from public.souvenirs'),
    tries(MOMENT_FSQ, MOMENT_MANUEL, MON_MOMENT_FSQ, MON_MOMENT_CHEZ_MOI),
  );
  await annuaire('google');
  const google = await ids('select id from public.souvenirs');
  assert.ok(google.includes(MOMENT_GOOGLE));
  for (const autre of [MOMENT_FSQ, MOMENT_MANUEL, MON_MOMENT_FSQ, MON_MOMENT_CHEZ_MOI]) {
    assert.ok(!google.includes(autre), `vu en mode Google : ${autre}`);
  }
  assert.equal(google.length, 2);
});

await test('peut_voir_souvenir (Fil, carte, réseau) : pareil', async () => {
  await annuaire('google');
  const r = await lu(MOI, 'select public.peut_voir_souvenir($1) as fsq, public.peut_voir_souvenir($2) as google, public.peut_voir_souvenir($3) as manuel', [
    MOMENT_FSQ,
    MOMENT_GOOGLE,
    MOMENT_MANUEL,
  ]);
  assert.deepEqual(r.rows[0], { fsq: false, google: true, manuel: false });
  const fil = await ids('select id from public.fil_du_reseau()');
  assert.ok(fil.includes(MOMENT_GOOGLE));
  assert.ok(!fil.includes(MOMENT_FSQ) && !fil.includes(MON_MOMENT_FSQ) && !fil.includes(MOMENT_MANUEL));
});

await test('les envies : celles du monde en cours', async () => {
  await annuaire('foursquare');
  assert.deepEqual(await ids('select restaurant_id from public.restaurants_sauvegardes'), [FSQ]);
  await annuaire('google');
  assert.deepEqual(await ids('select restaurant_id from public.restaurants_sauvegardes'), [GOOGLE]);
});

await test('les compteurs du profil : les moments du monde en cours', async () => {
  await annuaire('foursquare');
  assert.equal((await lu(MOI, 'select moments from public.compteurs_profil($1)', [AMI])).rows[0].moments, 2);
  await annuaire('google');
  assert.equal((await lu(MOI, 'select moments from public.compteurs_profil($1)', [AMI])).rows[0].moments, 2);
});

await test('la carte : les restaurants du monde en cours', async () => {
  await annuaire('foursquare');
  assert.deepEqual(await ids('select restaurant_id from public.lieux_carte(50, 5, 51, 6)'), tries(FSQ, MANUEL));
  await annuaire('google');
  assert.deepEqual(await ids('select restaurant_id from public.lieux_carte(50, 5, 51, 6)'), tries(GOOGLE, GOOGLE2));
});

await test('chercher : Foursquare lit son annuaire ; Google ne le lit jamais', async () => {
  await annuaire('foursquare');
  const fsq = (await lu(MOI, `select restaurant_id, fsq_place_id from public.rechercher_lieux('bibo')`)).rows;
  assert.ok(fsq.some((l) => l.restaurant_id === FSQ));
  assert.ok(fsq.some((l) => l.fsq_place_id === 'fsq-bibonne'));
  assert.ok(!fsq.some((l) => l.restaurant_id === GOOGLE));
  const leon = (await lu(MOI, `select restaurant_id from public.rechercher_lieux('chez leon')`)).rows;
  assert.deepEqual(leon.map((l) => l.restaurant_id), [MANUEL]);

  await annuaire('google');
  const google = (await lu(MOI, `select restaurant_id, fsq_place_id from public.rechercher_lieux('bibo')`)).rows;
  assert.deepEqual(google.map((l) => l.restaurant_id), [GOOGLE]);
  const leonGoogle = (await lu(MOI, `select restaurant_id from public.rechercher_lieux('chez leon')`)).rows;
  assert.ok(!leonGoogle.some((l) => l.restaurant_id === MANUEL));
  for (const appel of [
    'select fsq_place_id from public.lieux_proches(50.64, 5.57, 500)',
    'select fsq_place_id from public.lieux_zone(50.63, 5.56, 50.65, 5.58, 16)',
  ]) {
    const r = await lu(MOI, appel);
    reussit(r);
    assert.ok(!r.rows.some((l) => l.fsq_place_id), `${appel} : ${JSON.stringify(r.rows)}`);
  }
});

await test("écrire vers l'autre monde : refusé (un brouillon d'avant la bascule)", async () => {
  await annuaire('google');
  // Un moment, une envie, une liste qui visent un restaurant de Foursquare.
  refuse(
    await lu(MOI, `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite)
       values ($1, $2, 'publie', 'tout_le_monde', '2026-03-02')`, [MOI, MANUEL]),
    '42501',
  );
  refuse(await lu(MOI, `insert into public.restaurants_sauvegardes (restaurant_id, profil_id) values ($1, $2)`, [MANUEL, MOI]), '42501');
  const liste = await un(`insert into public.listes (auteur_id, nom) values ($1, 'À tester') returning id`, [MOI]);
  refuse(await lu(MOI, `insert into public.listes_restaurants (liste_id, restaurant_id) values ($1, $2)`, [liste.id, FSQ]), '42501');
  // Ni déplacer un moment vers l'autre monde.
  const mien = await lu(MOI, `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite)
     values ($1, $2, 'publie', 'tout_le_monde', '2026-03-02') returning id`, [MOI, GOOGLE]);
  reussit(mien);
  const deplace = await lu(MOI, `update public.souvenirs set restaurant_id = $2 where id = $1`, [mien.rows[0].id, FSQ]);
  if (deplace.ok) assert.equal(deplace.nb, 0, 'moment déplacé vers Foursquare');
  // Dans son monde, tout passe.
  reussit(await lu(MOI, `insert into public.listes_restaurants (liste_id, restaurant_id) values ($1, $2)`, [liste.id, GOOGLE2]));
  reussit(await lu(MOI, `delete from public.souvenirs where id = $1`, [mien.rows[0].id]));
});

await test('rebasculer vers Foursquare : tout revient', async () => {
  await annuaire('google');
  await annuaire('foursquare');
  assert.deepEqual(
    await ids('select id from public.souvenirs'),
    tries(MOMENT_FSQ, MOMENT_MANUEL, MON_MOMENT_FSQ, MON_MOMENT_CHEZ_MOI),
  );
  assert.ok((await ids('select id from public.restaurants')).includes(MANUEL));
});

await test('un lieu de Google : son identifiant, une seule fois, en son nom', async () => {
  await annuaire('google');
  const r = await lu(MOI, `insert into public.lieux_google (place_id) values ('ChIJnouveau') returning id, cree_par`);
  reussit(r);
  assert.equal(r.rows[0].cree_par, MOI);
  refuse(await lu(AMI, `insert into public.lieux_google (place_id) values ('ChIJnouveau')`), '23505');
  refuse(await lu(MOI, `insert into public.lieux_google (place_id) values ($1)`, ['x'.repeat(301)]), '23514');
  refuse(await lu(MOI, `insert into public.lieux_google (place_id, cree_par) values ('ChIJ2', $1)`, [AMI]), '42501');
  refuse(await lu(MOI, `update public.lieux_google set place_id = 'pirate' where id = $1`, [r.rows[0].id]), '42501');
  const efface = await lu(MOI, `delete from public.lieux_google where id = $1`, [r.rows[0].id]);
  assert.ok(!efface.ok || efface.nb === 0, 'effacé');
});

await test('un restaurant par lieu de Google, et jamais deux annuaires à la fois', async () => {
  await annuaire('google');
  const lien = (await lu(MOI, `insert into public.lieux_google (place_id) values ('ChIJunique') returning id`)).rows[0].id;
  const creer = (cols) =>
    lu(
      MOI,
      `insert into public.restaurants (nom, ville, cree_par, ${Object.keys(cols).join(', ')}) values ('Unique', 'Liège', $1, ${Object.keys(
        cols,
      )
        .map((_, i) => '$' + (i + 2))
        .join(', ')}) returning id`,
      [MOI, ...Object.values(cols)],
    );
  reussit(await creer({ lieu_google_id: lien }));
  refuse(await creer({ lieu_google_id: lien }), '23505');
  const autre = (await lu(MOI, `insert into public.lieux_google (place_id) values ('ChIJdeux') returning id`)).rows[0].id;
  refuse(await creer({ lieu_google_id: autre, fsq_place_id: 'fsq-x' }), '23514');
  // En mode Google, un lien Foursquare est refusé.
  refuse(await creer({ fsq_place_id: 'fsq-y' }), '23514');
});

await test("pas d'écriture sans fin : 20 lieux de Google par heure", async () => {
  const deja = Number((await un(`select count(*) from public.lieux_google where cree_par = $1`, [MOI])).count);
  for (let i = deja; i < 20; i++) {
    reussit(await lu(MOI, `insert into public.lieux_google (place_id) values ($1)`, [`ChIJlimite${i}`]));
  }
  refuse(await lu(MOI, `insert into public.lieux_google (place_id) values ('ChIJde-trop')`), '42501');
});

bilan();
