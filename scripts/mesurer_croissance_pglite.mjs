// Que deviennent les requêtes de l'app quand Tabl grandit ? La même
// personne, avec les mêmes 80 abonnements, dans une app de 300 comptes
// puis dans une app 20 fois plus grande : une requête saine met le même
// temps, une requête qui parcourt toute la base ralentit d'autant.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/mesurer_croissance_pglite.mjs                 # la base d'aujourd'hui
//   node scripts/mesurer_croissance_pglite.mjs 20261217020000  # avant cette migration
//
// Les durées sont celles de PGlite (plus lent qu'un vrai serveur) : c'est
// leur rapport qui compte. Ne touche jamais à la vraie base.

import { bancSupabase } from './faux_supabase_pglite.mjs';

const avant = process.argv[2];
const { db, lu } = await bancSupabase(avant ? { avant } : {});
const MOI = '10000000-0000-0000-0000-000000000001';
const FOIS = 20;

// Des groupes de 300 personnes, chacun dans sa ville, qui se suivent entre
// elles (27 % chacun), 60 moments par personne, 10 restaurants par personne.
// Le vrai stockage a cet index ; sans lui, l'essai mesurerait son absence.
await db.exec(`create index if not exists objets_nom on storage.objects (bucket_id, name)`);
await db.exec(`grant select on storage.objects to authenticated`);
// Sinon une lecture reprend là où la précédente s'est arrêtée, et les
// mêmes photos redemandées paraissent gratuites.
await db.exec(`set synchronize_seqscans = off`);

async function ajouterGroupes(de, a) {
  const pers = (g, i) => `('1' || lpad((${g})::text, 7, '0') || '-0000-0000-0000-' || lpad((${i})::text, 12, '0'))::uuid`;
  const resto = (g, i) => `('2' || lpad((${g})::text, 7, '0') || '-0000-0000-0000-' || lpad((${i})::text, 12, '0'))::uuid`;
  const moment = (g, i) => `('3' || lpad((${g})::text, 7, '0') || '-0000-0000-0000-' || lpad((${i})::text, 12, '0'))::uuid`;
  const G = `generate_series(${de}, ${a}) g`;
  await db.exec(`
    insert into auth.users (id, email) select ${pers('g', 'i')}, g || '-' || i || '@test.fr' from ${G}, generate_series(1, 300) i;
    insert into public.profils (id, pseudo, est_prive)
      select ${pers('g', 'i')}, 'p' || g || '_' || i, i % 3 = 0 from ${G}, generate_series(1, 300) i
      on conflict (id) do update set pseudo = excluded.pseudo, est_prive = excluded.est_prive;
    insert into public.abonnements (suiveur_id, suivi_id, statut)
      select ${pers('g', 'i')}, ${pers('g', 'j')}, 'accepte'
      from ${G}, generate_series(1, 300) i, generate_series(1, 300) j
      where i <> j and (i * 7 + j * 13) % 100 < 27;
    insert into public.restaurants (id, nom, ville, latitude, longitude, cree_par, categories)
      select ${resto('g', 'i')}, 'Resto ' || i, 'Ville ' || g, 50.6 - g + (i % 100) / 1000.0, 5.5 + (i % 97) / 1000.0,
             ${pers('g', '1 + i % 300')}, array['Italien']
      from ${G}, generate_series(1, 3000) i;
    insert into public.souvenirs (id, photo_url, auteur_id, restaurant_id, statut, visibilite, emotion, date_visite, cree_le)
      select ${moment('g', 'n')}, ${pers('g', '1 + n % 300')} || '/' || g || '-' || n || '.jpg', ${pers('g', '1 + n % 300')}, ${resto('g', '1 + (n * 37) % 3000')}, 'publie',
             case when n % 10 = 0 then 'seulement' else 'tout_le_monde' end,
             (array['😍', '🙂'])[1 + n % 2], date '2026-01-01' + n % 300, timestamptz '2026-01-01' + n % 400000 * interval '1 minute'
      from ${G}, generate_series(1, 18000) n;
    insert into storage.objects (bucket_id, name)
      select 'souvenirs', ${pers('g', '1 + n % 300')} || '/' || g || '-' || n || '.jpg' from ${G}, generate_series(1, 18000) n;
    insert into public.souvenirs_audience (souvenir_id, profil_id)
      select ${moment('g', 'n')}, ${pers('g', '1 + (n * k * 7) % 300')} from ${G}, generate_series(10, 18000, 10) n, generate_series(1, 3) k
      on conflict do nothing;
    insert into public.reactions (souvenir_id, profil_id, cree_le)
      select ${moment('g', 'n')}, ${pers('g', '1 + (n * k * 11) % 300')}, timestamptz '2026-06-01' + n * interval '1 minute'
      from ${G}, generate_series(1, 18000) n, generate_series(1, 4) k
      on conflict do nothing;
    insert into public.commentaires (souvenir_id, auteur_id, texte)
      select ${moment('g', 'n')}, ${pers('g', '1 + (n * 17) % 300')}, 'Miam' from ${G}, generate_series(1, 18000, 7) n;
    insert into public.souvenirs_amis_tagues (souvenir_id, profil_id)
      select ${moment('g', 'n')}, ${pers('g', '1 + (n * 19) % 300')} from ${G}, generate_series(1, 18000, 5) n
      on conflict do nothing;
    insert into public.restaurants_sauvegardes (restaurant_id, profil_id)
      select ${resto('g', 'i * 9')}, ${pers('g', 'i')} from ${G}, generate_series(1, 300) i;
    update public.profils set notifications_vues_le = '2026-12-01';
  `);
  // Les moments de mon groupe sont les derniers écrits, comme en vrai : une
  // lecture qui parcourt toute la table les trouve à la fin.
  await db.exec(`update public.souvenirs set legende = null where id::text like '30000000-%'`);
  await db.exec('vacuum analyze');
}

