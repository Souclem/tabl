-- L'onglet des tags d'un profil (maquette « G », 2026-12-03) : les
-- moments d'autres personnes où ce profil est tagué.
--
-- Écrite d'abord comme une requête de l'app (`souvenirs` +
-- `souvenirs_amis_tagues!inner`) : la RLS appelait `peut_voir_souvenir`
-- sur chaque moment ouvert de la base avant de regarder les tags —
-- ~800 ms mesurées sur la vraie base le 2026-12-04 (1 871 moments
-- examinés pour 6 rendus), et de plus en plus avec la base. Ici, comme
-- `fil_du_reseau` et `moments_reseau_etendu` : les candidats d'abord
-- (les tags de ce profil, index `souvenirs_amis_tagues_profil`), puis
-- `peut_voir_souvenir` sur eux seuls.
--
-- Règle du propriétaire : seulement les moments « Tout le monde » d'un
-- profil public, même sur son propre profil — on ne voit pas qui est
-- privé. Jamais ses propres moments, jamais un brouillon ; jamais ce que
-- `peut_voir_souvenir` cache (blocages).

create or replace function public.moments_ou_tague(p_profil uuid)
returns setof public.souvenirs
language sql
stable
security definer
set search_path = public
as $$
  with candidats as materialized (
    select s.*
    from public.souvenirs_amis_tagues t
    join public.souvenirs s on s.id = t.souvenir_id
    join public.profils auteur on auteur.id = s.auteur_id
    where t.profil_id = p_profil
      and s.statut = 'publie'
      and s.visibilite = 'tout_le_monde'
      and s.auteur_id <> p_profil
      and not auteur.est_prive
  )
  select c.*
  from candidats c
  where public.peut_voir_souvenir(c.id)
  order by c.cree_le desc, c.id
  limit 50;
$$;
revoke execute on function public.moments_ou_tague(uuid) from public, anon;
grant execute on function public.moments_ou_tague(uuid) to authenticated;
