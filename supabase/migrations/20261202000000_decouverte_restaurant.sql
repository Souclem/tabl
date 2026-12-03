-- ============================================================
--  Le tampon « Découvert par » de la fiche d'un restaurant : qui y a
--  publié le premier moment sur Tabl. Choisi par le propriétaire du
--  projet (2026-12-02, maquette « Tabl · Découvert par »).
--
--  Seulement les moments : un souvenir (`est_souvenir`, un repas ajouté
--  après coup) ne compte pas, comme dans le classement. Jamais un lieu
--  personnel.
--
--  Comptent, comme dans `classement_restaurant` : mes moments, les
--  « Tout le monde » (et « Sauf… » qui ne m'exclut pas), les
--  « Seulement… » qui me sont adressés. Jamais un compte bloqué, dans un
--  sens ou dans l'autre.
--
--  Ne montre l'auteur (son id, son pseudo, sa photo) et le mois que si
--  je peux voir ce premier moment (`peut_voir_souvenir`) : « Découvert
--  par Julie · mars 2026 ». Sinon, une ligne sans auteur, avec l'année
--  seule : « Découvert sur Tabl · 2026 » (un compte privé que je ne suis
--  pas, compté sans être montré).
-- ============================================================

create or replace function public.decouverte_restaurant(p_restaurant uuid)
returns table (
  auteur uuid,
  pseudo text,
  photo_url text,
  annee integer,
  mois integer
)
language sql
stable
security definer
set search_path = public
as $$
  with moi as (
    select auth.uid() as id
  ),
  bloques as materialized (
    select b.bloque_id as id from public.blocages b
    where b.bloqueur_id = (select id from moi)
    union
    select b.bloqueur_id from public.blocages b
    where b.bloque_id = (select id from moi)
  ),
  -- Les moments de ce restaurant seul, avant tout appel à
  -- `peut_voir_souvenir` (voir docs/regles.md).
  ici as materialized (
    select s.id, s.auteur_id, s.visibilite, s.cree_le
    from public.souvenirs s
    join public.restaurants r on r.id = s.restaurant_id
    where s.restaurant_id = p_restaurant
      and s.statut = 'publie'
      and not s.est_souvenir
      and not r.prive
      and s.auteur_id not in (select id from bloques)
  ),
  candidats as (
    select i.id, i.auteur_id, i.cree_le
    from ici i
    where i.auteur_id = (select id from moi)
       or i.visibilite = 'tout_le_monde'
       or (
         i.visibilite = 'sauf'
         and not exists (
           select 1 from public.souvenirs_audience au
           where au.souvenir_id = i.id and au.profil_id = (select id from moi)
         )
       )
       or (i.visibilite = 'seulement' and public.peut_voir_souvenir(i.id))
  ),
  premier as (
    select c.id, c.auteur_id, c.cree_le
    from candidats c
    order by c.cree_le, c.id
    limit 1
  ),
  vu as (
    select p.*, public.peut_voir_souvenir(p.id) as visible
    from premier p
  )
  select
    case when v.visible then v.auteur_id end,
    case when v.visible then pr.pseudo end,
    case when v.visible then pr.photo_url end,
    extract(year from v.cree_le)::int,
    case when v.visible then extract(month from v.cree_le)::int end
  from vu v
  left join public.profils pr on pr.id = v.auteur_id
$$;

revoke execute on function public.decouverte_restaurant(uuid) from public, anon;
grant execute on function public.decouverte_restaurant(uuid) to authenticated;