const MONDE = '-90, -180, 90, 180';
const R = '20000000-0000-0000-0000-000000000260'; // PROCHE y est allé
const PROCHE = '10000000-0000-0000-0000-000000000008';
const REQUETES = {
  'carte, Amis': `select * from public.lieux_carte(${MONDE}, p_limite => 5000)`,
  'carte, Moi': `select * from public.lieux_carte(${MONDE}, p_limite => 5000, p_mode => 'moi')`,
  'carte, envies': `select * from public.lieux_carte(${MONDE}, p_limite => 5000, p_mode => 'envies')`,
  'carte, une personne': `select * from public.lieux_carte(${MONDE}, p_limite => 5000, p_personne => '${PROCHE}')`,
  'carte, réseau étendu': `select * from public.lieux_reseau_etendu(${MONDE}, null, 150)`,
  'cloche': avant && avant <= '20261217020000' ? `select * from public.mes_notifications(10)` : `select public.nombre_de_nouveautes(array['reaction', 'commentaire', 'nouvel_abonne'])`,
  'notifications': `select * from public.mes_notifications()`,
  'Fil': `select * from public.fil_du_reseau(50)`,
  // Signer des photos : la policy du stockage vérifie chacune.
  'Fil, ses photos': `select name from storage.objects where bucket_id = 'souvenirs' and name = any (array(select photo_url from public.fil_du_reseau(50)))`,
  'suggestions': `select * from public.suggestions_amis()`,
  'profil, moments': `select * from public.souvenirs where statut = 'publie' and auteur_id = '${PROCHE}' order by cree_le desc limit 50`,
  'profil, compteurs': `select * from public.compteurs_profil('${PROCHE}')`,
  'profil, tags': `select * from public.moments_ou_tague('${MOI}')`,
  'badges': `select * from public.restaurants_de_mes_abonnements()`,
  'fiche, moments': `select * from public.souvenirs where statut = 'publie' and restaurant_id = '${R}' and (auteur_id in (select suivi_id from public.abonnements where suiveur_id = '${MOI}') or visibilite = 'seulement') order by cree_le desc limit 1000`,
  'fiche, classement': `select * from public.classement_restaurant('${R}')`,
  'fiche, découverte': `select * from public.decouverte_restaurant('${R}')`,
  'fiche, réseau étendu': `select * from public.moments_reseau_etendu('${R}')`,
  'liste, adresses': `select * from public.adresses_de_liste('${MOI}', array(select restaurant_id from public.souvenirs where auteur_id = '${MOI}'))`,
  'abonnés, abonnements': `select * from public.abonnements a where statut = 'accepte' and (suiveur_id = '${MOI}' or suivi_id = '${MOI}')`,
  'chercher un lieu': `select * from public.rechercher_lieux('resto 12', 50.64, 5.57)`,
  'chercher une personne': `select id, pseudo from public.profils where pseudo ilike '%_12%' limit 20`,
  'où et quand, la carte': `select * from public.lieux_zone(50.6, 5.5, 50.7, 5.6, 13)`,
  'lieux proches': `select * from public.lieux_proches(50.64, 5.57)`,
};

async function mesurer() {
  const durees = {};
  for (const [nom, sql] of Object.entries(REQUETES)) {
    const t = [];
    let n = 0;
    for (let i = 0; i < 4; i++) {
      const debut = performance.now();
      const r = await lu(MOI, sql);
      t.push(performance.now() - debut);
      if (!r.ok) throw new Error(`${nom} : ${r.message}`);
      n = r.rows.length;
    }
    durees[nom] = { ms: t.sort((a, b) => a - b)[1], n };
  }
  return durees;
}

await ajouterGroupes(0, 0);
const petite = await mesurer();
await ajouterGroupes(1, FOIS - 1);
const grande = await mesurer();
console.log(`\n${''.padEnd(26)}${'300 comptes'.padStart(13)}${`${300 * FOIS} comptes`.padStart(15)}   lignes`);
for (const nom of Object.keys(REQUETES)) {
  const [p, g] = [petite[nom], grande[nom]];
  const signe = g.ms > 3 * p.ms && g.ms > 15 ? `  ← grandit avec l'app (× ${Math.round(g.ms / p.ms)})` : '';
  console.log(`${nom.padEnd(26)}${`${p.ms.toFixed(0)} ms`.padStart(13)}${`${g.ms.toFixed(0)} ms`.padStart(15)}   ${p.n}/${g.n}${signe}`);
}
