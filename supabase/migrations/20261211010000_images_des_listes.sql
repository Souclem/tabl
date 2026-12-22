-- ============================================================
--  Les images des listes (maquette « Listes, les images », 2026-12-11)
--
--  - `villes_photos` : la photo de chaque ville, la même pour tous. Elle
--    vient de Wikimedia Commons, cherchée une seule fois par la fonction
--    Edge `photo-de-ville` quand une ville apparaît dans Tabl. L'app la
--    lit, elle ne l'écrit jamais : sinon n'importe qui pourrait mettre
--    n'importe quelle image sur Paris.
--  - `listes.couverture` : les photos choisies par l'auteur d'une liste.
--  - `adresses_de_liste` : ce qu'une liste montre de chaque adresse.
-- ============================================================

-- ------------------------------------------------------------
--  La photo d'une ville
-- ------------------------------------------------------------
create table public.villes_photos (
  id uuid primary key default gen_random_uuid(),
  -- Le nom tel que l'écrit l'annuaire (`restaurants.ville`), et où elle
  -- est : deux villes peuvent avoir le même nom.
  ville text not null,
  latitude double precision not null,
  longitude double precision not null,
  -- Dans le bucket `villes` ; `null` : aucune photo libre trouvée (l'app
  -- montre son dessin, la fonction réessaiera plus tard).
  chemin text,
  -- À citer sous la photo : sa licence l'exige.
  auteur text,
  licence text,
  licence_url text,
  page_url text,
  cherchee_le timestamptz not null default now(),
  cree_le timestamptz not null default now(),
  constraint villes_photos_ville_longueur check (char_length(ville) <= 120),
  constraint villes_photos_chemin_longueur check (char_length(chemin) <= 200),
  constraint villes_photos_auteur_longueur check (char_length(auteur) <= 200),
  constraint villes_photos_licence_longueur check (char_length(licence) <= 60),
  constraint villes_photos_licence_url_longueur
    check (char_length(licence_url) <= 300),
  constraint villes_photos_page_url_longueur
    check (char_length(page_url) <= 600),
  constraint villes_photos_position_valide check (
    latitude between -90 and 90 and longitude between -180 and 180
  ),
  -- Une photo n'est jamais gardée sans sa licence.
  constraint villes_photos_creditee
    check (chemin is null or (auteur is not null and licence is not null))
);

create index villes_photos_par_ville on public.villes_photos (ville);

alter table public.villes_photos enable row level security;

grant select on public.villes_photos to authenticated;
grant select, insert, update, delete on public.villes_photos to service_role;

create policy "lire les photos des villes"
  on public.villes_photos for select
  to authenticated
  using (true);

-- Public : ce sont des photos libres. Aucune policy d'écriture : seule la
-- fonction Edge y dépose.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('villes', 'villes', true, 3145728, array['image/jpeg'])
on conflict (id) do nothing;

-- La fonction Edge lit où est le restaurant, pour reconnaître sa ville.
grant select (id, ville, latitude, longitude, prive)
  on public.restaurants to service_role;

-- ------------------------------------------------------------
--  Les photos choisies pour la couverture d'une liste
-- ------------------------------------------------------------
--  Des chemins du bucket `souvenirs`, la grande en premier ; vide : les
--  photos les plus aimées, choisies par l'app. Qui regarde la liste ne
--  voit que celles qu'il a le droit de voir : le stockage refuse les
--  autres.
alter table public.listes
  add column couverture text[] not null default '{}'
  constraint listes_couverture_longueur check (
    cardinality(couverture) <= 3
    and char_length(array_to_string(couverture, ',', '')) <= 900
  );

grant update (couverture) on public.listes to authenticated;

-- ------------------------------------------------------------
--  Ce qu'une liste montre de chaque adresse
-- ------------------------------------------------------------
--  Vu par moi, pour la liste de [p_profil] : la photo de son moment le
--  plus aimé là-bas, ses ressentis, et mes abonnements qui y sont allés.
--  Les moments sont choisis d'abord (les siens, ceux de mes abonnements),
--  puis passent par `peut_voir_souvenir` (docs/regles.md).
create function public.adresses_de_liste(p_profil uuid, p_restaurants uuid[])
returns table (
  restaurant_id uuid,
  categories text[],
  photo text,
  jaime integer,
  ressentis text[],
  proches integer,
  visages_pseudos text[],
  visages_photos text[],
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
           p.restaurant_id, p.photo_url, p.n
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
              order by pp.n desc, pp.d desc, p.id))[1:3] as photos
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
  select l.id, l.categories, ph.photo_url, coalesce(ph.n, 0),
         coalesce(si.ressentis, '{}'),
         coalesce(vi.proches, 0),
         coalesce(vi.pseudos, '{}'), coalesce(vi.photos, '{}'),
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
