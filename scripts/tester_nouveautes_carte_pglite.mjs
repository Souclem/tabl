// Test PGlite de « NEW » sur la carte (migration
// 20261217050000_vraiment_nouveaux.sql) : un restaurant n'est nouveau que
// par un repas mangé et publié depuis que je suis la personne.
//
//   npm install --prefix /tmp/tabl-pglite @electric-sql/pglite
//   node scripts/tester_nouveautes_carte_pglite.mjs
//
// Ne touche jamais à la vraie base : tout vit en mémoire.

import assert from 'node:assert/strict';
import { bancSupabase } from './faux_supabase_pglite.mjs';

const { db, lu, test, id, bilan } = await bancSupabase();

const [MOI, LEA, TOM, INCONNU] = [1, 2, 3, 4].map(id);
for (const [i, uid] of [MOI, LEA, TOM, INCONNU].entries()) {
  await db.query(`insert into auth.users (id, email) values ($1, $2)`, [uid, `n${i}@test.fr`]);
  await db.query(
    `insert into public.profils (id, pseudo) values ($1, $2) on conflict (id) do update set pseudo = $2`,
    [uid, ['moi', 'lea', 'tom', 'inconnu'][i]],
  );
}
// Léa depuis le 1er octobre ; Tom (compte privé) : demandé le 1er
// novembre, accepté le 10.
await db.query(
  `insert into public.abonnements (suiveur_id, suivi_id, statut, cree_le, accepte_le) values
   ($1, $2, 'accepte', '2026-10-01 12:00+00', null),
   ($1, $3, 'accepte', '2026-11-01 12:00+00', '2026-11-10 12:00+00')`,
  [MOI, LEA, TOM],
);

let n = 0;
/** Un restaurant et ses repas : [qui, jour du repas, publié le]. */
async function lieu(nom, repas, visibilite = 'tout_le_monde') {
  const r = (
    await db.query(
      `insert into public.restaurants (nom, ville, latitude, longitude, cree_par)
       values ($1, 'Liège', $2, 5.57, $3) returning id`,
      [nom, 50.6 + ++n / 1000, LEA],
    )
  ).rows[0].id;
  for (const [qui, jour, publie = `${jour} 20:00+00`] of repas) {
    const s = (
      await db.query(
        `insert into public.souvenirs (auteur_id, restaurant_id, statut, visibilite, emotion, date_visite, cree_le)
         values ($1, $2, 'publie', $3, '😍', $4, $5) returning id`,
        [qui, r, visibilite, jour, publie],
      )
    ).rows[0].id;
    if (visibilite === 'seulement') {
      await db.query(`insert into public.souvenirs_audience (souvenir_id, profil_id) values ($1, $2)`, [s, MOI]);
    }
  }
}
await lieu('depuis', [[LEA, '2026-11-20'], [LEA, '2026-12-01']]);
await lieu('avant', [[LEA, '2026-09-01']]);
await lieu('avant et depuis', [[LEA, '2026-09-01'], [LEA, '2026-11-20']]);
await lieu('connu par Tom', [[TOM, '2026-11-02'], [LEA, '2026-11-20']]);
await lieu('avant d’être accepté', [[TOM, '2026-11-05']]);
await lieu('depuis qu’il a accepté', [[TOM, '2026-11-12']]);
await lieu('le même jour, publié avant', [[LEA, '2026-10-01', '2026-10-01 09:00+00']]);
await lieu('le même jour, publié après', [[LEA, '2026-10-01', '2026-10-01 20:00+00']]);
await lieu('un vieux repas ajouté hier', [[LEA, '2022-05-01', '2026-12-16 10:00+00']]);
await lieu('adressé par un inconnu', [[INCONNU, '2026-12-02']], 'seulement');
await lieu('le mien', [[MOI, '2026-12-02']]);

async function arrivees(suite = '') {
  const r = await lu(MOI, `select nom, arrivee_le::text as le from public.lieux_carte(-90, -180, 90, 180${suite})`);
  assert.ok(r.ok, r.message);
  return Object.fromEntries(r.rows.map((l) => [l.nom, l.le]));
}

await test('nouveau : seulement depuis que je suis la personne', async () => {
  assert.deepEqual(await arrivees(), {
    depuis: '2026-11-20',
    avant: null,
    'avant et depuis': null,
    'connu par Tom': null,
    'avant d’être accepté': null,
    'depuis qu’il a accepté': '2026-11-12',
    'le même jour, publié avant': null,
    'le même jour, publié après': '2026-10-01',
    'un vieux repas ajouté hier': null,
    'adressé par un inconnu': '2026-12-02',
  });
});

await test('ne plus suivre puis suivre de nouveau repart de zéro', async () => {
  await db.query(`update public.abonnements set cree_le = '2026-12-10', accepte_le = null where suivi_id = $1`, [LEA]);
  const a = await arrivees();
  assert.equal(a.depuis, null);
  await db.query(`update public.abonnements set cree_le = '2026-10-01 12:00+00' where suivi_id = $1`, [LEA]);
});

await test('mes propres repas n’y sont pour rien', async () => {
  const a = await arrivees(`, p_mode => 'moi'`);
  assert.deepEqual(a, { 'le mien': null });
});

bilan();
