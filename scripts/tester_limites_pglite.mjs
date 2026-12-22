// Test PGlite des limites d'écriture (migrations 20261125000000_limites_ecriture.sql
// et 20261218000000_limites_completes.sql) :
// au-delà d'un nombre de lignes récentes, l'insertion est refusée ; un
// envoi groupé ne passe pas dessous ; une date inventée est refusée ;
// le temps rend la main ; les autres comptes ne sont pas touchés.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_limites_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, refuse, reussit, id, bilan } = await bancSupabase();

// ------------------------------------------------------------
//  Données (créées en superutilisateur, donc hors limites)
// ------------------------------------------------------------
const MOI = id(1);
const AUTRE = id(2);
const AMIE = id(3); // suivie par MOI, reçoit ses demandes d'avis
// Des comptes publics à suivre.
const comptes = Array.from({ length: 60 }, (_, i) => id(1000 + i));

for (const [uid, pseudo] of [
  [MOI, 'moi'],
  [AUTRE, 'autre'],
  [AMIE, 'amie'],
  ...comptes.map((c, i) => [c, `compte${i}`]),
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}
// Un profil est privé par défaut : les comptes à suivre sont publics.
await db.query(`update public.profils set est_prive = false where id = any($1)`, [comptes]);
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`,
  [MOI, AMIE],
);
const RESTO = (
  await db.query(
    `insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`,
    [AMIE],
  )
).rows[0].id;

/** [n] moments publics de [auteur], créés hors limites. */
async function moments(auteur, n) {
  const r = await db.query(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite)
     select $1, $2, 'publie', 'tout_le_monde' from generate_series(1, $3::int)
     returning id`,
    [auteur, RESTO, n],
  );
  return r.rows.map((l) => l.id);
}
const [monMoment] = await moments(MOI, 1);
const [sonMoment] = await moments(AUTRE, 1);

/** Vieillit les lignes de [table] écrites par [uid] (colonne [qui]). */
const vieillir = (table, qui, uid, intervalle) =>
  db.query(
    `update public.${table} set cree_le = cree_le - interval '${intervalle}' where ${qui} = $1`,
    [uid],
  );

/** Écrit [n] fois, chaque fois dans sa propre requête ; rend le dernier essai. */
async function nFois(n, uid, sql, params = (i) => []) {
  let r;
  for (let i = 0; i < n; i++) {
    r = await lu(uid, sql, params(i));
    reussit(r);
  }
  return r;
}

const commenter = `insert into public.commentaires (souvenir_id, auteur_id, texte) values ($1, $2, 'Miam')`;

// ------------------------------------------------------------
//  Tests
// ------------------------------------------------------------
console.log('\nCommentaires (30 par 10 minutes)');

await test('30 commentaires passent, le 31ᵉ est refusé', async () => {
  await nFois(30, MOI, commenter, () => [monMoment, MOI]);
  refuse(await lu(MOI, commenter, [monMoment, MOI]), '42501');
});

await test("un autre compte n'est pas touché", async () => {
  reussit(await lu(AUTRE, commenter, [sonMoment, AUTRE]));
});

await test('dix minutes plus tard, ça repasse', async () => {
  await vieillir('commentaires', 'auteur_id', MOI, '11 minutes');
  reussit(await lu(MOI, commenter, [monMoment, MOI]));
});

await test("un envoi groupé ne passe pas sous la limite", async () => {
  const [autreMoment] = await moments(AUTRE, 1);
  const groupe = (n) =>
    lu(
      AUTRE,
      `insert into public.commentaires (souvenir_id, auteur_id, texte)
       select $1, $2, 'Miam' from generate_series(1, ${n})`,
      [autreMoment, AUTRE],
    );
  refuse(await groupe(40), '42501');
  const { rows } = await db.query(
    `select count(*)::int as n from public.commentaires where souvenir_id = $1`,
    [autreMoment],
  );
  assert.equal(rows[0].n, 0, 'rien du lot refusé ne reste');
  reussit(await groupe(10));
});

await test('une date inventée est refusée (ancienne ou future)', async () => {
  for (const date of ["now() - interval '1 hour'", "now() + interval '1 hour'"]) {
    refuse(
      await lu(
        AUTRE,
        `insert into public.commentaires (souvenir_id, auteur_id, texte, cree_le)
         values ($1, $2, 'Miam', ${date})`,
        [sonMoment, AUTRE],
      ),
      '42501',
    );
  }
});

console.log("\nJ'aime (120 par 10 minutes)");

