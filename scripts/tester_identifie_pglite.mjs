// Test PGlite : une personne identifiée voit toujours le moment
// (migration 20261207020000_identifie_voit_toujours.sql). Quelle que soit
// l'audience, exclusion comprise, sur un profil privé qu'elle ne suit pas ;
// jamais à travers un blocage, jamais un brouillon. Et tous les allers-
// retours (taguer, retirer, se retirer, changer l'audience) restent
// cohérents : rien n'est recopié, le tag est lu à chaque fois.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_identifie_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, en, lu, test, reussit, refuse, id, bilan } = await bancSupabase();
const un = async (sql, params) => (await db.query(sql, params)).rows[0];

const AUTEUR = id(1);
const [LEA, TOM, INCONNU] = [2, 3, 4].map(id);
for (const [i, uid] of [AUTEUR, LEA, TOM, INCONNU].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `p${i}@test.fr`]);
  await db.query(`insert into public.profils (id, pseudo) values ($1, $2) on conflict do nothing`, [uid, `profil${i}`]);
}
// Léa et Tom suivent l'auteur ; l'inconnu, non. L'auteur est privé.
for (const s of [LEA, TOM]) {
  await db.query(`insert into public.abonnements (suiveur_id, suivi_id, statut) values ($1, $2, 'accepte')`, [s, AUTEUR]);
}
await db.query(`update public.profils set est_prive = true where id = $1`, [AUTEUR]);

const { id: RESTO } = await un(
  `insert into public.restaurants (nom, ville, cree_par) values ('Bibo', 'Liège', $1) returning id`,
  [AUTEUR],
);
// Chaque moment a sa photo : une photo partagée se verrait par un autre.
let numero = 0;
const moment = async (visibilite, audience = [], statut = 'publie') => {
  numero++;
  const { id: s } = await un(
    `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, photo_url)
     values ($1, $2, $3, $4, $5) returning id`,
    [AUTEUR, RESTO, statut, visibilite, `${AUTEUR}/photo-${numero}.jpg`],
  );
  for (const p of audience) {
    await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [s, p]);
  }
  return s;
};
const taguer = async (s, p) =>
  reussit(await lu(AUTEUR, `insert into public.souvenirs_amis_tagues (souvenir_id, profil_id) values ($1, $2)`, [s, p]));
const detaguer = async (s, p) =>
  reussit(await lu(AUTEUR, `delete from public.souvenirs_amis_tagues where souvenir_id = $1 and profil_id = $2`, [s, p]));
const voit = async (qui, s) =>
  (await lu(qui, `select public.peut_voir_souvenir($1) as v`, [s])).rows[0].v;
const litLeMoment = async (qui, s) =>
  (await lu(qui, `select count(*)::int as n from public.souvenirs where id = $1`, [s])).rows[0].n === 1;

await test('« Seulement Léa » : Tom identifié le voit ; son tag retiré, plus', async () => {
  const s = await moment('seulement', [LEA]);
  assert.equal(await voit(TOM, s), false);
  await taguer(s, TOM);
  assert.equal(await voit(TOM, s), true);
  assert.equal(await litLeMoment(TOM, s), true, 'la ligne elle-même, par la RLS');
  await detaguer(s, TOM);
  assert.equal(await voit(TOM, s), false);
  assert.equal(await voit(LEA, s), true);
});

await test('« Tout le monde sauf Tom » : identifié, Tom le voit quand même', async () => {
  const s = await moment('sauf', [TOM]);
  assert.equal(await voit(TOM, s), false);
  await taguer(s, TOM);
  assert.equal(await voit(TOM, s), true);
  await detaguer(s, TOM);
  assert.equal(await voit(TOM, s), false, 'l’exclusion revient avec le tag retiré');
});

await test('profil privé, quelqu’un qui ne le suit pas : identifié, il le voit', async () => {
  const s = await moment('tout_le_monde');
  assert.equal(await voit(INCONNU, s), false);
  await taguer(s, INCONNU);
  assert.equal(await voit(INCONNU, s), true);
});

