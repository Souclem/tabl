-- Des requêtes plus légères (mesurées sur la vraie base le 2026-12-17 par
-- scripts/mesurer_requetes.py).
--
-- 20261217000000_carte_rapide avait réglé la règle de visibilité, mais la
-- carte restait à 2,5 s : Postgres prépare une fonction sans connaître ses
-- paramètres, et une suite de filtres facultatifs (« p_x is null or … »)
-- lui faisait croire qu'il ne resterait qu'une ligne. Il recalculait alors
-- les visages de tous les restaurants… pour chaque restaurant (734 fois).
--
--   * `lieux_carte`, `lieux_reseau_etendu` : les filtres facultatifs d'un
--     seul bloc (`case`), et les moments trouvés par leurs index, jamais
--     en parcourant ceux de toute l'app ;
--   * `restaurants_de_mes_abonnements` (les badges de la fiche) : la règle
--     de visibilité d'un coup, au lieu d'une fois par moment ;
--   * `fil_du_reseau` : ses moments trouvés par leurs index. 38 ms
--     aujourd'hui, mais dix fois plus dans une app vingt fois plus grande
--     (scripts/mesurer_croissance_pglite.mjs) ;
--   * `nombre_de_nouveautes` : la cloche, demandée chaque minute par
--     chaque app ouverte, en une requête qui rend un nombre (deux
--     requêtes, et dix notifications entières, avant).
--
-- La carte rend en plus le compte de chaque visage (`visages_ids`). Pour
-- le reste, aucune ne rend autre chose qu'avant : scripts/tester_visibilite_pglite.mjs.

-- ---------------------------------------------------------------- la carte