await test('120 j’aime passent, le 121ᵉ est refusé', async () => {
  const cibles = await moments(AMIE, 121);
  const aimer = `insert into public.reactions (souvenir_id, profil_id) values ($1, $2)`;
  await nFois(120, MOI, aimer, (i) => [cibles[i], MOI]);
  refuse(await lu(MOI, aimer, [cibles[120], MOI]), '42501');
});

await test('120 j’aime sur des commentaires, pas un de plus', async () => {
  const { rows } = await db.query(
    `insert into public.commentaires (souvenir_id, auteur_id, texte)
     select $1, $2, 'Hors limite' from generate_series(1, 121) returning id`,
    [monMoment, AMIE],
  );
  const aimer = `insert into public.commentaires_reactions (commentaire_id, profil_id) values ($1, $2)`;
  await nFois(120, MOI, aimer, (i) => [rows[i].id, MOI]);
  refuse(await lu(MOI, aimer, [rows[120].id, MOI]), '42501');
});

console.log('\nAbonnements, demandes d’avis, lieux, moments (par heure)');

await test('50 abonnements passent, le 51ᵉ est refusé', async () => {
  const suivre = `insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`;
  await nFois(50, AUTRE, suivre, (i) => [AUTRE, comptes[i]]);
  refuse(await lu(AUTRE, suivre, [AUTRE, comptes[50]]), '42501');
});

await test('30 demandes d’avis passent, la 31ᵉ est refusée', async () => {
  const demander = `insert into public.demandes_avis (demandeur_id, destinataire_id, restaurant_id, message)
                    values ($1, $2, $3, 'On y va ?')`;
  await nFois(30, MOI, demander, () => [MOI, AMIE, RESTO]);
  refuse(await lu(MOI, demander, [MOI, AMIE, RESTO]), '42501');
});

await test('20 lieux créés passent, le 21ᵉ est refusé', async () => {
  const creer = `insert into public.restaurants (nom, ville, cree_par) values ($1, 'Liège', $2)`;
  await nFois(20, MOI, creer, (i) => [`Lieu ${i}`, MOI]);
  refuse(await lu(MOI, creer, ['Lieu de trop', MOI]), '42501');
});

await test('100 moments passent, le 101ᵉ est refusé', async () => {
  const publier = `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite)
                   values ($1, $2, 'publie', 'tout_le_monde')`;
  // MOI a déjà un moment, créé hors limites mais compté.
  await nFois(99, MOI, publier, () => [MOI, RESTO]);
  refuse(await lu(MOI, publier, [MOI, RESTO]), '42501');
});

console.log("\nMessages à l'équipe (5 par heure, 20 par jour)");

await test('5 par heure, puis 20 sur la journée', async () => {
  const ecrire = `insert into public.retours (auteur_id, type, texte) values ($1, 'bug', 'Ça plante')`;
  await nFois(5, AUTRE, ecrire, () => [AUTRE]);
  refuse(await lu(AUTRE, ecrire, [AUTRE]), '42501');
  for (let heure = 0; heure < 3; heure++) {
    await vieillir('retours', 'auteur_id', AUTRE, '61 minutes');
    await nFois(5, AUTRE, ecrire, () => [AUTRE]);
  }
  await vieillir('retours', 'auteur_id', AUTRE, '61 minutes');
  refuse(await lu(AUTRE, ecrire, [AUTRE]), '42501');
});

console.log('\nFichiers (200 par heure, 600 par jour)');

await db.query(`grant select, insert on storage.objects to authenticated`);
const deposer = (uid, n) =>
  lu(uid, `insert into storage.objects (bucket_id, name) values ('souvenirs', $1)`, [
    `${uid}/photo-${n}.jpg`,
  ]);

await test('200 photos passent, la 201ᵉ est refusée', async () => {
  for (let n = 0; n < 200; n++) reussit(await deposer(MOI, n));
  refuse(await deposer(MOI, 200), '42501');
  reussit(await deposer(AUTRE, 0));
});

await test('600 sur la journée, même étalées', async () => {
  await db.query(
    `update storage.objects set created_at = created_at - interval '61 minutes' where name like $1`,
    [`${MOI}/%`],
  );
  for (let n = 200; n < 400; n++) reussit(await deposer(MOI, n));
  await db.query(
    `update storage.objects set created_at = created_at - interval '61 minutes' where name like $1`,
    [`${MOI}/%`],
  );
  for (let n = 400; n < 600; n++) reussit(await deposer(MOI, n));
  await db.query(
    `update storage.objects set created_at = created_at - interval '61 minutes' where name like $1`,
    [`${MOI}/%`],
  );
  refuse(await deposer(MOI, 600), '42501');
});

