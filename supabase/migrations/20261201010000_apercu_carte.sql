-- ============================================================
--  Un restaurant sur la carte : « Note 2026 » et quatre visages
--  (maquette 40a de l'Explorer, 2026-12-01)
-- ============================================================
--  `lieux_carte` et `lieux_reseau_etendu` rendent en plus le jour de chaque
--  ressenti (`ressentis_dates`, dans l'ordre de `ressentis` : mêmes lignes,
--  même tri), pour que l'app calcule la note de l'année, et un quatrième
--  visage. Rien de plus n'est montré : ce sont les moments qui donnaient
--  déjà leur ressenti, et un visage de plus parmi ceux qui comptaient déjà.
--
--  Le type rendu change : il faut les supprimer et les recréer (le reste est
--  leur dernière version, mot pour mot). Une app installée ignore la colonne
--  de plus, et montre trois visages.
-- ============================================================

drop function public.lieux_carte(
  double precision, double precision, double precision, double precision,
  uuid, uuid, text[], boolean, boolean, boolean, boolean, text, integer,
  date, text
);

create function public.lieux_carte(
  p_sud double precision,
  p_ouest double precision,
  p_nord double precision,
  p_est double precision,
  p_personne uuid default null,
  p_table uuid default null,
  p_categories text[] default null,
  p_mes_envies boolean default false,
  p_jamais_essaye boolean default false,
  p_coups_de_coeur boolean default false,
  p_la_ou_on_revient boolean default false,
  p_moment text default null,
  p_limite integer default 150,
  p_depuis date default null,
  p_mode text default 'cercle'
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
  amis integer,
  visites integer,
  coups_de_coeur integer,
  visite_par_moi boolean,
  est_envie boolean,
  ami_pseudo text,
  ami_photo text,
  amis_qui_reviennent integer,
  derniere_visite date,
  ressentis text[],
  photo text,
  visages_pseudos text[],
  visages_photos text[],
  mes_visites integer,
  ma_premiere_visite date,
  ma_derniere_visite date,
  ressentis_dates date[]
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
  -- Mes moments, mes abonnements, ce qui m'est adressé nommément
  -- (même règle que le Feed), et la personne demandée, dans la zone et
  -- les filtres…
  candidates as materialized (
    select s.id, s.restaurant_id, s.auteur_id, s.date_visite, s.emotion,
           s.photo_url,
           s.auteur_id = (select id from moi) as est_moi
    from public.souvenirs s
    join public.restaurants r on r.id = s.restaurant_id
    where s.statut = 'publie'
      and (
        s.auteur_id = (select id from moi)
        or s.auteur_id in (select suivi_id from suivis)
        -- « Seulement… » : ceux qui me sont adressés, nommément ou par une
        -- de mes Tables. Ceux des autres, la règle de visibilité les
        -- refuserait un par un (630 sur 791 dans une zone de Liège).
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
        -- La carte d'une personne précise (depuis son profil), même si je
        -- ne la suis pas : ses moments passent ensuite par la même règle
        -- de visibilité que tout le reste (`peut_voir_souvenir`).
        or s.auteur_id = p_personne
      )
      and r.latitude between p_sud and p_nord
      and r.longitude between p_ouest and p_est
      and (p_categories is null or r.categories && p_categories)
      and (p_depuis is null or s.date_visite >= p_depuis)
      and (p_personne is null or s.auteur_id = p_personne)
      and (p_moment is null or s.moment = p_moment)
      and (not p_coups_de_coeur or s.emotion = '😍')
      and (
        p_table is null
        or exists (
          select 1 from public.associations_experience_table a
          where a.souvenir_id = s.id and a.table_id = p_table
        )
      )
  ),
  -- …puis la règle de visibilité, la même que partout
  -- (`peut_voir_souvenir`), vérifiée seulement sur ces moments-là. Les
  -- miens, je les vois toujours.
  visites as materialized (
    select * from candidates c
    where c.est_moi or public.peut_voir_souvenir(c.id)
  ),
  -- Chaque proche, par lieu : combien de fois, et quand la dernière.
  par_ami as (
    select v.restaurant_id, v.auteur_id, count(*) as n,
           max(v.date_visite) as d
    from visites v
    where not v.est_moi
    group by v.restaurant_id, v.auteur_id
  ),
  resume as (
    select v.restaurant_id,
           count(distinct v.auteur_id) filter (where not v.est_moi)::int as amis,
           count(*)::int as visites,
           count(*) filter (where v.emotion = '😍')::int as coups_de_coeur,
           bool_or(v.est_moi) as visite_par_moi,
           max(v.date_visite) filter (where not v.est_moi) as derniere_visite,
           coalesce(
             array_agg(v.emotion order by v.date_visite desc, v.id)
               filter (where not v.est_moi and v.emotion is not null),
             '{}'
           ) as ressentis,
           -- Le jour de chacun, dans le même ordre.
           coalesce(
             array_agg(v.date_visite order by v.date_visite desc, v.id)
               filter (where not v.est_moi and v.emotion is not null),
             '{}'
           ) as ressentis_dates,
           (array_agg(v.photo_url order by v.date_visite desc, v.id)
              filter (where v.photo_url is not null))[1] as photo,
           count(*) filter (where v.est_moi)::int as mes_visites,
           min(v.date_visite) filter (where v.est_moi) as ma_premiere_visite,
           max(v.date_visite) filter (where v.est_moi) as ma_derniere_visite
    from visites v
    group by v.restaurant_id
  ),
  -- Les proches mis en avant : les plus fidèles, les plus récents à
  -- égalité ; et combien y sont retournés.
  visages as (
    select pa.restaurant_id,
           (array_agg(p.pseudo order by pa.n desc, pa.d desc, p.id))[1:4]
             as pseudos,
           (array_agg(coalesce(p.photo_url, '') order by pa.n desc, pa.d desc, p.id))[1:4]
             as photos,
           count(*) filter (where pa.n >= 2)::int as revenants
    from par_ami pa
    join public.profils p on p.id = pa.auteur_id
    group by pa.restaurant_id
  ),
  envies as (
    select e.restaurant_id
    from public.restaurants_sauvegardes e, moi
    where e.profil_id = moi.id
  ),
  -- Les lieux du mode : là où au moins un proche est allé (moi exclu),
  -- là où je suis allé moi-même (« Ma carte »), ou mes envies.
  choisis as (
    select x.restaurant_id
    from resume x
    where case coalesce(p_mode, 'cercle')
            when 'envies' then false
            when 'moi' then x.visite_par_moi
            else x.amis > 0
          end
    union
    select e.restaurant_id
    from envies e
    where p_mode = 'envies'
  )
  select r.id, r.fsq_place_id, r.nom, r.ville, r.quartier, r.adresse,
         r.latitude, r.longitude, r.categories,
         coalesce(x.amis, 0), coalesce(x.visites, 0),
         coalesce(x.coups_de_coeur, 0), coalesce(x.visite_par_moi, false),
         e.restaurant_id is not null,
         vi.pseudos[1], nullif(vi.photos[1], ''),
         coalesce(vi.revenants, 0),
         x.derniere_visite,
         coalesce(x.ressentis, '{}'),
         x.photo,
         coalesce(vi.pseudos, '{}'),
         coalesce(vi.photos, '{}'),
         coalesce(x.mes_visites, 0),
         x.ma_premiere_visite,
         x.ma_derniere_visite,
         coalesce(x.ressentis_dates, '{}')
  from choisis c
  join public.restaurants r on r.id = c.restaurant_id
  left join resume x on x.restaurant_id = r.id
  left join envies e on e.restaurant_id = r.id
  left join visages vi on vi.restaurant_id = r.id
  where r.latitude between p_sud and p_nord
    and r.longitude between p_ouest and p_est
    and (p_categories is null or r.categories && p_categories)
    and (not p_mes_envies or e.restaurant_id is not null)
    and (
      not p_jamais_essaye
      or not exists (
        select 1 from public.souvenirs s, moi
        where s.restaurant_id = r.id and s.auteur_id = moi.id
      )
    )
    -- Filtres portant sur les visites : il en faut au moins une qui
    -- corresponde (deux pour "là où on revient").
    and (
      (p_personne is null and p_table is null and p_moment is null
        and p_depuis is null and not p_coups_de_coeur
        and not p_la_ou_on_revient)
      or coalesce(x.visites, 0) >= case when p_la_ou_on_revient then 2 else 1 end
    )
  order by e.restaurant_id is not null desc,
           coalesce(x.amis, 0) desc,
           coalesce(x.visites, 0) desc,
           coalesce(x.coups_de_coeur, 0) desc,
           r.id
  limit least(greatest(p_limite, 1), 5000);
$$;

-- `security definer` : personne d'autre que les connectés.
revoke execute on function public.lieux_carte(
  double precision, double precision, double precision, double precision,
  uuid, uuid, text[], boolean, boolean, boolean, boolean, text, integer,
  date, text
) from public, anon;
grant execute on function public.lieux_carte(
  double precision, double precision, double precision, double precision,
  uuid, uuid, text[], boolean, boolean, boolean, boolean, text, integer,
  date, text
) to authenticated;

-- ------------------------------------------------------------
--  Le réseau étendu
-- ------------------------------------------------------------
drop function public.lieux_reseau_etendu(
  double precision, double precision, double precision, double precision,
  text[], integer
);

create function public.lieux_reseau_etendu(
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
  visages_photos text[],
  ressentis_dates date[]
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
           -- Le jour de chacun, dans le même ordre.
           coalesce(
             array_agg(c.date_visite order by c.date_visite desc, c.id)
               filter (where c.visible and c.emotion is not null),
             '{}'
           ) as ressentis_dates,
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
           (array_agg(p.pseudo order by pa.n desc, pa.d desc, p.id))[1:4]
             as pseudos,
           (array_agg(coalesce(p.photo_url, '') order by pa.n desc, pa.d desc, p.id))[1:4]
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
         coalesce(v.photos, '{}'),
         x.ressentis_dates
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
