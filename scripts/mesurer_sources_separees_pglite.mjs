// Mesure PGlite : les migrations des deux annuaires
// (20261208000000_sources_separees.sql, puis 20261208010000_mondes_separes.sql)
// ralentissent-elles ce qui lit beaucoup de moments ? Une base de taille
// réaliste (tirée au sort, toujours la même), les mêmes lectures avant,
// après chacune, puis l'interrupteur sur Google, en millisecondes (médiane
// de 5). Règle : « mesurer avant de pousser » (docs/regles.md,
// peut_voir_souvenir).
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/mesurer_sources_separees_pglite.mjs
//
// PGlite (WebAssembly) est plus lent que la vraie base : seuls comptent
// l'écart entre avant et après, et qu'aucune lecture n'explose. Ne touche
// jamais à la vraie base : tout vit en mémoire.

import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const MIGRATIONS = ['20261208000000_sources_separees.sql', '20261208010000_mondes_separes.sql'];
const { db, lu, id } = await bancSupabase({ avant: MIGRATIONS[0] });

const NB_PROFILS = 400;
const NB_SUIVIS = 80;
const NB_RESTOS = 3000;
const NB_MOMENTS = 20000;

// Un tirage toujours le même.
let graine = 42;
const hasard = () => ((graine = (graine * 1103515245 + 12345) % 2 ** 31) / 2 ** 31);

const MOI = id(1);
const profils = Array.from({ length: NB_PROFILS }, (_, i) => id(i + 1));
await db.exec('begin');
for (const [i, uid] of profils.entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `e${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo, est_prive) values ($1, $2, $3)
     on conflict (id) do update set pseudo = $2, est_prive = $3`,
    [uid, `compte${i}`, i % 5 === 0],
  );
}
for (let i = 1; i <= NB_SUIVIS; i++) {
  await db.query(
    `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`,
    [MOI, profils[i]],
  );
}
const restos = [];
for (let i = 0; i < NB_RESTOS; i++) {
  const r = await db.query(
    `insert into public.restaurants (nom, ville, latitude, longitude, nom_recherche, fsq_place_id, cree_par)
     values ($1, 'Liège', $2, $3, $1, $4, $5) returning id`,
    [`resto ${i}`, 50.4 + hasard() * 0.5, 5.3 + hasard() * 0.6, i % 10 === 0 ? null : `fsq-${i}`, MOI],
  );
  restos.push(r.rows[0].id);
}
const visibilites = ['tout_le_monde', 'tout_le_monde', 'tout_le_monde', 'sauf', 'seulement'];
for (let i = 0; i < NB_MOMENTS; i++) {
  const auteur = profils[Math.floor(hasard() * NB_PROFILS)];
  const visibilite = visibilites[Math.floor(hasard() * visibilites.length)];
  const r = await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, date_visite)
     values ($1, $2, 'publie', $3, date '2026-01-01' - $4::int) returning id`,
    [auteur, restos[Math.floor(hasard() * NB_RESTOS)], visibilite, Math.floor(hasard() * 700)],
  );
  if (visibilite === 'seulement') {
    await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [
      r.rows[0].id,
      profils[Math.floor(hasard() * NB_PROFILS)],
    ]);
  }
}
await db.exec('commit');
await db.exec('analyze');
console.log(`${NB_PROFILS} comptes, ${NB_RESTOS} restaurants, ${NB_MOMENTS} moments.`);

const LECTURES = {
  'fil_du_reseau(50)': 'select count(*) from public.fil_du_reseau(50)',
  'lieux_carte (Liège)': 'select count(*) from public.lieux_carte(50.55, 5.45, 50.7, 5.7)',
  'lieux_reseau_etendu': 'select count(*) from public.lieux_reseau_etendu(50.4, 5.3, 50.9, 5.9)',
  'compteurs_profil': `select * from public.compteurs_profil('${profils[3]}')`,
  'moments d’un profil': `select count(*) from public.souvenirs where auteur_id = '${profils[3]}'`,
  'restaurants (toute la table)': 'select count(*) from public.restaurants',
  'moments (toute la table)': 'select count(*) from public.souvenirs',
};

async function mesurer() {
  const resultats = {};
  for (const [nom, sql] of Object.entries(LECTURES)) {
    const temps = [];
    let lignes;
    for (let i = 0; i < 5; i++) {
      const debut = performance.now();
      const r = await lu(MOI, sql);
      temps.push(performance.now() - debut);
      if (!r.ok) throw new Error(`${nom} : ${r.code} ${r.message}`);
      lignes = JSON.stringify(r.rows[0]);
    }
    temps.sort((a, b) => a - b);
    resultats[nom] = { ms: temps[2], lignes };
  }
  return resultats;
}

const racine = join(dirname(fileURLToPath(import.meta.url)), '..');
const appliquer = async (migration) => {
  await db.exec(readFileSync(join(racine, 'supabase', 'migrations', migration), 'utf8'));
  await db.exec('analyze');
};

const avant = await mesurer();
await appliquer(MIGRATIONS[0]);
const separes = await mesurer();
await appliquer(MIGRATIONS[1]);
const apres = await mesurer();
await db.query(`update public.annuaire_actif set source = 'google'`);
const google = await mesurer();

const col = (t, n) => String(t).padStart(n);
console.log(
  `\n${'lecture'.padEnd(30)}${col('avant', 9)}${col('séparés', 9)}${col('mondes', 9)}${col('Google', 9)}  (ms)`,
);
let pire = 0;
for (const nom of Object.keys(LECTURES)) {
  const [a, s, b, g] = [avant[nom].ms, separes[nom].ms, apres[nom].ms, google[nom].ms];
  pire = Math.max(pire, b / Math.max(a, 1));
  console.log(
    `${nom.padEnd(30)}${col(a.toFixed(0), 9)}${col(s.toFixed(0), 9)}${col(b.toFixed(0), 9)}${col(g.toFixed(0), 9)}`,
  );
  if (avant[nom].lignes !== apres[nom].lignes) {
    console.log(`  ⚠ résultat changé en Foursquare : ${avant[nom].lignes} → ${apres[nom].lignes}`);
  }
}
console.log(`\nLe pire rapport après/avant : ×${pire.toFixed(2)}`);