await test('photos de profil : JPEG de 2 Mo au plus', async () => {
  const { rows } = await db.query(
    `select file_size_limit, allowed_mime_types from storage.buckets where id = 'avatars'`,
  );
  assert.equal(Number(rows[0].file_size_limit), 2097152);
  assert.deepEqual(rows[0].allowed_mime_types, ['image/jpeg']);
});

await test('sans compte, la fonction de comptage est fermée', async () => {
  refuse(await en('anon', null, `select public.ecriture_permise('commentaires')`), '42501');
});

// ------------------------------------------------------------
//  Migration 20261218000000_limites_completes.sql
// ------------------------------------------------------------
// Des comptes neufs : ceux du haut ont déjà beaucoup écrit.
const LEA = id(11);
const TOM = id(12);
const invites = Array.from({ length: 205 }, (_, i) => id(2000 + i));
for (const [uid, pseudo] of [
  [LEA, 'lea'],
  [TOM, 'tom'],
  ...invites.map((c, i) => [c, `invite${i}`]),
]) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `${pseudo}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, pseudo]);
}
const compter = async (sql, params = []) => (await db.query(sql, params)).rows[0].n;

console.log('\nListes (100 par jour)');

const creerListe = `insert into public.listes (auteur_id, nom) values ($1, $2)`;

await test('100 listes passent, la 101ᵉ est refusée', async () => {
  await nFois(100, LEA, creerListe, (i) => [LEA, `Liste ${i}`]);
  refuse(await lu(LEA, creerListe, [LEA, 'De trop']), '42501');
  reussit(await lu(TOM, creerListe, [TOM, 'La mienne']));
});

await test('5 000 listes en une requête : refusé, rien ne reste', async () => {
  refuse(
    await lu(
      TOM,
      `insert into public.listes (auteur_id, nom)
       select $1, 'Liste ' || n from generate_series(1, 5000) n`,
      [TOM],
    ),
    '42501',
  );
  assert.equal(await compter(`select count(*)::int as n from public.listes where auteur_id = $1`, [TOM]), 1);
});

await test('le lendemain, ça repasse ; une date inventée est refusée', async () => {
  await vieillir('listes', 'auteur_id', LEA, '25 hours');
  reussit(await lu(LEA, creerListe, [LEA, 'Demain']));
  refuse(
    await lu(
      LEA,
      `insert into public.listes (auteur_id, nom, cree_le) values ($1, 'Hier', now() - interval '2 days')`,
      [LEA],
    ),
    '42501',
  );
});

console.log('\nTables (50 par jour) et invitations (200 par jour)');

const creerTable = `insert into public.tables (nom, cree_par) values ($1, $2)`;
const sInscrire = `insert into public.membres_table (table_id, profil_id, statut, est_admin)
                   values ($1, $2, 'active', true)`;
const inviter = `insert into public.membres_table (table_id, profil_id, statut, est_admin)
                 values ($1, $2, 'en_attente', false)`;
/** Une Table de [uid], créée comme l'app : la Table, puis son créateur. */
async function tableDe(uid, nom) {
  reussit(await lu(uid, creerTable, [nom, uid]));
  const { rows } = await db.query(`select id from public.tables where cree_par = $1 and nom = $2`, [uid, nom]);
  reussit(await lu(uid, sInscrire, [rows[0].id, uid]));
  return rows[0].id;
}

await test('50 Tables passent, la 51ᵉ est refusée', async () => {
  await nFois(50, TOM, creerTable, (i) => [`Table ${i}`, TOM]);
  refuse(await lu(TOM, creerTable, ['De trop', TOM]), '42501');
  await vieillir('tables', 'cree_par', TOM, '25 hours');
  reussit(await lu(TOM, creerTable, ['Demain', TOM]));
  refuse(
    await lu(TOM, `insert into public.tables (nom, cree_par, cree_le) values ('Hier', $1, now() - interval '2 days')`, [TOM]),
    '42501',
  );
});

const tableLea = await tableDe(LEA, 'Les copains');
const tableLea2 = await tableDe(LEA, 'La famille');

await test('200 invitations passent (deux Tables réunies), la 201ᵉ est refusée', async () => {
  // Un envoi groupé, comme à la création d'une Table.
  reussit(
    await lu(
      LEA,
      `insert into public.membres_table (table_id, profil_id, statut, est_admin)
       select $1, p, 'en_attente', false from unnest($2::uuid[]) p`,
      [tableLea, invites.slice(0, 150)],
    ),
  );
  await nFois(50, LEA, inviter, (i) => [tableLea2, invites[150 + i]]);
  refuse(await lu(LEA, inviter, [tableLea2, invites[200]]), '42501');
  refuse(await lu(LEA, inviter, [tableLea, invites[200]]), '42501');
});

await test('au plafond, créer une Table et s’y inscrire reste possible', async () => {
  const autre = await tableDe(LEA, 'Une de plus');
  refuse(await lu(LEA, inviter, [autre, invites[201]]), '42501');
});

await test('quitter ses Tables ne remet pas le compte à zéro', async () => {
  reussit(await lu(LEA, `update public.membres_table set statut = 'parti' where profil_id = $1 and table_id = $2`, [LEA, tableLea]));
  const neuve = await tableDe(LEA, 'Encore une');
  refuse(await lu(LEA, inviter, [neuve, invites[202]]), '42501');
});

await test('un autre compte invite, et le lendemain ça repasse', async () => {
  const tableMoi = await tableDe(MOI, 'Chez moi');
  reussit(await lu(MOI, inviter, [tableMoi, invites[0]]));
  await db.query(
    `update public.membres_table set rejoint_le = rejoint_le - interval '25 hours' where table_id in ($1, $2)`,
    [tableLea, tableLea2],
  );
  reussit(await lu(LEA, inviter, [tableLea2, invites[203]]));
  refuse(
    await lu(
      LEA,
      `insert into public.membres_table (table_id, profil_id, statut, est_admin, rejoint_le)
       values ($1, $2, 'en_attente', false, now() - interval '2 days')`,
      [tableLea2, invites[204]],
    ),
    '42501',
  );
});

console.log('\nRestaurants proposés à une Table (100 par jour), discussion (60 par 10 minutes)');

// Annulées : une seule proposition active par restaurant et par Table.
const proposer = `insert into public.table_propositions (table_id, restaurant_id, cree_par, etat)
                  values ($1, $2, $3, 'cancelled')`;

await test('100 propositions passent, la 101ᵉ est refusée', async () => {
  await nFois(100, LEA, proposer, () => [tableLea2, RESTO, LEA]);
  refuse(await lu(LEA, proposer, [tableLea2, RESTO, LEA]), '42501');
  await vieillir('table_propositions', 'cree_par', LEA, '25 hours');
  reussit(await lu(LEA, proposer, [tableLea2, RESTO, LEA]));
});

await test('60 messages passent, le 61ᵉ est refusé', async () => {
  const { rows } = await db.query(
    `insert into public.table_propositions (table_id, restaurant_id, cree_par) values ($1, $2, $3) returning id`,
    [tableLea2, RESTO, LEA],
  );
  const ecrire = `insert into public.messages_organisation (proposition_id, auteur_id, contenu) values ($1, $2, 'On y va ?')`;
  await nFois(60, LEA, ecrire, () => [rows[0].id, LEA]);
  refuse(await lu(LEA, ecrire, [rows[0].id, LEA]), '42501');
  await vieillir('messages_organisation', 'auteur_id', LEA, '11 minutes');
  reussit(await lu(LEA, ecrire, [rows[0].id, LEA]));
  refuse(
    await lu(
      LEA,
      `insert into public.messages_organisation (proposition_id, auteur_id, contenu, cree_le)
       values ($1, $2, 'Hier', now() - interval '1 hour')`,
      [rows[0].id, LEA],
    ),
    '42501',
  );
});

console.log('\nInstants (60 par heure), empreintes (60 par moment)');

const [momentLea, autreMomentLea] = await moments(LEA, 2);

await test('60 Instants passent, le 61ᵉ est refusé', async () => {
  const poster = `insert into public.instants (parent_experience_id, owner_user_id, media_type, media_url, expire_socialement_le)
                  values ($1, $2, 'photo', $3, now() + interval '1 day')`;
  await nFois(60, LEA, poster, (i) => [momentLea, LEA, `${LEA}/${i}.jpg`]);
  refuse(await lu(LEA, poster, [momentLea, LEA, `${LEA}/trop.jpg`]), '42501');
  await vieillir('instants', 'owner_user_id', LEA, '61 minutes');
  reussit(await lu(LEA, poster, [momentLea, LEA, `${LEA}/apres.jpg`]));
});

await test('60 empreintes par moment, pas une de plus, même en un envoi', async () => {
  const garder = (moment, de, a) =>
    lu(
      LEA,
      `insert into public.souvenirs_empreintes (souvenir_id, empreinte)
       select $1, 'empreinte-' || n from generate_series(${de}, ${a}) n`,
      [moment],
    );
  // Comme l'app : les 10 photos d'un moment d'un coup.
  reussit(await garder(momentLea, 1, 10));
  reussit(await garder(momentLea, 11, 60));
  refuse(await garder(momentLea, 61, 61), '42501');
  refuse(await garder(autreMomentLea, 1, 5000), '42501');
  assert.equal(
    await compter(`select count(*)::int as n from public.souvenirs_empreintes where souvenir_id = $1`, [autreMomentLea]),
    0,
  );
  reussit(await garder(autreMomentLea, 1, 10));
});

console.log('\nTéléphones (20 nouveaux par jour)');

await test('20 téléphones gardés, le 21ᵉ ignoré sans erreur', async () => {
  const enregistrer = `select public.enregistrer_appareil($1, 'ios', $2)`;
  const jeton = (n) => `jeton-de-telephone-${String(n).padStart(4, '0')}`;
  const mesAppareils = () => compter(`select count(*)::int as n from public.appareils where profil_id = $1`, [LEA]);
  await nFois(20, LEA, enregistrer, (i) => [jeton(i), 'fr']);
  assert.equal(await mesAppareils(), 20);
  reussit(await lu(LEA, enregistrer, [jeton(20), 'fr']));
  assert.equal(await mesAppareils(), 20, 'le 21ᵉ n’est pas gardé');
  // Un téléphone déjà connu se met toujours à jour, et change de main.
  reussit(await lu(LEA, enregistrer, [jeton(0), 'nl']));
  assert.equal(await compter(`select langue as n from public.appareils where jeton = $1`, [jeton(0)]), 'nl');
  reussit(await lu(TOM, enregistrer, [jeton(1), 'fr']));
  assert.equal(await compter(`select profil_id as n from public.appareils where jeton = $1`, [jeton(1)]), TOM);
  // Une app d'avant la traduction : deux valeurs.
  reussit(await lu(TOM, `select public.enregistrer_appareil($1, 'ios')`, [jeton(30)]));
  await db.query(`update public.appareils set cree_le = cree_le - interval '25 hours' where profil_id = $1`, [LEA]);
  reussit(await lu(LEA, enregistrer, [jeton(20), 'fr']));
  assert.equal(await mesAppareils(), 20, '19 d’hier, 1 d’aujourd’hui');
});

console.log('\nOctets déposés (500 Mo par jour), taille d’un fichier');

// Le vrai stockage écrit la taille de chaque fichier reçu dans
// `metadata` ; le faux n'a pas cette colonne.
await db.query(`alter table storage.objects add column metadata jsonb`);
const Mo = 1024 * 1024;
const dejaDepose = (uid, n, octets, age = '0 minutes') =>
  db.query(
    `insert into storage.objects (bucket_id, name, metadata, created_at)
     values ('instants', $1, jsonb_build_object('size', $2::bigint), now() - interval '${age}')`,
    [`${uid}/video-${n}.mp4`, octets],
  );

await test('sous 500 Mo le dépôt passe, à 500 Mo il est refusé', async () => {
  for (let n = 0; n < 24; n++) await dejaDepose(LEA, n, 20 * Mo); // 480 Mo
  reussit(await deposer(LEA, 'a'));
  await dejaDepose(LEA, 24, 20 * Mo); // 500 Mo
  refuse(await deposer(LEA, 'b'), '42501');
  reussit(await deposer(TOM, 'a'));
});

await test('les octets d’hier ne comptent plus ; un fichier sans taille compte pour zéro', async () => {
  await db.query(
    `update storage.objects set created_at = created_at - interval '25 hours' where name like $1`,
    [`${LEA}/video-%`],
  );
  reussit(await deposer(LEA, 'c'));
  reussit(await deposer(LEA, 'd'));
});

await test('chaque bucket garde sa taille de fichier', async () => {
  const { rows } = await db.query(`select id, file_size_limit::int as taille from storage.buckets order by id`);
  const tailles = Object.fromEntries(rows.map((b) => [b.id, b.taille]));
  assert.equal(tailles.souvenirs, 10 * Mo);
  assert.equal(tailles.instants, 20 * Mo);
  assert.equal(tailles.retours, 5 * Mo);
  assert.equal(tailles.couvertures, 5 * Mo);
  assert.equal(tailles.avatars, 2 * Mo);
});

await test('sans compte, les fonctions de comptage sont fermées', async () => {
  refuse(await en('anon', null, `select public.place_pour_une_empreinte($1)`, [momentLea]), '42501');
  refuse(await en('anon', null, `select public.enregistrer_appareil('jeton-de-telephone-anon', 'ios')`), '42501');
});

bilan();
