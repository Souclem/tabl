// Test PGlite d'un moment sans restaurant (migration
// 20261222060000_moment_sans_restaurant.sql) : seule la photo est
// obligatoire pour publier (décision du propriétaire, 2026-12-22).
//
// Un moment sans restaurant s'écrit, se modifie et se supprime ; il se voit
// comme un autre (la RLS des moments, le Fil, les photos, les réactions,
// les commentaires, les tags, la cloche, les Tables), avec les mêmes
// règles (compte privé, abonnement en attente, blocage dans les deux sens,
// « Seulement… », identifié) ; il n'est sur aucune carte ni dans aucune
// fonction des restaurants ; il n'est d'aucun monde (il se voit quel que
// soit l'interrupteur), alors qu'un moment d'un restaurant de l'autre monde
// reste caché ; et un moment avec un restaurant s'écrit comme avant.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_moment_sans_restaurant_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, reussit, refuse, id, bilan } = await bancSupabase();
const un = async (sql, p) => (await db.query(sql, p)).rows[0];

// ------------------------------------------------------------
//  Les personnes (créées en superutilisateur, donc hors policies)
// ------------------------------------------------------------
const AUTEUR = id(1); // compte privé, publie sans restaurant
const ABONNE = id(2); // le suit, accepté
const ATTENTE = id(3); // a demandé à le suivre, pas encore accepté
const INCONNU = id(4); // ne le suit pas
const BLOQUE = id(5); // le suivait ; l'auteur l'a bloqué
const BLOQUEUR = id(6); // le suit, mais l'a bloqué
const IDENTIFIE = id(7); // ne le suit pas, identifié sur le moment
const MEMBRE = id(8); // membre d'une Table de l'auteur
const PUBLIC = id(9); // compte public, publie aussi sans restaurant
const VOISIN = id(10); // suit l'abonné : l'auteur est dans son réseau étendu

const NOMS = {
  [AUTEUR]: 'auteur', [ABONNE]: 'abonne', [ATTENTE]: 'attente', [INCONNU]: 'inconnu',
  [BLOQUE]: 'bloque', [BLOQUEUR]: 'bloqueur', [IDENTIFIE]: 'identifie', [MEMBRE]: 'membre',
  [PUBLIC]: 'public', [VOISIN]: 'voisin',
};
for (const [uid, pseudo] of Object.entries(NOMS)) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo, est_prive) values ($1, $2, $3)
     on conflict (id) do update set pseudo = $2, est_prive = $3`,
    [uid, pseudo, uid === AUTEUR],
  );
}
const suit = (suiveur, suivi, statut = 'accepte') =>
  db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, $3)`, [suiveur, suivi, statut]);
for (const qui of [ABONNE, BLOQUE, BLOQUEUR]) await suit(qui, AUTEUR);
await suit(ATTENTE, AUTEUR, 'en_attente');
await suit(VOISIN, ABONNE);
await suit(ABONNE, PUBLIC);
await db.query(
  `insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2), ($3, $1)`,
  [AUTEUR, BLOQUE, BLOQUEUR],
);
const TABLE = (await un(`insert into public.tables (nom, cree_par) values ('Les copains', $1) returning id`, [AUTEUR])).id;
await db.query(
  `insert into public.membres_table (table_id, profil_id, statut, est_admin) values ($1, $2, 'active', true), ($1, $3, 'active', false)`,
  [TABLE, AUTEUR, MEMBRE],
);

// ------------------------------------------------------------
//  Les deux mondes, un restaurant dans chacun
// ------------------------------------------------------------
const annuaire = (source) =>
  db.query(`update public.annuaire_actif set source = $1, change_le = now()`, [source]);
