-- ============================================================
--  Choisir un restaurant sur la carte (« Où et quand », « Quel
--  restaurant ? »)
-- ============================================================
--  Comme l'Explorer et son réseau étendu : la carte demande les lieux de
--  la zone qu'elle regarde (élargie par l'app) et ne redemande que quand
--  on en sort ou qu'on se rapproche nettement. `lieux_proches` ne rendait
--  que les 20 plus proches d'un point : l'app le rappelait à chaque
--  mouvement et empilait les réponses (rien ne venait, puis tout).
--
--  Les restaurants de Tabl (publics) d'abord, puis l'annuaire, chacun une
--  fois ; au-delà de [p_limite], les plus proches du centre. Une zone
--  trop grande (vue de très loin) est ramenée autour de son centre : la
--  requête reste bornée. Lecture seulement, `security invoker` : la RLS
--  de `restaurants` et de `lieux_reference` s'applique comme pour une
--  lecture directe.
-- ============================================================

create or replace function public.lieux_zone(
  p_sud double precision,
  p_ouest double precision,
  p_nord double precision,
  p_est double precision,
  p_limite integer default 150
)
returns table (
  restaurant_id uuid,
  fsq_place_id text,
  nom text,
  adresse text,
  ville text,
  latitude double precision,
  longitude double precision,
  categories text[]
)
language sql
stable
set search_path = public
as $$
  with centre as (
    select (p_sud + p_nord) / 2 as lat,
           (p_ouest + p_est) / 2 as lng,
           least(greatest(p_nord - p_sud, 0), 0.25) / 2 as dlat,
           least(greatest(p_est - p_ouest, 0), 0.4) / 2 as dlng
  ),
  candidats as (
    select r.id as restaurant_id, r.fsq_place_id, r.nom, r.adresse, r.ville,
           r.latitude, r.longitude, r.categories
    from public.restaurants r, centre c
    where not r.prive
      and r.latitude between c.lat - c.dlat and c.lat + c.dlat
      and r.longitude between c.lng - c.dlng and c.lng + c.dlng
    union all
    select null, l.fsq_place_id, l.nom, l.adresse, l.ville,
           l.latitude, l.longitude, l.categories
    from public.lieux_reference l, centre c
    where l.latitude between c.lat - c.dlat and c.lat + c.dlat
      and l.longitude between c.lng - c.dlng and c.lng + c.dlng
      and not exists (
        select 1 from public.restaurants r where r.fsq_place_id = l.fsq_place_id
      )
  )
  select ca.restaurant_id, ca.fsq_place_id, ca.nom, ca.adresse, ca.ville,
         ca.latitude, ca.longitude, ca.categories
  from candidats ca, centre c
  order by ca.restaurant_id is null,
           power(ca.latitude - c.lat, 2)
             + power((ca.longitude - c.lng) * cos(radians(c.lat)), 2)
  limit least(greatest(p_limite, 1), 300);
$$;

revoke execute on function public.lieux_zone(
  double precision, double precision, double precision, double precision, integer
) from public, anon;
grant execute on function public.lieux_zone(
  double precision, double precision, double precision, double precision, integer
) to authenticated;
