-- Ce qu'une liste montre de chaque adresse dit aussi de qui sont les
-- têtes (`visages_ids`) et de quelle publication vient la photo
-- (`souvenir`) : toucher une tête ouvre son profil, toucher la photo
-- ouvre sa publication (demande du propriétaire, 2026-12-17).
--
-- Repartie de sa dernière version (20261211010000_images_des_listes),
-- même mode de sécurité ; le type rendu change : `drop` d'abord. Une
-- version installée lit ses colonnes par leur nom : les nouvelles ne la
-- gênent pas.

drop function if exists public.adresses_de_liste(uuid, uuid[]);

create function public.adresses_de_liste(p_profil uuid, p_restaurants uuid[])
returns table (
  restaurant_id uuid,
  categories text[],
  photo text,
  souvenir uuid,
  jaime integer,
  ressentis text[],
  proches integer,
  visages_pseudos text[],
  visages_photos text[],
  visages_ids uuid[],
  ressentis_proches text[],
  ressentis_proches_dates date[]
)
language sql
stable
security definer
set search_path = public
as $$
  with moi as (
    select auth.uid() as id
  ),
  suivis as (
    select a.suivi_id
    from public.abonnements a, moi
    where a.suiveur_id = moi.id and a.statut = 'accepte'
  ),
  lieux as materialized (
    select r.id, r.categories
    from public.restaurants r
    where r.id = any (p_restaurants[1:500])
      and not r.prive
      and r.source = (select public.source_active())
  ),
  candidats as materialized (
    select s.id, s.restaurant_id, s.auteur_id, s.date_visite, s.emotion,
           s.photo_url,
           s.auteur_id = (select id from moi) as est_moi,
           s.auteur_id = p_profil as du_profil
    from public.souvenirs s
    join lieux l on l.id = s.restaurant_id
    where s.statut = 'publie'
      and (
        s.auteur_id = p_profil
        or s.auteur_id in (select suivi_id from suivis)
      )
  ),
  visites as materialized (
    select * from candidats c
    where c.est_moi or public.peut_voir_souvenir(c.id)
  ),
  -- Sa photo la plus aimée, la plus récente à égalité.
  photos as (
    select distinct on (p.restaurant_id)
           p.restaurant_id, p.photo_url, p.id, p.n
    from (
      select v.restaurant_id, v.photo_url, v.date_visite, v.id,
             (select count(*)::int from public.reactions x
              where x.souvenir_id = v.id) as n
      from visites v
      where v.du_profil and v.photo_url is not null
    ) p
    order by p.restaurant_id, p.n desc, p.date_visite desc, p.id
  ),
  siens as (
    select v.restaurant_id,
           array_agg(v.emotion order by v.date_visite desc, v.id) as ressentis
    from visites v
    where v.du_profil and v.emotion is not null
    group by v.restaurant_id
  ),
  -- Mes abonnements, comme dans l'Explorer : les plus fidèles d'abord.
  par_proche as (
    select v.restaurant_id, v.auteur_id, count(*) as n,
           max(v.date_visite) as d
    from visites v
    where not v.est_moi and v.auteur_id in (select suivi_id from suivis)
    group by v.restaurant_id, v.auteur_id
  ),
  visages as (
    select pp.restaurant_id, count(*)::int as proches,
           (array_agg(p.pseudo order by pp.n desc, pp.d desc, p.id))[1:3]
             as pseudos,
           (array_agg(coalesce(p.photo_url, '')
              order by pp.n desc, pp.d desc, p.id))[1:3] as photos,
           (array_agg(p.id order by pp.n desc, pp.d desc, p.id))[1:3]
             as ids
    from par_proche pp
    join public.profils p on p.id = pp.auteur_id
    group by pp.restaurant_id
  ),
  leurs as (
    select v.restaurant_id,
           array_agg(v.emotion order by v.date_visite desc, v.id) as ressentis,
           array_agg(v.date_visite order by v.date_visite desc, v.id) as dates
    from visites v
    where not v.est_moi and v.emotion is not null
      and v.auteur_id in (select suivi_id from suivis)
    group by v.restaurant_id
  )
  select l.id, l.categories, ph.photo_url, ph.id, coalesce(ph.n, 0),
         coalesce(si.ressentis, '{}'),
         coalesce(vi.proches, 0),
         coalesce(vi.pseudos, '{}'), coalesce(vi.photos, '{}'),
         coalesce(vi.ids, '{}'),
         coalesce(le.ressentis, '{}'), coalesce(le.dates, '{}')
  from lieux l
  left join photos ph on ph.restaurant_id = l.id
  left join siens si on si.restaurant_id = l.id
  left join visages vi on vi.restaurant_id = l.id
  left join leurs le on le.restaurant_id = l.id;
$$;
revoke execute on function public.adresses_de_liste(uuid, uuid[])
  from public, anon;
grant execute on function public.adresses_de_liste(uuid, uuid[])
  to authenticated;