const resto = async (nom, colonnes = {}) => {
  const tout = { nom, ville: 'Liège', latitude: 50.64, longitude: 5.57, nom_recherche: nom.toLowerCase(), cree_par: PUBLIC, ...colonnes };
  const noms = Object.keys(tout);
  return (
    await un(
      `insert into public.restaurants (${noms.join(', ')}) values (${noms.map((_, i) => '$' + (i + 1)).join(', ')}) returning id`,
      Object.values(tout),
    )
  ).id;
};
await annuaire('google');
const GOOGLE = await resto('Bistrot', {
  lieu_google_id: (await un(`insert into public.lieux_google (place_id, cree_par) values ('ChIJbistrot', $1) returning id`, [PUBLIC])).id,
});
await annuaire('foursquare');
const FSQ = await resto('Bibo', { fsq_place_id: 'fsq-bibo' });
// Le « chez moi » de quelqu'un d'autre : personne n'y publie.
const CHEZ_PUBLIC = await resto('Chez moi', { prive: true, genre: 'domicile', latitude: null, longitude: null, ville: '' });

// ------------------------------------------------------------
//  Les moments, écrits comme l'app les écrit (sous la RLS)
// ------------------------------------------------------------
/** [qui] publie un moment ; [colonnes] en plus. Rend la réponse brute. */
const publier = (qui, colonnes = {}) => {
  const tout = { auteur_id: qui, statut: 'publie', visibilite: 'tout_le_monde', date_visite: '2026-12-20', ...colonnes };
  const noms = Object.keys(tout);
  return lu(
    qui,
    `insert into public.souvenirs (${noms.join(', ')}) values (${noms.map((_, i) => '$' + (i + 1)).join(', ')}) returning id, restaurant_id`,
    Object.values(tout),
  );
};
const publie = async (qui, colonnes) => {
  const r = await publier(qui, colonnes);
  reussit(r);
  return r.rows[0].id;
};

const PHOTO = `${AUTEUR}/sans.jpg`;
const M_SANS = await publie(AUTEUR, { photo_url: PHOTO, legende: 'Un café en terrasse' });
const M_SEUL = await publie(AUTEUR, { photo_url: `${AUTEUR}/seul.jpg`, visibilite: 'seulement' });
const M_TABLE = await publie(AUTEUR, { photo_url: `${AUTEUR}/table.jpg`, visibilite: 'seulement' });
const M_BROUILLON = await publie(AUTEUR, { photo_url: `${AUTEUR}/brouillon.jpg`, statut: 'brouillon' });
const M_FSQ = await publie(AUTEUR, { photo_url: `${AUTEUR}/bibo.jpg`, restaurant_id: FSQ });
await annuaire('google');
const M_GOOGLE = await publie(AUTEUR, { photo_url: `${AUTEUR}/bistrot.jpg`, restaurant_id: GOOGLE });
await annuaire('foursquare');
const MP_SANS = await publie(PUBLIC, { photo_url: `${PUBLIC}/sans.jpg` });

