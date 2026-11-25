-- ============================================================
--  Le Feed, lu par une fonction
-- ============================================================
--  Le Feed filtrait « mon réseau » côté app (`auteur_id in (moi, mes
--  suivis)` ou `visibilite = 'seulement'`) : tous les moments « Seulement… »
--  de la base passaient alors par `peut_voir_souvenir` pour être refusés
--  un par un (321 ms mesurées, ~1 900 moments testés pour 50 gardés), et ce
--  coût grandissait avec toute la base. Et l'app devait d'abord lire ses
--  suivis avant de lancer sa requête.
--
--  Comme `lieux_carte` : ne restent candidats que mes moments, ceux de
--  mes suivis et les « Seulement… » qui me sont adressés (audience ou une
--  de mes Tables) ; `peut_voir_souvenir` reste le seul juge. Les lignes
--  rendues sont celles de `souvenirs` : l'app y joint lieux, photos et
--  auteurs comme avant (sous leur propre RLS).
--
--  Les versions installées gardent leur requête : rien ne change pour
--  elles.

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
  -- D'abord les candidats, du plus récent au plus ancien : mes moments,
  -- ceux de mes suivis, et les « Seulement… » qui me sont adressés.
  -- Matérialisés exprès : sinon le planificateur, qui croit
  -- `peut_voir_souvenir` bon marché, l'appelle sur toute la table avant
  -- ce filtre (3,6 s mesurées au lieu de 30 ms).
  candidats as materialized (
    select s.*
    from public.souvenirs s
    where s.statut = 'publie'
      and not s.est_souvenir
      and (
        s.auteur_id = (select id from moi)
        or s.auteur_id in (
          select a.suivi_id from public.abonnements a
          where a.suiveur_id = (select id from moi) and a.statut = 'accepte'
        )
        or (
          s.visibilite = 'seulement'
          and (
            exists (
              select 1 from public.souvenirs_audience au
              where au.souvenir_id = s.id and au.profil_id = (select id from moi)
            )
            or exists (
              select 1
              from public.associations_experience_table a
              join public.membres_table m
                on m.table_id = a.table_id
                and m.profil_id = (select id from moi)
                and m.statut = 'active'
              where a.souvenir_id = s.id
            )
          )
        )
      )
    order by s.cree_le desc, s.id
  )
  -- Puis la règle de visibilité, la même que partout, lue dans cet ordre
  -- et seulement jusqu'à en avoir assez : pas de tri ici, qui obligerait
  -- à la vérifier sur tous les candidats (l'app retrie ce qu'elle reçoit).
  select c.*
  from candidats c
  where c.auteur_id = (select id from moi) or public.peut_voir_souvenir(c.id)
  limit least(greatest(p_limite, 1), 200);
$$;

-- `security definer` : personne d'autre que les connectés.
revoke execute on function public.fil_du_reseau(integer) from public, anon;
grant execute on function public.fil_du_reseau(integer) to authenticated;
