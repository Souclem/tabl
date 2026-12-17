-- « NEW » sur la carte : seulement les restaurants où mes proches sont
-- allés depuis que je les suis (demande du propriétaire, 2026-12-17).
--
-- Ajouter quelqu'un faisait apparaître d'un coup, en nouveaux, tous les
-- restaurants où il était allé avant. Le téléphone ne pouvait pas le
-- savoir : il ne voyait que des lieux qui arrivent. La base connaît la
-- date de l'abonnement : `lieux_carte` rend `arrivee_le`.
--
-- Sans filtre seulement : avec un filtre, les repas d'avant peuvent
-- manquer, et un lieu connu paraîtrait nouveau (l'app n'en tient pas
-- compte).

-- Ce qu'elle rend change, donc l'ancienne part d'abord. Les apps
-- installées ne lisent pas cette colonne de plus.
drop function public.lieux_carte(
  double precision, double precision, double precision, double precision,
  uuid, uuid, text[], boolean, boolean, boolean, boolean, text, integer,
  date, text, uuid[], uuid[]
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
  p_mode text default 'cercle',
  p_personnes uuid[] default null,
  p_restaurants uuid[] default null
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
  ressentis_dates date[],
  -- Le compte de chaque visage, dans le même ordre.
  visages_ids uuid[],
  -- Nouveau sur ma carte depuis ce jour-là ; `null` : il y était déjà.
  arrivee_le date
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
    select a.suivi_id, coalesce(a.accepte_le, a.cree_le) as depuis
    from public.abonnements a, moi
    where a.suiveur_id = moi.id and a.statut = 'accepte'
  ),
  -- Ceux dont je regarde les moments : moi, mes abonnements, et la
  -- personne demandée (depuis son profil, même si je ne la suis pas) ou
  -- quelques proches (le filtre « Des proches »).
  auteurs as materialized (
    select moi.id from moi where moi.id is not null
    union
    select suivi_id from suivis
    union
    select p_personne where p_personne is not null
    union
    select a.id from unnest(p_personnes) as a(id) where a.id is not null
  ),
  -- « Seulement… » : ceux qui me sont adressés, nommément ou par une de
  -- mes Tables. Ceux des autres, la règle de visibilité les refuserait un
  -- par un (630 sur 791 dans une zone de Liège).
  adresses as materialized (
    select au.souvenir_id as id
    from public.souvenirs_audience au
    where au.profil_id = (select id from moi)
    union
    select a.souvenir_id
    from public.membres_table m
    join public.associations_experience_table a on a.table_id = m.table_id
    where m.profil_id = (select id from moi) and m.statut = 'active'
  ),
  -- Les deux, trouvés par leurs index : jamais en parcourant les moments
  -- de toute l'app, qui grandissent avec elle.
  proposes as (
    select s.id, s.restaurant_id, s.auteur_id, s.date_visite, s.emotion,
           s.photo_url, s.moment, s.cree_le
    from auteurs au
    join public.souvenirs s on s.auteur_id = au.id
    where s.statut = 'publie'
    union all
    select s.id, s.restaurant_id, s.auteur_id, s.date_visite, s.emotion,
           s.photo_url, s.moment, s.cree_le
    from adresses ad
    join public.souvenirs s on s.id = ad.id
    where s.statut = 'publie'
      and s.visibilite = 'seulement'
      and s.auteur_id not in (select id from auteurs)
  ),
  -- Dans la zone et les filtres…
  candidates as materialized (
    select s.id, s.restaurant_id, s.auteur_id, s.date_visite, s.emotion,
           s.photo_url, s.cree_le,
           s.auteur_id = (select id from moi) as est_moi
    from proposes s
    join public.restaurants r on r.id = s.restaurant_id
    -- L'annuaire en cours seulement : la règle de visibilité refuserait
    -- les autres un par un, pour rien.
    where r.source = (select public.source_active())
      -- Les filtres, d'un bloc (`case`) : un par un, Postgres multiplie
      -- leurs chances entre elles, croit qu'il ne restera qu'une ligne, et
      -- recalcule alors les visages pour chaque restaurant (2,5 s).
      and case when
        r.latitude between p_sud and p_nord
        and r.longitude between p_ouest and p_est
        and (p_categories is null or r.categories && p_categories)
        and (p_depuis is null or s.date_visite >= p_depuis)
        and (p_personne is null or s.auteur_id = p_personne)
        and (p_personnes is null or s.auteur_id = any (p_personnes))
        and (p_restaurants is null or s.restaurant_id = any (p_restaurants))
        and (p_moment is null or s.moment = p_moment)
        and (not p_coups_de_coeur or s.emotion = '😍')
        and (
          p_table is null
          or exists (
            select 1 from public.associations_experience_table a
            where a.souvenir_id = s.id and a.table_id = p_table
          )
        )
      then true else false end
  ),
  -- …puis la règle de visibilité, la même que partout
  -- (`souvenirs_visibles`), d'un coup sur ces moments-là. Les miens, je
  -- les vois toujours.
  visibles as materialized (
    select v.id
    from public.souvenirs_visibles(
      array(select c.id from candidates c where not c.est_moi)
    ) as v(id)
  ),
  visites as materialized (
    select * from candidates c
    where c.est_moi or c.id in (select id from visibles)
  ),
  -- Chaque proche, par lieu : combien de fois, et quand la dernière.
  par_ami as (
    select v.restaurant_id, v.auteur_id, count(*) as n,
           max(v.date_visite) as d
    from visites v
    where not v.est_moi
    group by v.restaurant_id, v.auteur_id
  ),
  -- « NEW » : un lieu arrivé sur ma carte par un repas de quelqu'un que
  -- je suivais déjà, mangé et publié depuis. Un seul repas d'avant (ceux
  -- d'une personne que je viens d'ajouter), et le lieu n'est pas nouveau.
  -- Un moment qui m'est adressé par quelqu'un que je ne suis pas compte
  -- comme un repas de maintenant.
  arrivees as (
    select v.restaurant_id,
           case when bool_and(
             su.depuis is null
             or (v.date_visite >= su.depuis::date and v.cree_le >= su.depuis)
           ) then min(v.date_visite) end as le
    from visites v
    left join suivis su on su.suivi_id = v.auteur_id
    where not v.est_moi
    group by v.restaurant_id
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
  -- égalité ; et combien y sont retournés. Matérialisés : calculés une
  -- seule fois, quoi que croie le planificateur.
  visages as materialized (
    select pa.restaurant_id,
           (array_agg(p.pseudo order by pa.n desc, pa.d desc, p.id))[1:4]
             as pseudos,
           (array_agg(coalesce(p.photo_url, '') order by pa.n desc, pa.d desc, p.id))[1:4]
             as photos,
           (array_agg(p.id order by pa.n desc, pa.d desc, p.id))[1:4]
             as ids,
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
  -- là où je suis allé moi-même (« Ma carte »), ou mes envies. Une
  -- liste (« Voir sur la carte ») : tous ses restaurants, même là où
  -- aucun proche n'est allé.
  choisis as (
    select x.restaurant_id
    from resume x
    where p_restaurants is null
      and case coalesce(p_mode, 'cercle')
            when 'envies' then false
            when 'moi' then x.visite_par_moi
            else x.amis > 0
          end
    union
    select e.restaurant_id
    from envies e
    where p_restaurants is null and p_mode = 'envies'
    union
    select unnest(p_restaurants)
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
         coalesce(x.ressentis_dates, '{}'),
         coalesce(vi.ids, '{}'),
         ar.le
  from choisis c
  join public.restaurants r on r.id = c.restaurant_id
  left join resume x on x.restaurant_id = r.id
  left join envies e on e.restaurant_id = r.id
  left join visages vi on vi.restaurant_id = r.id
  left join arrivees ar on ar.restaurant_id = r.id
  where r.source = (select public.source_active())
    -- D'un bloc, comme plus haut.
    and case when
      r.latitude between p_sud and p_nord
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
        (p_personne is null and p_personnes is null and p_table is null
          and p_moment is null
          and p_depuis is null and not p_coups_de_coeur
          and not p_la_ou_on_revient)
        or coalesce(x.visites, 0) >= case when p_la_ou_on_revient then 2 else 1 end
      )
    then true else false end
  order by e.restaurant_id is not null desc,
           coalesce(x.amis, 0) desc,
           coalesce(x.visites, 0) desc,
           coalesce(x.coups_de_coeur, 0) desc,
           r.id
  limit least(greatest(p_limite, 1), 5000);
$$;

revoke execute on function public.lieux_carte(
  double precision, double precision, double precision, double precision,
  uuid, uuid, text[], boolean, boolean, boolean, boolean, text, integer,
  date, text, uuid[], uuid[]
) from public, anon;
grant execute on function public.lieux_carte(
  double precision, double precision, double precision, double precision,
  uuid, uuid, text[], boolean, boolean, boolean, boolean, text, integer,
  date, text, uuid[], uuid[]
) to authenticated;
