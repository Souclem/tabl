// Test PGlite de la règle de visibilité appliquée d'un coup (migration
// 20261217000000_carte_rapide.sql) : `souvenirs_visibles` dit exactement
// ce que disait l'ancienne `peut_voir_souvenir`, moment par moment, pour
// chaque personne, sur des données tirées au sort (blocages, exclusions,
// comptes privés, Tables, tags, brouillons, deux annuaires) ; la carte,
// le réseau étendu, le Fil, les badges et la cloche rendent les mêmes
// lignes qu'avant (20261217020000_requetes_legeres.sql), les photos, les
// réactions, les commentaires et les tags aussi
// (20261217040000_verifier_une_fois.sql) ; et c'est plus rapide.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_visibilite_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const MIGRATION = '20261217000000_carte_rapide.sql';
const { db, en, lu, test, refuse, id, bilan } = await bancSupabase({ avant: MIGRATION });

// Un hasard toujours le même.
let graine = 20261217;
const hasard = () => {
  graine = (graine * 1664525 + 1013904223) % 4294967296;
  return graine / 4294967296;
};
const parmi = (liste) => liste[Math.floor(hasard() * liste.length)];
const fois = (n, f) => Array.from({ length: n }, (_, i) => f(i));

// ---- Les personnes, et ce qui les lie ----
const GENS = fois(30, (i) => id(i + 1));
for (const [i, uid] of GENS.entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo, est_prive) values ($1, $2, $3)
     on conflict (id) do update set pseudo = $2, est_prive = $3`,
    [uid, `personne${i}`, i % 3 === 0],
  );
}
const couples = GENS.flatMap((a) => GENS.filter((b) => b !== a).map((b) => [a, b]));
for (const [a, b] of couples) {
  const h = hasard();
  if (h < 0.25) {
    await db.query(
      `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, $3)`,
      [a, b, h < 0.2 ? 'accepte' : 'en_attente'],
    );
  } else if (h < 0.28) {
    await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [a, b]);
  }
}
const TABLES = [];
for (let i = 0; i < 6; i++) {
  const t = (
    await db.query(`insert into public.tables (nom, cree_par) values ($1, $2) returning id`, [`Table ${i}`, parmi(GENS)])
  ).rows[0].id;
  TABLES.push(t);
  for (const g of GENS.filter(() => hasard() < 0.25)) {
    await db.query(
      `insert into public.membres_table (table_id, profil_id, statut) values ($1, $2, $3) on conflict do nothing`,
      [t, g, parmi(['active', 'active', 'en_attente', 'parti'])],
    );
  }
}

// ---- Les restaurants (deux annuaires) et les moments ----
const RESTOS = [];
for (let i = 0; i < 150; i++) {
  RESTOS.push(
    (
      await db.query(
        `insert into public.restaurants (nom, ville, latitude, longitude, cree_par, categories)
         values ($1, 'Liège', $2, $3, $4, array[$5]) returning id`,
        [`Resto ${i}`, 50.6 + hasard() / 10, 5.5 + hasard() / 10, parmi(GENS), parmi(['Italien', 'Japonais'])],
      )
    ).rows[0].id,
  );
}
await db.query(`update public.annuaire_actif set source = 'google'`);
await db.query(`update public.restaurants set source = 'google' where id = any ($1)`, [RESTOS.filter((_, i) => i % 3)]);
await db.query(`update public.restaurants set source = 'foursquare' where not (id = any ($1))`, [
  RESTOS.filter((_, i) => i % 3),
]);
const MOMENTS = [];
for (let i = 0; i < 2500; i++) {
  const visibilite = parmi(['tout_le_monde', 'tout_le_monde', 'sauf', 'seulement']);
  const s = (
    await db.query(
      `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, emotion, date_visite, moment)
       values ($1, $2, $3, $4, $5, date '2026-01-01' + $6::int, $7) returning id`,
      [
        parmi(GENS),
        parmi(RESTOS),
        hasard() < 0.9 ? 'publie' : 'brouillon',
        visibilite,
        parmi(['😍', '🙂', null]),
        Math.floor(hasard() * 300),
        i % 2 ? 'soir' : 'midi',
      ],
    )
  ).rows[0].id;
  MOMENTS.push(s);
  if (visibilite !== 'tout_le_monde') {
    for (const g of GENS.filter(() => hasard() < 0.15)) {
      await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [s, g]);
    }
  }
  for (const g of GENS.filter(() => hasard() < 0.03)) {
    await db.query(`insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`, [s, g]);
  }
  if (hasard() < 0.1) {
    await db.query(
      `insert into public.associations_experience_table (souvenir_id, table_id, ajoute_par)
       select s.id, $2, s.auteur_id from public.souvenirs s where s.id = $1`,
      [s, parmi(TABLES)],
    );
  }
}
for (const g of GENS) {
  for (const r of RESTOS.filter(() => hasard() < 0.05)) {
    await db.query(`insert into public.restaurants_sauvegardes (restaurant_id, profil_id) values ($1, $2)`, [r, g]);
  }
}
// De quoi remplir la cloche : des réactions, des commentaires, une visite.
for (const s of MOMENTS.filter(() => hasard() < 0.4)) {
  for (const g of GENS.filter(() => hasard() < 0.06)) {
    await db.query(
      `insert into public.reactions (souvenir_id, profil_id, cree_le)
       values ($1, $2, timestamptz '2026-10-01' + $3::int * interval '1 minute')`,
      [s, g, Math.floor(hasard() * 60000)],
    );
  }
  if (hasard() < 0.5) {
    await db.query(
      `insert into public.commentaires (souvenir_id, auteur_id, texte, cree_le)
       values ($1, $2, 'Miam', timestamptz '2026-10-01' + $3::int * interval '1 minute')`,
      [s, parmi(GENS), Math.floor(hasard() * 60000)],
    );
  }
}
for (const g of GENS.filter((_, i) => i % 4)) {
  await db.query(
    `update public.profils set notifications_vues_le = timestamptz '2026-10-01' + $2::int * interval '1 minute' where id = $1`,
    [g, Math.floor(hasard() * 60000)],
  );
}
// Les photos : celles de test, partagées par beaucoup de moments ; la
// sienne, dans son dossier ; une boisson ; une photo de plus ; celles d'une
// recette ; et quelques-unes rangées chez quelqu'un d'autre (personne ne
// doit les voir par là).
const auteurDe = new Map(
  (await db.query(`select id, auteur_id from public.souvenirs`)).rows.map((l) => [l.id, l.auteur_id]),
);
const FICHIERS = new Set();
const fichier = (nom) => (FICHIERS.add(nom), nom);
for (const [i, s] of MOMENTS.entries()) {
  const dossier = hasard() < 0.95 ? auteurDe.get(s) : parmi(GENS);
  const photo = hasard() < 0.4 ? fichier(`demo/${i % 12}.jpg`) : fichier(`${dossier}/${i}.jpg`);
  const boisson = hasard() < 0.1 ? fichier(`${dossier}/${i}-b.jpg`) : null;
  await db.query(`update public.souvenirs set photo_url = $2, boisson_photo_url = $3 where id = $1`, [s, photo, boisson]);
  if (hasard() < 0.1) {
    await db.query(
      `insert into public.souvenirs_photos (souvenir_id, rang, chemin) values ($1, 1, $2)`,
      [s, hasard() < 0.1 ? 'demo/3.jpg' : fichier(`${dossier}/${i}-2.jpg`)],
    );
  }
  if (hasard() < 0.1) {
    await db.query(
      `insert into public.recettes (souvenir_id, auteur_id, texte, photo_url, photos) values ($1, $2, 'Sel', $3, $4)`,
      [s, auteurDe.get(s), fichier(`${dossier}/${i}-r.jpg`), [fichier(`${dossier}/${i}-r2.jpg`), fichier('demo/recette.jpg')]],
    );
  }
}
fichier(`${GENS[2]}/orpheline.jpg`);
for (const nom of FICHIERS) {
  await db.query(`insert into storage.objects (bucket_id, name) values ('souvenirs', $1)`, [nom]);
}
await db.exec(`grant select on storage.objects to authenticated`);
await db.exec('analyze');

// ---- Ce que chacun voit, par chaque chemin ----
const ZONE = '-90, -180, 90, 180';
const DEMANDES = {
  'ce que je vois': `select s.id from public.souvenirs s where public.peut_voir_souvenir(s.id) order by 1`,
  'la RLS des moments': `select id from public.souvenirs order by 1`,
  'les photos': `select name from storage.objects where bucket_id = 'souvenirs' order by 1`,
  'les réactions': `select souvenir_id, profil_id from public.reactions order by 1, 2`,
  'les commentaires': `select id from public.commentaires order by 1`,
  'les personnes identifiées': `select souvenir_id, profil_id from public.souvenirs_amis_tagues order by 1, 2`,
  'la carte, Amis': `select * from public.lieux_carte(${ZONE}, p_limite => 5000)`,
  'la carte, Moi': `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_mode => 'moi')`,
  'la carte, envies': `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_mode => 'envies')`,
  'une personne': `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_personne => '${GENS[3]}')`,
  'plusieurs personnes': `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_personnes => array['${GENS[3]}', '${GENS[8]}']::uuid[])`,
  'une Table': `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_table => '${TABLES[1]}')`,
  'une liste': `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_restaurants => array['${RESTOS[1]}', '${RESTOS[2]}', '${RESTOS[3]}']::uuid[])`,
  'des filtres': `select * from public.lieux_carte(50.62, 5.52, 50.68, 5.58, p_categories => array['Italien'], p_coups_de_coeur => true, p_la_ou_on_revient => true, p_depuis => '2026-03-01')`,
  'jamais essayé, un dîner': `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_jamais_essaye => true, p_moment => 'soir')`,
  'mes envies, chez une personne': `select * from public.lieux_carte(${ZONE}, p_limite => 5000, p_mes_envies => true, p_personne => '${GENS[3]}')`,
  'le réseau étendu': `select * from public.lieux_reseau_etendu(${ZONE}, null, 300)`,
  'le réseau étendu, des filtres': `select * from public.lieux_reseau_etendu(50.62, 5.52, 50.68, 5.58, array['Italien'], 300)`,
  'le Fil': `select * from public.fil_du_reseau(50) order by id`,
  'le Fil, court': `select * from public.fil_du_reseau(3) order by id`,
  'les badges': `select * from public.restaurants_de_mes_abonnements() order by restaurant`,
  'les notifications': `select * from public.mes_notifications(200) order by cree_le desc, type, acteur_id, souvenir_id, commentaire_id`,
};
async function tout() {
  const vu = {};
  const duree = {};
  for (const [nom, sql] of Object.entries(DEMANDES)) {
    const debut = performance.now();
    vu[nom] = [];
    for (const g of GENS) {
      const r = await lu(g, sql);
      assert.ok(r.ok, `${nom} : ${r.message}`);
      // Le compte de chaque visage : en plus depuis 20261217020000, vérifié
      // par tester_apercu_carte_pglite.mjs ; « nouveau depuis », depuis
      // 20261217050000, par tester_nouveautes_carte_pglite.mjs.
      vu[nom].push(r.rows.map(({ visages_ids, arrivee_le, ...l }) => l));
    }
    duree[nom] = performance.now() - debut;
  }
  return { vu, duree };
}

const avant = await tout();
const MIGRATIONS = new URL('../supabase/migrations/', import.meta.url);
for (const f of readdirSync(MIGRATIONS).filter((f) => f >= MIGRATION && f.endsWith('.sql')).sort()) {
  await db.exec(readFileSync(new URL(f, MIGRATIONS), 'utf8'));
}
const apres = await tout();

for (const nom of Object.keys(DEMANDES)) {
  const lignes = avant.vu[nom].reduce((n, l) => n + l.length, 0);
  await test(
    `${nom} : pareil pour les ${GENS.length} personnes (${lignes} lignes ; ` +
      `${Math.round(avant.duree[nom])} ms → ${Math.round(apres.duree[nom])} ms)`,
    async () => {
      assert.ok(lignes > 0, 'des données pour comparer');
      assert.deepEqual(apres.vu[nom], avant.vu[nom]);
    },
  );
}

await test('d’un coup ou un par un : la même réponse', async () => {
  for (const g of GENS) {
    await db.query(`select set_config('request.jwt.claim.sub', $1, false)`, [g]);
    const { rows } = await db.query(
      `select id from public.souvenirs_visibles($1::uuid[]) as v(id) order by 1`,
      [MOMENTS],
    );
    assert.deepEqual(rows, avant.vu['ce que je vois'][GENS.indexOf(g)]);
  }
});

await test('la cloche compte ce que l’écran montre depuis ma dernière visite', async () => {
  const GENRES = ['reaction', 'commentaire', 'reponse', 'nouvel_abonne', 'demande_suivi'];
  const comptes = new Set();
  for (const [i, g] of GENS.entries()) {
    const vues = (await lu(g, `select public.mes_notifications_vues_le() as le`)).rows[0].le;
    const attendu = avant.vu['les notifications'][i].filter(
      (n) => GENRES.includes(n.type) && (vues === null || n.cree_le > vues),
    ).length;
    for (const max of [10, 200]) {
      const r = await lu(g, `select public.nombre_de_nouveautes($1::text[], $2) as n`, [GENRES, max]);
      assert.ok(r.ok, r.message);
      assert.equal(r.rows[0].n, Math.min(attendu, max));
    }
    comptes.add(attendu);
  }
  assert.ok(comptes.size > 5, 'des comptes différents');
});

await test('une app installée demande ses notifications comme avant', async () => {
  for (const sql of [
    `select * from public.mes_notifications()`,
    `select * from public.mes_notifications(p_limite => 10)`,
  ]) {
    const r = await lu(GENS[1], sql);
    assert.ok(r.ok, r.message);
    assert.ok(r.rows.length > 0);
  }
  for (const sql of [`select * from public.mes_notifications()`, `select public.nombre_de_nouveautes('{}')`]) {
    refuse(await en('anon', null, sql), '42501');
  }
});

await test('la règle d’un coup ne s’appelle pas depuis l’app', async () => {
  for (const role of ['anon', 'authenticated']) {
    refuse(await en(role, GENS[0], `select * from public.souvenirs_visibles(array['${MOMENTS[0]}']::uuid[])`), '42501');
  }
});

bilan();
