-- ============================================================
--  Un moment sans restaurant (2026-12-22)
-- ============================================================
--  Décision du propriétaire (retours des testeurs, points 6 à 8) : pour
--  publier, seule la photo est obligatoire. L'émoji l'était déjà ; le
--  restaurant devient facultatif.
--
--  Un moment sans restaurant :
--    * se voit comme un autre moment, avec les mêmes règles (audience,
--      comptes privés, blocages, identifiés, Tables) : le Fil, le profil
--      de son auteur, les tags, la cloche, les réactions, les
--      commentaires, ses photos ;
--    * n'est sur aucune carte, aucune fiche, aucun classement, aucun
--      badge, aucun « Découvert par » : ces fonctions joignent les
--      restaurants (jointure interne), elles ne le voient donc pas et ne
--      changent pas ;
--    * n'appartient à aucun des deux mondes (Foursquare, Google) : il se
--      voit quel que soit l'interrupteur (`source_active()`). Un moment
--      dont le restaurant est de l'autre monde reste caché, comme avant.
--
--  Les apps installées envoient toujours un restaurant : rien ne change
--  pour elles, sauf qu'elles peuvent recevoir un moment sans restaurant
--  (`restaurant_id` vide) dans le Fil, un profil ou la cloche.
--  Vérifié par scripts/tester_moment_sans_restaurant_pglite.mjs.
-- ============================================================


-- ------------------------------------------------------------
--  1. Le restaurant devient facultatif
-- ------------------------------------------------------------
--  La clé étrangère reste (`on delete restrict`), et son index
--  (`souvenirs_restaurant`) aussi.
alter table public.souvenirs
  alter column restaurant_id drop not null;


-- ------------------------------------------------------------
--  2. Les policies des moments
-- ------------------------------------------------------------
--  Dernière version : 20261208010000_mondes_separes.sql. Un moment sans
--  restaurant n'est d'aucun monde : il passe ; un moment d'un restaurant
--  de l'autre monde reste refusé, à la lecture comme à l'écriture.
alter policy "un seul annuaire a la fois"
  on public.souvenirs
  using (restaurant_id is null or public.restaurant_de_l_annuaire(restaurant_id))
  with check (restaurant_id is null or public.restaurant_de_l_annuaire(restaurant_id));

--  Dernière version : 20261125090000_base_optimisee.sql. Sans restaurant,
--  il n'y a le lieu personnel de personne à protéger.
alter policy "un lieu personnel est a son auteur"
  on public.souvenirs
  with check (
    restaurant_id is null
    or exists (
      select 1 from public.restaurants r
      where r.id = souvenirs.restaurant_id
        and (not r.prive or r.cree_par = auth.uid())
    )
  );

alter policy "un lieu personnel reste a son auteur"
  on public.souvenirs
  using (true)
  with check (
    restaurant_id is null
    or exists (
      select 1 from public.restaurants r
      where r.id = souvenirs.restaurant_id
        and (not r.prive or r.cree_par = auth.uid())
    )
  );


-- ------------------------------------------------------------
--  3. La règle de visibilité
-- ------------------------------------------------------------
--  Dernière version : 20261217000000_carte_rapide.sql, mot pour mot, sauf
--  la jointure : `left join`, et un moment sans restaurant passe le filtre
--  du monde en cours. Toujours ni `security definer` ni `set search_path`
--  (Postgres la fond ainsi dans la requête qui l'appelle), toujours
--  interdite à l'app. `peut_voir_souvenir` (RLS, Fil, photos…) la demande
--  et suit sans changer.
create or replace function public.souvenirs_visibles(p_souvenirs uuid[])
returns setof uuid
language sql
stable
as $$
  select s.id
  from public.souvenirs s
  left join public.restaurants r on r.id = s.restaurant_id
  where s.id = any (p_souvenirs)
    -- Le monde en cours seulement : tout restaurant a le sien. Un moment
    -- sans restaurant n'est d'aucun monde : il se voit dans les deux.
    and (s.restaurant_id is null or r.source = (select public.source_active()))
    and (
      -- Auteur : toujours, quel que soit le statut (brouillon inclus).
      s.auteur_id = (select auth.uid())
      or (
        s.statut = 'publie'
        -- Un blocage, dans un sens ou dans l'autre, ferme tout (la règle
        -- de `bloque_avec`).
        and not exists (
          select 1 from public.blocages b
          where b.bloqueur_id = (select auth.uid())
            and b.bloque_id = s.auteur_id
        )
        and not exists (
          select 1 from public.blocages b
          where b.bloque_id = (select auth.uid())
            and b.bloqueur_id = s.auteur_id
        )
        and (
          -- Identifié (« Avec qui ») : il voit toujours le moment publié,
          -- quelle que soit l'audience, exclusion comprise. Lu à chaque
          -- fois : retirer le tag le rend à l'audience choisie, sans rien
          -- recopier.
          exists (
            select 1 from public.souvenirs_amis_tagues t
            where t.souvenir_id = s.id and t.profil_id = (select auth.uid())
          )
          or (
            -- Une exclusion l'emporte sur tout le reste.
            not (
              s.visibilite = 'sauf'
              and exists (
                select 1 from public.souvenirs_audience au
                where au.souvenir_id = s.id
                  and au.profil_id = (select auth.uid())
              )
            )
            and (
              -- "Tout le monde" (avec ou sans exclusions) : les abonnés
              -- acceptés si le profil est privé, tout le monde sinon.
              (
                s.visibilite in ('tout_le_monde', 'sauf')
                and (
                  exists (
                    select 1 from public.abonnements ab
                    where ab.suiveur_id = (select auth.uid())
                      and ab.suivi_id = s.auteur_id
                      and ab.statut = 'accepte'
                  )
                  or exists (
                    select 1 from public.profils p
                    where p.id = s.auteur_id and not p.est_prive
                  )
                )
              )
              -- "Seulement…" : personne choisie nommément.
              or (
                s.visibilite = 'seulement'
                and exists (
                  select 1 from public.souvenirs_audience au
                  where au.souvenir_id = s.id
                    and au.profil_id = (select auth.uid())
                )
              )
              -- Table associée : membre actif, y compris arrivé après la
              -- publication.
              or exists (
                select 1
                from public.associations_experience_table a
                join public.membres_table m
                  on m.table_id = a.table_id
                  and m.profil_id = (select auth.uid())
                  and m.statut = 'active'
                where a.souvenir_id = s.id
              )
            )
          )
        )
      )
    );
