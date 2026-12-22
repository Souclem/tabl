-- ============================================================
--  Le réseau étendu sur la carte (décision du 2026-12-01)
-- ============================================================
--  Le réseau étendu : les abonnements de mes abonnements (acceptés des
--  deux côtés), ni moi, ni ceux que je suis déjà. La carte ne montre
--  d'office que les adresses de mes abonnements ; celles du réseau
--  étendu s'y ajoutent quand on le demande (filtres), ou d'elles-mêmes
--  quand on regarde de près un endroit où mes abonnements ont trop peu
--  d'adresses. L'app ne les demande que pour la zone regardée.
--
--  Deux niveaux, choisis par le propriétaire du projet :
--  - un compte qui me laisse voir le moment (`peut_voir_souvenir`, en
--    pratique un compte public) : tout, comme pour un abonnement — sa
--    tête, la note de son emoji, la photo, la publication sur la fiche ;
--  - les autres (comptes privés, le réglage par défaut) : le restaurant
--    et un nombre, rien d'autre — ni qui, ni quand, ni note, ni photo.
--    Seulement leurs moments « Tout le monde » (et « Sauf… » qui ne
--    m'exclut pas) : jamais un « Seulement… », jamais un compte bloqué
--    dans un sens ou dans l'autre, jamais un lieu personnel (il n'a pas
--    de position).
--
--  Comme `lieux_carte` : les candidats d'abord, dans un CTE matérialisé
--  (le réseau étendu, la zone), puis `peut_voir_souvenir` sur eux seuls.
-- ============================================================

create or replace function public.lieux_reseau_etendu(
  p_sud double precision,
  p_ouest double precision,
  p_nord double precision,
  p_est double precision,
  p_categories text[] default null,
  p_limite integer default 100
)
returns table (
  restaurant_id uuid,
  fsq_place_id text,
  nom text,
  ville text,
  quartier text,
  adresse text,
  latitude double precision,
  longitude double precision,
  categories text[],
  personnes integer,
  est_envie boolean,
  derniere_visite date,
  ressentis text[],
  photo text,
  visages_pseudos text[],
  visages_photos text[]
)
language sql
stable
security definer
set search_path = public
as $$
  with moi as (
    select auth.uid() as id
  ),
  suivis as materialized (
    select a.suivi_id as id
    from public.abonnements a
    where a.suiveur_id = (select id from moi) and a.statut = 'accepte'
  ),
  -- Les abonnements de mes abonnements, sans moi ni ceux que je suis.
  etendus as materialized (
    select distinct a.suivi_id as id
    from public.abonnements a
    where a.suiveur_id in (select id from suivis)
      and a.statut = 'accepte'
      and a.suivi_id <> (select id from moi)
      and a.suivi_id not in (select id from suivis)
  ),
  -- Leurs moments « Tout le monde » dans la zone, aux restaurants qui ont
  -- une position (jamais un lieu personnel).
  candidats as materialized (
    select s.id, s.restaurant_id, s.auteur_id, s.date_visite, s.emotion,
           s.photo_url, s.visibilite
    from public.souvenirs s
    join public.restaurants r on r.id = s.restaurant_id
    where s.statut = 'publie'
      and s.visibilite in ('tout_le_monde', 'sauf')
      and s.auteur_id in (select id from etendus)
      and not r.prive
      and r.latitude between p_sud and p_nord
      and r.longitude between p_ouest and p_est
      and (p_categories is null or r.categories && p_categories)
  ),
  -- Ce qui compte : ni un compte bloqué, ni un « Sauf… » qui m'exclut.
  -- Et ce que je peux voir en entier : la règle de partout.
  comptes as materialized (
    select c.*, public.peut_voir_souvenir(c.id) as visible
    from candidats c
    where not public.bloque_avec(c.auteur_id)
      and not (
        c.visibilite = 'sauf'
        and exists (
          select 1 from public.souvenirs_audience au
          where au.souvenir_id = c.id and au.profil_id = (select id from moi)
        )
      )
  ),
  resume as (
    select c.restaurant_id,
           count(distinct c.auteur_id)::int as personnes,
           max(c.date_visite) filter (where c.visible) as derniere_visite,
           coalesce(
             array_agg(c.emotion order by c.date_visite desc, c.id)
               filter (where c.visible and c.emotion is not null),
             '{}'
           ) as ressentis,
           (array_agg(c.photo_url order by c.date_visite desc, c.id)
              filter (where c.visible and c.photo_url is not null))[1] as photo
    from comptes c
    group by c.restaurant_id
  ),
  -- Les visages : seulement ceux dont je peux voir le moment.
  par_auteur as (
    select c.restaurant_id, c.auteur_id, count(*) as n,
           max(c.date_visite) as d
    from comptes c
    where c.visible
    group by c.restaurant_id, c.auteur_id
  ),
  visages as (
    select pa.restaurant_id,
           (array_agg(p.pseudo order by pa.n desc, pa.d desc, p.id))[1:3]
             as pseudos,
           (array_agg(coalesce(p.photo_url, '') order by pa.n desc, pa.d desc, p.id))[1:3]
             as photos
    from par_auteur pa
    join public.profils p on p.id = pa.auteur_id
    group by pa.restaurant_id
  )
  select r.id, r.fsq_place_id, r.nom, r.ville, r.quartier, r.adresse,
         r.latitude, r.longitude, r.categories,
         x.personnes,
         exists (
           select 1 from public.restaurants_sauvegardes e
           where e.restaurant_id = r.id and e.profil_id = (select id from moi)
         ),
         x.derniere_visite,
         x.ressentis,
         x.photo,
         coalesce(v.pseudos, '{}'),
         coalesce(v.photos, '{}')
  from resume x
  join public.restaurants r on r.id = x.restaurant_id
  left join visages v on v.restaurant_id = r.id
  order by x.personnes desc, x.derniere_visite desc nulls last, r.id
  limit least(greatest(p_limite, 1), 300);