// Ce qui les entoure, écrit par l'auteur lui-même : l'identifié, l'audience,
// la Table, une photo de plus.
for (const [sql, params] of [
  [`insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`, [M_SANS, IDENTIFIE]],
  [`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [M_SEUL, INCONNU]],
  [`insert into public.associations_experience_table (souvenir_id, table_id, ajoute_par) values ($1, $2, $3)`, [M_TABLE, TABLE, AUTEUR]],
  [`insert into public.souvenirs_photos (souvenir_id, rang, chemin) values ($1, 1, $2)`, [M_SANS, `${AUTEUR}/sans-2.jpg`]],
]) {
  reussit(await lu(AUTEUR, sql, params));
}
reussit(await lu(PUBLIC, `insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`, [MP_SANS, IDENTIFIE]));
// Les fichiers, déposés par le stockage.
for (const nom of [PHOTO, `${PHOTO}-vignette.jpg`, `${AUTEUR}/sans-2.jpg`, `${AUTEUR}/bistrot.jpg`]) {
  await db.query(`insert into storage.objects (bucket_id, name) values ('souvenirs', $1)`, [nom]);
}
await db.exec(`grant select on storage.objects to authenticated`);

const TOUS = [M_SANS, M_SEUL, M_TABLE, M_BROUILLON, M_FSQ, M_GOOGLE, MP_SANS];
const NOM_MOMENT = {
  [M_SANS]: 'sans', [M_SEUL]: 'seulement', [M_TABLE]: 'table', [M_BROUILLON]: 'brouillon',
  [M_FSQ]: 'bibo', [M_GOOGLE]: 'bistrot', [MP_SANS]: 'public-sans',
};
const noms = (ids) => ids.map((i) => NOM_MOMENT[i] ?? i).sort();

/** Les moments (parmi les nôtres) que [qui] lit par la RLS des moments. */
const vus = async (qui) => {
  const r = await lu(qui, `select id from public.souvenirs where id = any ($1)`, [TOUS]);
  reussit(r);
  return noms(r.rows.map((l) => l.id));
};
/** Les moments que [qui] reçoit dans son Fil. */
const fil = async (qui) => {
  const r = await lu(qui, `select id from public.fil_du_reseau(200)`);
  reussit(r);
  return noms(r.rows.map((l) => l.id).filter((i) => TOUS.includes(i)));
};

// ------------------------------------------------------------
//  Écrire
// ------------------------------------------------------------
await test('publier sans restaurant : accepté, le restaurant reste vide', async () => {
  const r = await publier(AUTEUR, { photo_url: `${AUTEUR}/encore.jpg` });
  reussit(r);
  assert.equal(r.rows[0].restaurant_id, null);
  reussit(await lu(AUTEUR, `delete from public.souvenirs where id = $1`, [r.rows[0].id]));
});

await test('un brouillon sans restaurant se publie, se modifie et se supprime', async () => {
  const b = await publie(AUTEUR, { statut: 'brouillon' });
  const maj = await lu(AUTEUR, `update public.souvenirs set statut = 'publie', photo_url = $2, legende = 'Enfin' where id = $1 returning id`, [b, `${AUTEUR}/b.jpg`]);
  reussit(maj);
  assert.equal(maj.rows.length, 1);
  const sup = await lu(AUTEUR, `delete from public.souvenirs where id = $1 returning id`, [b]);
  reussit(sup);
  assert.equal(sup.rows.length, 1);
});

await test('un moment avec restaurant s’écrit comme avant, et peut perdre son restaurant', async () => {
  const r = await publier(PUBLIC, { photo_url: `${PUBLIC}/bibo.jpg`, restaurant_id: FSQ });
  reussit(r);
  assert.equal(r.rows[0].restaurant_id, FSQ);
  const sans = await lu(PUBLIC, `update public.souvenirs set restaurant_id = null where id = $1 returning restaurant_id`, [r.rows[0].id]);
  reussit(sans);
  assert.deepEqual(sans.rows, [{ restaurant_id: null }]);
  const avec = await lu(PUBLIC, `update public.souvenirs set restaurant_id = $2 where id = $1 returning restaurant_id`, [r.rows[0].id, FSQ]);
  reussit(avec);
  assert.deepEqual(avec.rows, [{ restaurant_id: FSQ }]);
  reussit(await lu(PUBLIC, `delete from public.souvenirs where id = $1`, [r.rows[0].id]));
});

await test('toujours refusés : le « chez moi » de quelqu’un, un restaurant de l’autre monde, au nom d’un autre', async () => {
  refuse(await publier(AUTEUR, { restaurant_id: CHEZ_PUBLIC }), '42501');
  refuse(await publier(AUTEUR, { restaurant_id: GOOGLE }), '42501');
  refuse(await lu(AUTEUR, `insert into public.souvenirs (auteur_id, statut, visibilite) values ($1, 'publie', 'tout_le_monde')`, [PUBLIC]), '42501');
  // Ni en y déplaçant un moment sans restaurant.
  const r = await lu(AUTEUR, `update public.souvenirs set restaurant_id = $2 where id = $1`, [M_SANS, CHEZ_PUBLIC]);
  refuse(r, '42501');
  refuse(await lu(AUTEUR, `update public.souvenirs set restaurant_id = $2 where id = $1`, [M_SANS, GOOGLE]), '42501');
});

await test('la base reste stricte : un restaurant inconnu est refusé', async () => {
  refuse(await publier(AUTEUR, { restaurant_id: id(999) }));
});

// ------------------------------------------------------------
//  Voir, avec les mêmes règles qu'un autre moment
// ------------------------------------------------------------
await test('la RLS des moments : chacun voit ce que la règle lui donne', async () => {
  await annuaire('foursquare');
  const attendu = {
    [AUTEUR]: ['bibo', 'brouillon', 'public-sans', 'sans', 'seulement', 'table'],
    [ABONNE]: ['bibo', 'public-sans', 'sans'],
    [ATTENTE]: ['public-sans'],
    [INCONNU]: ['public-sans', 'seulement'],
    [BLOQUE]: ['public-sans'],
    [BLOQUEUR]: ['public-sans'],
    [IDENTIFIE]: ['public-sans', 'sans'],
    [MEMBRE]: ['public-sans', 'table'],
  };
  for (const [qui, liste] of Object.entries(attendu)) {
    assert.deepEqual(await vus(qui), liste, NOMS[qui]);
  }
  // Sans compte : rien.
  const anon = await en('anon', null, `select id from public.souvenirs`);
  assert.ok(!anon.ok || anon.rows.length === 0);
});

await test('peut_voir_souvenir et souvenirs_visibles disent la même chose', async () => {
  for (const qui of Object.keys(NOMS)) {
    await db.query(`select set_config('request.jwt.claim.sub', $1, false)`, [qui]);
    const dUnCoup = (await db.query(`select id from public.souvenirs_visibles($1::uuid[]) as v(id)`, [TOUS])).rows.map((l) => l.id);
    for (const m of TOUS) {
      const un1 = (await db.query(`select public.peut_voir_souvenir($1) as v`, [m])).rows[0].v;
      assert.equal(un1, dUnCoup.includes(m), `${NOMS[qui]} / ${NOM_MOMENT[m]}`);
    }
  }
  await db.query(`select set_config('request.jwt.claim.sub', '', false)`);
  for (const role of ['anon', 'authenticated']) {
    refuse(await en(role, AUTEUR, `select * from public.souvenirs_visibles(array['${M_SANS}']::uuid[])`), '42501');
  }
});

await test('le Fil : abonnés, identifiés, « Seulement… », Tables ; jamais à travers un blocage', async () => {
  await annuaire('foursquare');
  const attendu = {
    [AUTEUR]: ['bibo', 'sans', 'seulement', 'table'],
    [ABONNE]: ['bibo', 'public-sans', 'sans'],
    [ATTENTE]: [],
    [INCONNU]: ['seulement'],
    [BLOQUE]: [],
    [BLOQUEUR]: [],
    [IDENTIFIE]: ['public-sans', 'sans'],
    [MEMBRE]: ['table'],
  };
  for (const [qui, liste] of Object.entries(attendu)) {
    assert.deepEqual(await fil(qui), liste, NOMS[qui]);
  }
  const ligne = (await lu(ABONNE, `select * from public.fil_du_reseau(200) where id = $1`, [M_SANS])).rows[0];
  assert.equal(ligne.restaurant_id, null);
  assert.equal(ligne.legende, 'Un café en terrasse');
});

await test('le profil de l’auteur (onglet Souvenirs) et son compteur', async () => {
  await annuaire('foursquare');
  const profil = `select id from public.souvenirs where auteur_id = $1 and statut = 'publie' and not est_souvenir`;
  const r = await lu(ABONNE, profil, [AUTEUR]);
  reussit(r);
  assert.deepEqual(noms(r.rows.map((l) => l.id)), ['bibo', 'sans']);
  const c = await lu(ABONNE, `select * from public.compteurs_profil($1)`, [AUTEUR]);
  reussit(c);
  // Publiés : sans, seulement, table, bibo (le bistrot est de l'autre monde).
  assert.equal(c.rows[0].moments, 4);
  await annuaire('google');
  // sans, seulement, table, bistrot.
  assert.equal((await lu(ABONNE, `select * from public.compteurs_profil($1)`, [AUTEUR])).rows[0].moments, 4);
  assert.equal((await lu(INCONNU, `select * from public.compteurs_profil($1)`, [PUBLIC])).rows[0].moments, 1);
  await annuaire('foursquare');
});

await test('ses photos (la principale, sa miniature, les autres) : à qui voit le moment', async () => {
  const photos = [PHOTO, `${PHOTO}-vignette.jpg`, `${AUTEUR}/sans-2.jpg`];
  const lesPhotos = async (qui) => {
    const r = await lu(qui, `select name from storage.objects where bucket_id = 'souvenirs' and name = any ($1) order by 1`, [photos]);
    reussit(r);
    return r.rows.map((l) => l.name);
  };
  const toutes = [...photos].sort();
  assert.deepEqual(await lesPhotos(ABONNE), toutes);
  assert.deepEqual(await lesPhotos(IDENTIFIE), toutes);
  for (const qui of [ATTENTE, INCONNU, BLOQUE, BLOQUEUR, MEMBRE]) {
    assert.deepEqual(await lesPhotos(qui), [], NOMS[qui]);
  }
  const autres = async (qui) => (await lu(qui, `select chemin from public.souvenirs_photos where souvenir_id = $1`, [M_SANS])).rows.length;
  assert.equal(await autres(ABONNE), 1);
  assert.equal(await autres(INCONNU), 0);
});

await test('réagir, commenter : qui le voit peut ; les autres non', async () => {
  reussit(await lu(ABONNE, `insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`, [M_SANS, ABONNE]));
  reussit(await lu(ABONNE, `insert into public.commentaires (souvenir_id, auteur_id, texte) values ($1, $2, 'Joli !')`, [M_SANS, ABONNE]));
  reussit(await lu(IDENTIFIE, `insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`, [M_SANS, IDENTIFIE]));
  for (const qui of [INCONNU, BLOQUE, BLOQUEUR, ATTENTE]) {
    refuse(await lu(qui, `insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`, [M_SANS, qui]), '42501');
    refuse(await lu(qui, `insert into public.commentaires (souvenir_id, auteur_id, texte) values ($1, $2, 'Oh')`, [M_SANS, qui]), '42501');
  }
  const compte = async (qui, table) => (await lu(qui, `select count(*)::int as n from public.${table} where souvenir_id = $1`, [M_SANS])).rows[0].n;
  assert.equal(await compte(ABONNE, 'reactions'), 2);
  assert.equal(await compte(ABONNE, 'commentaires'), 1);
  assert.equal(await compte(INCONNU, 'reactions'), 0);
  assert.equal(await compte(BLOQUE, 'commentaires'), 0);
  // Les identifiés aussi se lisent comme sur un autre moment.
  assert.equal(await compte(ABONNE, 'souvenirs_amis_tagues'), 1);
  assert.equal(await compte(INCONNU, 'souvenirs_amis_tagues'), 0);
});

await test('la cloche : réactions et commentaires sur un moment sans restaurant', async () => {
  const r = await lu(AUTEUR, `select * from public.mes_notifications(80) where souvenir_id = $1 order by type, acteur_id`, [M_SANS]);
  reussit(r);
  assert.deepEqual(
    r.rows.map((l) => [l.type, NOMS[l.acteur_id], l.restaurant_id, l.restaurant_nom, l.souvenir_photo]),
    [
      ['commentaire', 'abonne', null, null, PHOTO],
      ['reaction', 'abonne', null, null, PHOTO],
      ['reaction', 'identifie', null, null, PHOTO],
    ],
  );
  const n = await lu(AUTEUR, `select public.nombre_de_nouveautes(array['reaction', 'commentaire'], 10) as n`);
  reussit(n);
  assert.equal(n.rows[0].n, 3);
});

await test('les tags : le moment où l’on m’a identifié, sur mon profil', async () => {
  const r = await lu(INCONNU, `select id from public.moments_ou_tague($1)`, [IDENTIFIE]);
  reussit(r);
  // Celui du compte public ; celui du compte privé reste à ses abonnés.
  assert.deepEqual(noms(r.rows.map((l) => l.id)), ['public-sans']);
  const lui = await lu(ABONNE, `select id from public.moments_ou_tague($1)`, [IDENTIFIE]);
  assert.deepEqual(noms(lui.rows.map((l) => l.id)), ['public-sans']);
});

await test('une Table : le moment s’y associe et ses membres le voient', async () => {
  const r = await lu(MEMBRE, `select souvenir_id from public.associations_experience_table where table_id = $1`, [TABLE]);
  reussit(r);
  assert.deepEqual(noms(r.rows.map((l) => l.souvenir_id)), ['table']);
  // Une Table de plus, posée sur le moment sans restaurant par son auteur.
  reussit(await lu(AUTEUR, `insert into public.associations_experience_table (souvenir_id, table_id, ajoute_par) values ($1, $2, $3)`, [M_SANS, TABLE, AUTEUR]));
  assert.ok((await vus(MEMBRE)).includes('sans'));
  reussit(await lu(AUTEUR, `delete from public.associations_experience_table where souvenir_id = $1 and table_id = $2`, [M_SANS, TABLE]));
  assert.ok(!(await vus(MEMBRE)).includes('sans'));
});

// ------------------------------------------------------------
//  Aucune carte, aucune fiche
// ------------------------------------------------------------
const ZONE = '-90, -180, 90, 180';
await test('la carte : jamais de lieu vide, et le moment sans restaurant ne compte pas', async () => {
  await annuaire('foursquare');
  for (const [qui, mode] of [[ABONNE, 'cercle'], [AUTEUR, 'moi'], [IDENTIFIE, 'cercle'], [INCONNU, 'cercle']]) {
    const r = await lu(qui, `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_mode => $1)`, [mode]);
    reussit(r);
    assert.ok(r.rows.every((l) => l.restaurant_id !== null), `${NOMS[qui]} : un lieu vide`);
    const visites = r.rows.reduce((n, l) => n + l.visites, 0);
    // Seul le moment chez Bibo est sur une carte (celle de l'abonné et la
    // mienne) ; l'identifié et l'inconnu n'en voient aucun.
    assert.equal(visites, qui === ABONNE || qui === AUTEUR ? 1 : 0, NOMS[qui]);
  }
  const p = await lu(INCONNU, `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_personne => $1)`, [PUBLIC]);
  reussit(p);
  assert.equal(p.rows.length, 0);
  const e = await lu(VOISIN, `select * from public.lieux_reseau_etendu(${ZONE}, null, 300)`);
  reussit(e);
  assert.ok(e.rows.every((l) => l.restaurant_id !== null));
});

await test('la fiche, les badges, le classement, « Découvert par » : seulement les moments du restaurant', async () => {
  const badges = await lu(ABONNE, `select * from public.restaurants_de_mes_abonnements()`);
  reussit(badges);
  assert.deepEqual(badges.rows.map((l) => [l.restaurant, l.venus]), [[FSQ, 1]]);
  for (const sql of [
    `select * from public.classement_restaurant($1)`,
    `select * from public.decouverte_restaurant($1)`,
    `select * from public.infos_du_restaurant($1)`,
    `select public.suis_alle_au_restaurant($1)`,
  ]) {
    reussit(await lu(ABONNE, sql, [FSQ]));
    reussit(await lu(ABONNE, sql, [null]));
  }
  const reseau = await lu(VOISIN, `select id from public.moments_reseau_etendu($1)`, [FSQ]);
  reussit(reseau);
  assert.ok(!reseau.rows.some((l) => l.id === M_SANS));
  const vide = await lu(VOISIN, `select id from public.moments_reseau_etendu(null)`);
  reussit(vide);
  assert.equal(vide.rows.length, 0);
  const listes = await lu(ABONNE, `select * from public.adresses_de_liste($1, array[$2]::uuid[])`, [AUTEUR, FSQ]);
  reussit(listes);
  assert.deepEqual(listes.rows.map((l) => l.restaurant_id), [FSQ]);
  reussit(await lu(ABONNE, `select * from public.suggestions_amis()`));
  // Un lieu personnel n'est visible que par ses moments : un moment sans
  // restaurant n'en ouvre aucun.
  assert.deepEqual(
    (await lu(ABONNE, `select id from public.restaurants where id = $1`, [CHEZ_PUBLIC])).rows,
    [],
  );
});

// ------------------------------------------------------------
//  D'aucun monde
// ------------------------------------------------------------
await test('il reste visible après la bascule ; celui de l’autre monde reste caché', async () => {
  await annuaire('google');
  assert.deepEqual(await vus(ABONNE), ['bistrot', 'public-sans', 'sans']);
  assert.deepEqual(await vus(AUTEUR), ['bistrot', 'brouillon', 'public-sans', 'sans', 'seulement', 'table']);
  assert.deepEqual(await fil(ABONNE), ['bistrot', 'public-sans', 'sans']);
  assert.deepEqual(await fil(AUTEUR), ['bistrot', 'sans', 'seulement', 'table']);
  assert.deepEqual(await fil(INCONNU), ['seulement']);
  // Toujours la même règle : ni le bloqué, ni le compte en attente.
  assert.deepEqual(await fil(BLOQUE), []);
  assert.deepEqual(await vus(ATTENTE), ['public-sans']);
  // Ses photos, ses réactions, sa cloche : pareil.
  assert.equal((await lu(ABONNE, `select count(*)::int as n from public.reactions where souvenir_id = $1`, [M_SANS])).rows[0].n, 2);
  assert.equal(
    (await lu(ABONNE, `select count(*)::int as n from storage.objects where name = $1`, [PHOTO])).rows[0].n,
    1,
  );
  assert.equal(
    (await lu(AUTEUR, `select count(*)::int as n from public.mes_notifications(80) where souvenir_id = $1`, [M_SANS])).rows[0].n,
    3,
  );
  // On y publie aussi, et on le modifie, dans ce monde-là.
  const r = await publier(AUTEUR, { photo_url: `${AUTEUR}/google-sans.jpg` });
  reussit(r);
  reussit(await lu(AUTEUR, `update public.souvenirs set legende = 'Modifié' where id = $1`, [M_SANS]));
  reussit(await lu(AUTEUR, `delete from public.souvenirs where id = $1`, [r.rows[0].id]));

  await annuaire('foursquare');
  assert.deepEqual(await vus(ABONNE), ['bibo', 'public-sans', 'sans']);
  assert.deepEqual(await fil(ABONNE), ['bibo', 'public-sans', 'sans']);
  // Le bistrot (Google) : caché, même à son auteur, même ses photos.
  assert.ok(!(await vus(AUTEUR)).includes('bistrot'));
  assert.equal(
    (await lu(ABONNE, `select count(*)::int as n from storage.objects where name = $1`, [`${AUTEUR}/bistrot.jpg`])).rows[0].n,
    0,
  );
  refuse(await lu(ABONNE, `insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`, [M_GOOGLE, ABONNE]), '42501');
  // Et il ne se modifie pas d'ici.
  const maj = await lu(AUTEUR, `update public.souvenirs set legende = 'x' where id = $1 returning id`, [M_GOOGLE]);
  reussit(maj);
  assert.equal(maj.rows.length, 0);
});

bilan();