$$;

revoke execute on function public.souvenirs_visibles(uuid[])
  from public, anon, authenticated;


-- ------------------------------------------------------------
--  4. Le Fil
-- ------------------------------------------------------------
--  Dernière version : 20261217020000_requetes_legeres.sql, mot pour mot,
--  sauf le filtre du monde en cours sur mes propres moments : un moment
--  sans restaurant y passe. Toujours security definer.
create or replace function public.fil_du_reseau(p_limite integer default 50)
returns setof public.souvenirs
language sql
stable
security definer
set search_path = public
as $$
  with moi as (
    select auth.uid() as id
  ),
  auteurs as materialized (
    select moi.id from moi where moi.id is not null
    union
    select a.suivi_id from public.abonnements a, moi
    where a.suiveur_id = moi.id and a.statut = 'accepte'
  ),
  -- D'abord les candidats, du plus récent au plus ancien : mes moments,
  -- ceux de mes suivis, les « Seulement… » qui me sont adressés, et ceux
  -- où l'on m'a identifié (je les vois toujours, 2026-12-07). Chacun
  -- trouvé par son index : réunis par des « ou », Postgres relisait les
  -- moments de toute l'app à chaque ouverture du Fil.
  adresses as materialized (
    select t.souvenir_id as id, true as identifie
    from public.souvenirs_amis_tagues t
    where t.profil_id = (select id from moi)
    union all
    select au.souvenir_id, false
    from public.souvenirs_audience au
    where au.profil_id = (select id from moi)
    union all
    select a.souvenir_id, false
    from public.membres_table m
    join public.associations_experience_table a on a.table_id = m.table_id
    where m.profil_id = (select id from moi) and m.statut = 'active'
  ),
  proposes as (
    select s.id, s.auteur_id, s.restaurant_id, s.cree_le
    from auteurs au
    join public.souvenirs s on s.auteur_id = au.id
    where s.statut = 'publie' and not s.est_souvenir
    union
    select s.id, s.auteur_id, s.restaurant_id, s.cree_le
    from adresses ad
    join public.souvenirs s on s.id = ad.id
    where s.statut = 'publie' and not s.est_souvenir
      and (ad.identifie or s.visibilite = 'seulement')
  ),
  -- Matérialisés exprès : sinon le planificateur, qui croit
  -- `peut_voir_souvenir` bon marché, l'appelle avant ce tri (3,6 s
  -- mesurées au lieu de 30 ms).
  candidats as materialized (
    select p.* from proposes p
    order by p.cree_le desc, p.id
  ),
  -- Puis la règle de visibilité, la même que partout, lue dans cet ordre
  -- et seulement jusqu'à en avoir assez : pas de tri ici, qui obligerait
  -- à la vérifier sur tous les candidats (l'app retrie ce qu'elle reçoit).
  choisis as materialized (
    select c.id
    from candidats c
    -- Mes moments aussi : seulement ceux de l'annuaire en cours, ou sans
    -- restaurant (d'aucun monde).
    where (c.restaurant_id is null
           or public.restaurant_de_l_annuaire(c.restaurant_id))
      and (c.auteur_id = (select id from moi) or public.peut_voir_souvenir(c.id))
    limit least(greatest(p_limite, 1), 200)
  )
  select s.*
  from choisis c
  join public.souvenirs s on s.id = c.id;
$$;

revoke execute on function public.fil_du_reseau(integer) from public, anon;
grant execute on function public.fil_du_reseau(integer) to authenticated;


-- ------------------------------------------------------------
--  5. Le compteur de moments d'un profil
-- ------------------------------------------------------------
--  Dernière version : 20261208010000_mondes_separes.sql, mot pour mot,
--  sauf la jointure : un moment sans restaurant compte dans les deux
--  mondes. Toujours security definer, search_path vide.
create or replace function public.compteurs_profil(p_profil uuid)
returns table (moments integer, abonnes integer, abonnements integer)
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select count(*)::integer from public.souvenirs s
      left join public.restaurants r on r.id = s.restaurant_id
      where s.auteur_id = p_profil and s.statut = 'publie'
        and (s.restaurant_id is null
             or r.source = (select public.source_active()))),
    (select count(*)::integer from public.abonnements
      where suivi_id = p_profil and statut = 'accepte'),
    (select count(*)::integer from public.abonnements
      where suiveur_id = p_profil and statut = 'accepte');
$$;

revoke execute on function public.compteurs_profil(uuid) from public, anon;
grant execute on function public.compteurs_profil(uuid) to authenticated;