$$;

-- `security definer` : personne d'autre que les connectés.
revoke execute on function public.lieux_reseau_etendu(
  double precision, double precision, double precision, double precision,
  text[], integer
) from public, anon;
grant execute on function public.lieux_reseau_etendu(
  double precision, double precision, double precision, double precision,
  text[], integer
) to authenticated;

-- ------------------------------------------------------------
--  Les publications du réseau étendu sur la fiche d'un restaurant :
--  celles que la règle de partout me laisse voir (`peut_voir_souvenir`),
--  rien de plus. Les lignes rendues sont celles de `souvenirs` : l'app y
--  joint lieux, photos et auteurs comme pour le Feed.
-- ------------------------------------------------------------

create or replace function public.moments_reseau_etendu(p_restaurant uuid)
returns setof public.souvenirs
language sql
stable
security definer
set search_path = public
as $$
  with moi as (
    select auth.uid() as id
  ),
  suivis as materialized (
    select a.suivi_id as id
    from public.abonnements a
    where a.suiveur_id = (select id from moi) and a.statut = 'accepte'
  ),
  etendus as materialized (
    select distinct a.suivi_id as id
    from public.abonnements a
    where a.suiveur_id in (select id from suivis)
      and a.statut = 'accepte'
      and a.suivi_id <> (select id from moi)
      and a.suivi_id not in (select id from suivis)
  ),
  candidats as materialized (
    select s.*
    from public.souvenirs s
    where s.restaurant_id = p_restaurant
      and s.statut = 'publie'
      and s.auteur_id in (select id from etendus)
  )
  select c.*
  from candidats c
  where public.peut_voir_souvenir(c.id)
  order by c.cree_le desc, c.id
  limit 50;
$$;

revoke execute on function public.moments_reseau_etendu(uuid) from public, anon;
grant execute on function public.moments_reseau_etendu(uuid) to authenticated;