-- `visages_ids` en plus (une tête touchée ouvre le profil de la personne,
-- 2026-12-17) : ce qu'elle rend change, donc l'ancienne part d'abord. Les
-- apps installées ne lisent pas cette colonne de plus.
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
  visages_ids uuid[]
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
           s.photo_url, s.moment
    from auteurs au
    join public.souvenirs s on s.auteur_id = au.id
    where s.statut = 'publie'
    union all
    select s.id, s.restaurant_id, s.auteur_id, s.date_visite, s.emotion,
           s.photo_url, s.moment
    from adresses ad
    join public.souvenirs s on s.id = ad.id
    where s.statut = 'publie'
      and s.visibilite = 'seulement'
      and s.auteur_id not in (select id from auteurs)
  ),
  -- Dans la zone et les filtres…
  candidates as materialized (
    select s.id, s.restaurant_id, s.auteur_id, s.date_visite, s.emotion,
           s.photo_url,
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
         coalesce(vi.ids, '{}')
  from choisis c
  join public.restaurants r on r.id = c.restaurant_id
  left join resume x on x.restaurant_id = r.id
  left join envies e on e.restaurant_id = r.id
  left join visages vi on vi.restaurant_id = r.id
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

-- ------------------------------------------------------- le réseau étendu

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
  ressentis_dates date[],
  -- Le compte de chaque visage, dans le même ordre.
  visages_ids uuid[]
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
      and r.source = (select public.source_active())
      -- Les filtres d'un bloc, comme dans `lieux_carte`.
      and case when
        r.latitude between p_sud and p_nord
        and r.longitude between p_ouest and p_est
        and (p_categories is null or r.categories && p_categories)
      then true else false end
  ),
  -- Ce qui compte : ni un compte bloqué, ni un « Sauf… » qui m'exclut.
  -- Et ce que je peux voir en entier : la règle de partout.
  bloques as materialized (
    select b.bloque_id as id from public.blocages b
    where b.bloqueur_id = (select id from moi)
    union
    select b.bloqueur_id from public.blocages b
    where b.bloque_id = (select id from moi)
  ),
  visibles as materialized (
    select v.id
    from public.souvenirs_visibles(
      array(select c.id from candidats c)
    ) as v(id)
  ),
  comptes as materialized (
    select c.*, c.id in (select id from visibles) as visible
    from candidats c
    where c.auteur_id not in (select id from bloques)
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
  -- Les visages : seulement ceux dont je peux voir le moment ;
  -- matérialisés, comme dans `lieux_carte`.
  par_auteur as (
    select c.restaurant_id, c.auteur_id, count(*) as n,
           max(c.date_visite) as d
    from comptes c
    where c.visible
    group by c.restaurant_id, c.auteur_id
  ),
  visages as materialized (
    select pa.restaurant_id,
           (array_agg(p.pseudo order by pa.n desc, pa.d desc, p.id))[1:4]
             as pseudos,
           (array_agg(coalesce(p.photo_url, '') order by pa.n desc, pa.d desc, p.id))[1:4]
             as photos,
           (array_agg(p.id order by pa.n desc, pa.d desc, p.id))[1:4]
             as ids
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
         x.ressentis_dates,
         coalesce(v.ids, '{}')
  from resume x
  join public.restaurants r on r.id = x.restaurant_id
  left join visages v on v.restaurant_id = r.id
  order by x.personnes desc, x.derniere_visite desc nulls last, r.id
  limit least(greatest(p_limite, 1), 300);
$$;

revoke execute on function public.lieux_reseau_etendu(
  double precision, double precision, double precision, double precision,
  text[], integer
) from public, anon;
grant execute on function public.lieux_reseau_etendu(
  double precision, double precision, double precision, double precision,
  text[], integer
) to authenticated;

-- -------------------------------------------------- les badges d'une fiche

create or replace function public.restaurants_de_mes_abonnements()
returns table (
  restaurant uuid,
  venus integer,
  revenus integer,
  ressentis text[]
)
language sql
stable
security definer
set search_path = public
as $$
  with suivis as materialized (
    select a.suivi_id as id
    from public.abonnements a
    where a.suiveur_id = auth.uid()
      and a.statut = 'accepte'
  ),
  -- Les moments de mes abonnements, dans l'annuaire en cours.
  candidats as materialized (
    select s.id, s.auteur_id, s.restaurant_id, s.emotion
    from public.souvenirs s
    join public.restaurants r on r.id = s.restaurant_id
    where s.auteur_id in (select id from suivis)
      and s.statut = 'publie'
      and not s.est_souvenir
      and not r.prive
      and r.source = (select public.source_active())
  ),
  -- La règle de visibilité, la même que partout, d'un coup : un par un,
  -- la fiche de chaque restaurant attendait 1,2 s.
  visibles as materialized (
    select v.id
    from public.souvenirs_visibles(
      array(select c.id from candidats c)
    ) as v(id)
  ),
  vus as materialized (
    select c.* from candidats c
    where c.id in (select id from visibles)
  ),
  par_auteur as (
    select v.restaurant_id, v.auteur_id, count(*) as fois
    from vus v
    group by v.restaurant_id, v.auteur_id
  ),
  par_restaurant as (
    select
      p.restaurant_id,
      count(*)::int as venus,
      (count(*) filter (where p.fois >= 2))::int as revenus
    from par_auteur p
    group by p.restaurant_id
  ),
  ressentis as (
    select v.restaurant_id, array_agg(v.emotion order by v.id) as ressentis
    from vus v
    where v.emotion is not null
    group by v.restaurant_id
  )
  select
    pr.restaurant_id,
    pr.venus,
    pr.revenus,
    coalesce(re.ressentis, '{}')
  from par_restaurant pr
  left join ressentis re on re.restaurant_id = pr.restaurant_id
$$;

-- ---------------------------------------------------------------- le Fil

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
  auteurs as materialized (
    select moi.id from moi where moi.id is not null
    union
    select a.suivi_id from public.abonnements a, moi
    where a.suiveur_id = moi.id and a.statut = 'accepte'
  ),
  -- D'abord les candidats, du plus récent au plus ancien : mes moments,
  -- ceux de mes suivis, les « Seulement… » qui me sont adressés, et ceux
  -- où l'on m'a identifié (je les vois toujours, 2026-12-07). Chacun
  -- trouvé par son index : réunis par des « ou », Postgres relisait les
  -- moments de toute l'app à chaque ouverture du Fil.
  adresses as materialized (
    select t.souvenir_id as id, true as identifie
    from public.souvenirs_amis_tagues t
    where t.profil_id = (select id from moi)
    union all
    select au.souvenir_id, false
    from public.souvenirs_audience au
    where au.profil_id = (select id from moi)
    union all
    select a.souvenir_id, false
    from public.membres_table m
    join public.associations_experience_table a on a.table_id = m.table_id
    where m.profil_id = (select id from moi) and m.statut = 'active'
  ),
  proposes as (
    select s.id, s.auteur_id, s.restaurant_id, s.cree_le
    from auteurs au
    join public.souvenirs s on s.auteur_id = au.id
    where s.statut = 'publie' and not s.est_souvenir
    union
    select s.id, s.auteur_id, s.restaurant_id, s.cree_le
    from adresses ad
    join public.souvenirs s on s.id = ad.id
    where s.statut = 'publie' and not s.est_souvenir
      and (ad.identifie or s.visibilite = 'seulement')
  ),
  -- Matérialisés exprès : sinon le planificateur, qui croit
  -- `peut_voir_souvenir` bon marché, l'appelle avant ce tri (3,6 s
  -- mesurées au lieu de 30 ms).
  candidats as materialized (
    select p.* from proposes p
    order by p.cree_le desc, p.id
  ),
  -- Puis la règle de visibilité, la même que partout, lue dans cet ordre
  -- et seulement jusqu'à en avoir assez : pas de tri ici, qui obligerait
  -- à la vérifier sur tous les candidats (l'app retrie ce qu'elle reçoit).
  choisis as materialized (
    select c.id
    from candidats c
    -- Mes moments aussi : seulement ceux de l'annuaire en cours.
    where public.restaurant_de_l_annuaire(c.restaurant_id)
      and (c.auteur_id = (select id from moi) or public.peut_voir_souvenir(c.id))
    limit least(greatest(p_limite, 1), 200)
  )
  select s.*
  from choisis c
  join public.souvenirs s on s.id = c.id;
$$;

-- --------------------------------------------------------------- la cloche

-- Un paramètre de plus : l'ancienne part, sinon l'API ne saurait plus
-- laquelle choisir. Les apps installées l'appellent comme avant.
drop function public.mes_notifications(integer);

create function public.mes_notifications(
  p_limite integer default 80,
  p_depuis timestamptz default null
)
returns table (
  type text,
  acteur_id uuid,
  acteur_pseudo text,
  acteur_photo text,
  souvenir_id uuid,
  souvenir_photo text,
  restaurant_id uuid,
  restaurant_nom text,
  texte text,
  reponse text,
  demande_id uuid,
  commentaire_id uuid,
  cree_le timestamptz,
  restaurant_genre text
)
language sql
stable
security invoker
set search_path = public
as $$
  with moi as (select auth.uid() as id),
  evenements as (
    select 'demande_suivi' as type, a.suiveur_id as acteur_id,
           null::uuid as souvenir_id, null::uuid as restaurant_id,
           null::text as texte, null::text as reponse,
           null::uuid as demande_id, null::uuid as commentaire_id,
           a.cree_le
    from public.abonnements a, moi
    where a.suivi_id = moi.id and a.statut = 'en_attente'
    union all
    select 'nouvel_abonne', a.suiveur_id, null, null, null, null, null, null,
           coalesce(a.accepte_le, a.cree_le)
    from public.abonnements a, moi
    where a.suivi_id = moi.id and a.statut = 'accepte'
    union all
    select 'suivi_accepte', a.suivi_id, null, null, null, null, null, null,
           a.accepte_le
    from public.abonnements a, moi
    where a.suiveur_id = moi.id
      and a.statut = 'accepte'
      and a.accepte_le is not null
      and a.accepte_le > a.cree_le + interval '2 seconds'
    union all
    select 'reaction', r.profil_id, r.souvenir_id, null, null, null, null,
           null, r.cree_le
    from public.reactions r
    join public.souvenirs s on s.id = r.souvenir_id, moi
    where s.auteur_id = moi.id and r.profil_id <> moi.id
    union all
    -- Sur mon moment, sauf une réponse à mon propre commentaire (c'est
    -- une « reponse », juste en dessous).
    select 'commentaire', c.auteur_id, c.souvenir_id, null, c.texte, null,
           null, c.id, c.cree_le
    from public.commentaires c
    join public.souvenirs s on s.id = c.souvenir_id, moi
    where s.auteur_id = moi.id and c.auteur_id <> moi.id
      and not exists (
        select 1 from public.commentaires p
        where p.id = c.parent_id and p.auteur_id = moi.id
      )
    union all
    -- On a répondu à mon commentaire.
    select 'reponse', c.auteur_id, c.souvenir_id, null, c.texte, null, null,
           c.id, c.cree_le
    from public.commentaires c
    join public.commentaires p on p.id = c.parent_id, moi
    where p.auteur_id = moi.id and c.auteur_id <> moi.id
    union all
    -- On a aimé mon commentaire.
    select 'reaction_commentaire', r.profil_id, c.souvenir_id, null, c.texte,
           null, null, c.id, r.cree_le
    from public.commentaires_reactions r
    join public.commentaires c on c.id = r.commentaire_id, moi
    where c.auteur_id = moi.id and r.profil_id <> moi.id
    union all
    -- On me demande mon avis, et je n'ai pas encore répondu.
    select 'demande_avis', d.demandeur_id, null, d.restaurant_id,
           d.message, null, d.id, null, d.cree_le
    from public.demandes_avis d, moi
    where d.destinataire_id = moi.id and d.reponse is null
    union all
    -- On a répondu à ma demande.
    select 'avis_recu', d.destinataire_id, null, d.restaurant_id,
           d.mot, d.reponse, d.id, null, d.repondu_le
    from public.demandes_avis d, moi
    where d.demandeur_id = moi.id
      and d.reponse is not null
      and d.repondu_le is not null
    union all
    -- On me propose d'aller au restaurant (« On y va ? ») ; `texte` :
    -- quand (« ce_soir », « demain », « week_end », « plus_tard »).
    select 'proposition', pr.auteur_id, null, pr.restaurant_id, pr.quand,
           null, null, null, pr.cree_le
    from public.propositions_restaurant pr, moi
    where pr.destinataire_id = moi.id
    union all
    -- On a mangé chez moi. La RLS des moments s'applique (fonction
    -- security invoker) : hors de l'audience, je ne le sais pas.
    select 'chez_vous', s.auteur_id, s.id, null, null, null, null, null,
           s.cree_le
    from public.souvenirs s
    join public.restaurants lieu on lieu.id = s.restaurant_id, moi
    where lieu.hote_id = moi.id
      and s.auteur_id <> moi.id
      and s.statut = 'publie'
  )
  select e.type, e.acteur_id, p.pseudo, p.photo_url,
         e.souvenir_id, s.photo_url,
         coalesce(e.restaurant_id, s.restaurant_id), r.nom,
         e.texte, e.reponse, e.demande_id, e.commentaire_id, e.cree_le,
         r.genre
  from evenements e
  join public.profils p on p.id = e.acteur_id
  left join public.souvenirs s on s.id = e.souvenir_id
  left join public.restaurants r on r.id = coalesce(e.restaurant_id, s.restaurant_id)
  -- Postgres applique cette date dans chaque partie ci-dessus : les
  -- anciennes réactions ne sont pas lues pour compter les nouvelles.
  where e.cree_le > coalesce(p_depuis, '-infinity')
  order by e.cree_le desc
  limit least(greatest(p_limite, 1), 200);
$$;

revoke execute on function public.mes_notifications(integer, timestamptz) from public, anon;
grant execute on function public.mes_notifications(integer, timestamptz) to authenticated;

-- Combien de notifications depuis ma dernière visite, [p_max] au plus.
-- [p_types] : ceux que cette version de l'app sait afficher (un genre
-- ajouté plus tard ne doit pas allumer la cloche d'une app qui ne le
-- montre pas).
create function public.nombre_de_nouveautes(p_types text[], p_max integer default 10)
returns integer
language sql
stable
security invoker
set search_path = public
as $$
  select count(*)::int
  from public.mes_notifications(p_max, public.mes_notifications_vues_le()) n
  where n.type = any (p_types)
$$;

revoke execute on function public.nombre_de_nouveautes(text[], integer) from public, anon;
grant execute on function public.nombre_de_nouveautes(text[], integer) to authenticated;