await test('« Retirer mon tag » : il ne le voit plus (sauf s’il est dans l’audience)', async () => {
  const s = await moment('seulement', [LEA]);
  await taguer(s, TOM);
  await taguer(s, LEA);
  reussit(await lu(TOM, `delete from public.souvenirs_amis_tagues where souvenir_id = $1 and profil_id = $2`, [s, TOM]));
  assert.equal(await voit(TOM, s), false);
  reussit(await lu(LEA, `delete from public.souvenirs_amis_tagues where souvenir_id = $1 and profil_id = $2`, [s, LEA]));
  assert.equal(await voit(LEA, s), true, 'Léa reste dans « Seulement… »');
});

await test('des allers-retours d’audience et de tag, dans n’importe quel ordre', async () => {
  const s = await moment('seulement', [LEA]);
  await taguer(s, TOM);
  // L'auteur passe en « sauf Tom », Tom reste identifié : il voit.
  await db.query(`update public.souvenirs set visibilite = 'sauf' where id = $1`, [s]);
  await db.query(`delete from public.souvenirs_audience where souvenir_id = $1`, [s]);
  await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [s, TOM]);
  assert.equal(await voit(TOM, s), true);
  assert.equal(await voit(LEA, s), true);
  await detaguer(s, TOM);
  assert.equal(await voit(TOM, s), false);
  await taguer(s, TOM);
  assert.equal(await voit(TOM, s), true);
  // Retour à « Seulement Léa », Tom toujours identifié.
  await db.query(`update public.souvenirs set visibilite = 'seulement' where id = $1`, [s]);
  await db.query(`delete from public.souvenirs_audience where souvenir_id = $1`, [s]);
  await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [s, LEA]);
  assert.equal(await voit(TOM, s), true);
  assert.equal(await voit(INCONNU, s), false, 'personne d’autre n’en profite');
});

await test('jamais à travers un blocage', async () => {
  const s = await moment('seulement', [LEA]);
  await taguer(s, TOM);
  await db.query(`insert into public.blocages (bloqueur_id, bloque_id) values ($1, $2)`, [TOM, AUTEUR]);
  assert.equal(await voit(TOM, s), false);
  await db.query(`delete from public.blocages where bloqueur_id = $1`, [TOM]);
  assert.equal(await voit(TOM, s), true);
});

await test('jamais un brouillon', async () => {
  const s = await moment('tout_le_monde', [], 'brouillon');
  await taguer(s, TOM);
  assert.equal(await voit(TOM, s), false);
});

await test('sa photo aussi, comme les autres photos du moment', async () => {
  const s = await moment('seulement', [LEA]);
  // Comme sur la vraie base : la lecture passe par la policy.
  await db.query(`grant select on storage.objects to authenticated`);
  await db.query(
    `insert into storage.objects (bucket_id, name) values ('souvenirs', $1)`,
    [`${AUTEUR}/photo-${numero}.jpg`],
  );
  const photo = async (qui) => {
    const r = await lu(qui, `select count(*)::int as n from storage.objects where bucket_id = 'souvenirs' and name = $1`, [
      `${AUTEUR}/photo-${numero}.jpg`,
    ]);
    assert.ok(r.ok, r.message);
    return r.rows[0].n;
  };
  assert.equal(await photo(INCONNU), 0);
  await taguer(s, INCONNU);
  assert.equal(await photo(INCONNU), 1);
});

await test('dans son Fil, même sans suivre l’auteur ; plus après le tag retiré', async () => {
  const s = await moment('seulement', [LEA]);
  const dansLeFil = async (qui) =>
    (await lu(qui, `select count(*)::int as n from public.fil_du_reseau(200) where id = $1`, [s])).rows[0].n === 1;
  assert.equal(await dansLeFil(INCONNU), false);
  await taguer(s, INCONNU);
  assert.equal(await dansLeFil(INCONNU), true);
  await detaguer(s, INCONNU);
  assert.equal(await dansLeFil(INCONNU), false);
  // Tom suit l'auteur mais n'est pas dans « Seulement Léa » : seul son tag compte.
  assert.equal(await dansLeFil(TOM), false);
  await taguer(s, TOM);
  assert.equal(await dansLeFil(TOM), true);
});

await test('toujours fermée sans compte, et security definer', async () => {
  refuse(await en('anon', null, `select public.peut_voir_souvenir(gen_random_uuid())`), '42501');
  const f = await un(`select prosecdef from pg_proc where proname = 'peut_voir_souvenir'`);
  assert.equal(f.prosecdef, true);
});

bilan();
