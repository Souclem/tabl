-- Une personne identifiée voit toujours le moment (2026-12-07, demandé
-- par le propriétaire) : le tag ne peut plus dire à quelqu'un qu'il était
-- là sans lui montrer le moment. Quelle que soit l'audience (« Seulement… »
-- sans elle, « Tout le monde sauf » elle, un profil privé qu'elle ne suit
-- pas), jamais à travers un blocage, jamais un brouillon.
--
-- Rien n'est recopié : `peut_voir_souvenir` lit le tag à chaque fois.
-- Taguer, retirer le tag, se retirer soi-même (« Retirer mon tag »),
-- changer l'audience, dans n'importe quel ordre : la visibilité suit.
-- Photos, Instants, recettes, commentaires et j'aime passent tous par
-- cette fonction.
--
-- Corps : dernière version (20261125010000_bloquer.sql), plus le tag.

create or replace function public.peut_voir_souvenir(p_souvenir_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.souvenirs s
    where s.id = p_souvenir_id
      and (
        -- Auteur : toujours, quel que soit le statut (brouillon inclus).
        s.auteur_id = auth.uid()
        -- Identifié (« Avec qui ») : il voit toujours le moment publié,
        -- quelle que soit l'audience, exclusion comprise ; jamais à
        -- travers un blocage. Lu à chaque fois : retirer le tag le rend
        -- à l'audience choisie, sans rien recopier.
        or (
          s.statut = 'publie'
          and not public.bloque_avec(s.auteur_id)
          and exists (
            select 1 from public.souvenirs_amis_tagues t
            where t.souvenir_id = s.id and t.profil_id = auth.uid()
          )
        )
        or (
          s.statut = 'publie'
          -- Un blocage, dans un sens ou dans l'autre, ferme tout.
          and not public.bloque_avec(s.auteur_id)
          -- Une exclusion l'emporte sur tout le reste.
          and not (
            s.visibilite = 'sauf'
            and exists (
              select 1 from public.souvenirs_audience au
              where au.souvenir_id = s.id and au.profil_id = auth.uid()
            )
          )
          and (
            -- "Tout le monde" (avec ou sans exclusions) : les abonnés
            -- acceptés si le profil est privé, tout le monde sinon.
            (
              s.visibilite in ('tout_le_monde', 'sauf')
              and (
                public.abonnement_accepte(s.auteur_id)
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
                where au.souvenir_id = s.id and au.profil_id = auth.uid()
              )
            )
            -- Table associée : membre actif, y compris arrivé après la
            -- publication.
            or exists (
              select 1
              from public.associations_experience_table a
              join public.membres_table m
                on m.table_id = a.table_id
                and m.profil_id = auth.uid()
                and m.statut = 'active'
              where a.souvenir_id = s.id
            )
          )
        )
      )
  );
$$;

revoke execute on function public.peut_voir_souvenir(uuid) from public, anon;
grant execute on function public.peut_voir_souvenir(uuid) to authenticated;

-- ------------------------------------------------------------
--  Le Fil (dernière version, 20261125100000) : un moment où l'on m'a
--  identifié est candidat même si je ne suis pas l'auteur — sans quoi je
--  ne le croiserais jamais. `peut_voir_souvenir` reste le seul juge ;
--  l'index `souvenirs_amis_tagues (profil_id)` sert ce filtre.
-- ------------------------------------------------------------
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
  -- ceux de mes suivis, les « Seulement… » qui me sont adressés, et ceux
  -- où l'on m'a identifié (je les vois toujours, 2026-12-07).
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
        or exists (
          select 1 from public.souvenirs_amis_tagues t
          where t.souvenir_id = s.id and t.profil_id = (select id from moi)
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
