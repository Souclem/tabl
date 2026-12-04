-- ============================================================
--  Choisir un restaurant sur la carte : les lieux serrés regroupés
-- ============================================================
--  Remplace `lieux_zone` (20261203020000), qui rendait les 150 lieux les
--  plus proches du centre : au centre de Liège, un écran au zoom 16 en
--  compte plus de 500 ; la carte en montrait 150 serrés au milieu, sans
--  rien autour, et chacun avec son nom.
--
--  Les bulles chiffrées de l'Explorer, mais comptées par la base (l'app
--  ne peut pas tout charger) : la carte est découpée en cases d'environ
--  [p_case] points d'écran au zoom [p_zoom]. Une case d'au plus
--  [p_seuil] lieux les rend un par un (`nombre` = 1) ; au-delà, une seule
--  ligne, le groupe : `nombre` lieux, à leur position moyenne, sans nom.
--  En zoomant, l'app redemande au nouveau zoom : les cases rapetissent,
--  les groupes s'ouvrent.
--
--  Les cases sont posées sur la Terre, pas sur la zone demandée : en
--  déplaçant la carte, un groupe reste le même. La zone est agrandie
--  jusqu'au bord des cases qu'elle touche (une case coupée compterait
--  faux), et ramenée autour de son centre quand elle est trop grande (vue
--  de loin) : la requête reste bornée.
--
--  Les restaurants de Tabl (publics) et l'annuaire, chacun une fois ;
--  jamais un lieu personnel (sans position de toute façon). Lecture
--  seulement, `security invoker` : la RLS s'applique comme pour une
--  lecture directe.
-- ============================================================

drop function if exists public.lieux_zone(
  double precision, double precision, double precision, double precision, integer
);

create function public.lieux_zone(
  p_sud double precision,
  p_ouest double precision,
  p_nord double precision,
  p_est double precision,
  p_zoom integer,
  p_case integer default 96,
  p_seuil integer default 2
)
returns table (
  restaurant_id uuid,
  fsq_place_id text,
  nom text,
  adresse text,
  ville text,
  latitude double precision,
  longitude double precision,
  categories text[],
  nombre integer
)
language sql
stable
set search_path = public
as $$
  with reglages as (
    select
      -- Au zoom z, le monde fait 512 × 2^z points de large (Mapbox).
      least(greatest(p_case, 32), 256) * 360.0
        / (512 * power(2, least(greatest(p_zoom, 10), 20))) as case_lng,
      least(greatest(p_seuil, 1), 10) as seuil,
      (p_sud + p_nord) / 2 as lat,
      (p_ouest + p_est) / 2 as lng,
      least(greatest(p_nord - p_sud, 0.0001), 0.25) / 2 as dlat,
      least(greatest(p_est - p_ouest, 0.0001), 0.4) / 2 as dlng
  ),
  grille as (
    -- Une case carrée à l'écran : moins haute en degrés loin de
    -- l'équateur. Le cosinus d'un degré entier : la grille ne bouge pas
    -- quand la carte se déplace.
    select r.*,
           r.case_lng * cos(radians(round(r.lat))) as case_lat
    from reglages r
  ),
  zone as (
    select g.case_lng, g.case_lat, g.seuil,
           floor((g.lat - g.dlat) / g.case_lat) * g.case_lat as sud,
           (floor((g.lat + g.dlat) / g.case_lat) + 1) * g.case_lat as nord,
           floor((g.lng - g.dlng) / g.case_lng) * g.case_lng as ouest,
           (floor((g.lng + g.dlng) / g.case_lng) + 1) * g.case_lng as est
    from grille g
  ),
  candidats as (
    select r.id as restaurant_id, r.fsq_place_id, r.nom, r.adresse, r.ville,
           r.latitude, r.longitude, r.categories
    from public.restaurants r, zone z
    where not r.prive
      and r.latitude >= z.sud and r.latitude < z.nord
      and r.longitude >= z.ouest and r.longitude < z.est
    union all
    select null, l.fsq_place_id, l.nom, l.adresse, l.ville,
           l.latitude, l.longitude, l.categories
    from public.lieux_reference l, zone z
    where l.latitude >= z.sud and l.latitude < z.nord
      and l.longitude >= z.ouest and l.longitude < z.est
      and not exists (
        select 1 from public.restaurants r where r.fsq_place_id = l.fsq_place_id
      )
  ),
  en_cases as materialized (
    select ca.*,
           floor(ca.longitude / z.case_lng)::bigint as cx,
           floor(ca.latitude / z.case_lat)::bigint as cy,
           count(*) over (
             partition by floor(ca.longitude / z.case_lng),
                          floor(ca.latitude / z.case_lat)
           )::int as dans_la_case
    from candidats ca, zone z
  )
  select e.restaurant_id, e.fsq_place_id, e.nom, e.adresse, e.ville,
         e.latitude, e.longitude, e.categories, 1
  from en_cases e, zone z
  where e.dans_la_case <= z.seuil
  union all
  select null, null, null, null, null,
         avg(e.latitude), avg(e.longitude), null, count(*)::int
  from en_cases e, zone z
  where e.dans_la_case > z.seuil
  group by e.cx, e.cy;
$$;

revoke execute on function public.lieux_zone(
  double precision, double precision, double precision, double precision,
  integer, integer, integer
) from public, anon;
grant execute on function public.lieux_zone(
  double precision, double precision, double precision, double precision,
  integer, integer, integer
) to authenticated;
