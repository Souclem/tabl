-- ============================================================
--  Deux annuaires séparés : Foursquare et Google
-- ============================================================
--  Décision du 2026-12-08 : l'annuaire des restaurants se choisit dans
--  l'app (`SOURCE_LIEUX`), et deux annuaires ne se mélangent jamais.
--  On ne relie pas un restaurant de Foursquare à son double chez Google
--  (rien de sûr pour le faire, sauf le nom) : ce sont deux restaurants.
--
--  - `restaurants` reste ce vers quoi tout pointe (moments, envies,
--    listes, propositions, fiche). Sa `source` se déduit de son lien :
--    `fsq_place_id` → foursquare, `lieu_google_id` → google, aucun →
--    saisi à la main ou personnel, commun aux deux (choix du
--    propriétaire).
--  - Foursquare : `lieux_reference`, l'annuaire copié dans la base (sa
--    licence le permet).
--  - Google : `lieux_google`, seulement l'identifiant de Google
--    (`place_id`, le seul qu'il permet de garder sans limite).
--  - L'app dit quel annuaire elle consulte par l'en-tête `x-tabl-source`
--    (`source_active()`, foursquare sans en-tête : les versions
--    installées ne changent pas). Ce qui vient de l'autre annuaire
--    disparaît partout : restaurants, moments (les siens compris),
--    envies, listes, propositions, avis, carte, compteurs, et la
--    recherche ne lit plus `lieux_reference` en mode Google.
--
--  Les fonctions qui partent d'un restaurant déjà ouvert (fiche,
--  classement, « Découvert par », badges) ne changent pas : on n'y
--  arrive que par un restaurant de l'annuaire en cours.
-- ============================================================


-- ------------------------------------------------------------
--  L'annuaire que l'app consulte
-- ------------------------------------------------------------
create function public.source_active()
returns text
language sql
stable
set search_path = ''
as $$
  select case
    nullif(current_setting('request.headers', true), '')::json ->> 'x-tabl-source'
    when 'google' then 'google'
    else 'foursquare'
  end
$$;

revoke execute on function public.source_active() from public, anon;
grant execute on function public.source_active() to authenticated, service_role;


-- ------------------------------------------------------------
--  Google : sa table
-- ------------------------------------------------------------
--  Un lieu de Google entre ici la première fois qu'il sert (publié, mis
--  en envie, proposé), avec son seul identifiant. `cree_par` sert à la
--  limite d'écriture.
create table public.lieux_google (
  id uuid primary key default gen_random_uuid(),
  place_id text not null,
  cree_par uuid default auth.uid()
    references public.profils (id) on delete set null,
  cree_le timestamptz not null default now(),
  constraint lieux_google_place_id_unique unique (place_id),
  constraint lieux_google_place_id_longueur
    check (char_length(place_id) <= 300)
);

create index lieux_google_auteur on public.lieux_google (cree_par, cree_le);

alter table public.lieux_google enable row level security;

grant select on public.lieux_google to authenticated;
grant insert (place_id) on public.lieux_google to authenticated;

create policy "lire les lieux google"
  on public.lieux_google for select
  to authenticated
  using (true);

create policy "ajouter un lieu google"
  on public.lieux_google for insert
  to authenticated
  with check (cree_par = auth.uid());


-- ------------------------------------------------------------
--  Restaurants : le lien vers Google, et la source qui s'en déduit
-- ------------------------------------------------------------
alter table public.restaurants
  add column lieu_google_id uuid
    references public.lieux_google (id) on delete restrict,
  -- Le même lieu de Google : un seul restaurant.
  add constraint restaurants_lieu_google_unique unique (lieu_google_id),
  add constraint restaurants_une_seule_source
    check (fsq_place_id is null or lieu_google_id is null);

alter table public.restaurants
  add column source text generated always as (
    case
      when lieu_google_id is not null then 'google'
      when fsq_place_id is not null then 'foursquare'
    end
  ) stored,
  add constraint restaurants_source_connue
    check (source in ('foursquare', 'google'));

create index restaurants_source on public.restaurants (source);


-- ------------------------------------------------------------
--  Rien de l'autre annuaire
-- ------------------------------------------------------------
--  Une policy restrictive par table : elle s'ajoute à celles qui
--  existent sans les réécrire.
create policy "un seul annuaire a la fois"
  on public.restaurants
  as restrictive for select
  to authenticated
  using (source is null or source = (select public.source_active()));

--  Pour les tables qui pointent vers un restaurant : une policy ne relit
--  pas `restaurants` directement (règle 42P17 évitée de toute façon,
--  mais la RLS de `restaurants` s'y ajouterait).
create function public.restaurant_de_l_annuaire(p_restaurant uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.restaurants r
    where r.id = p_restaurant
      and (r.source is null or r.source = public.source_active())
  )
$$;

revoke execute on function public.restaurant_de_l_annuaire(uuid) from public, anon;
grant execute on function public.restaurant_de_l_annuaire(uuid) to authenticated;

--  Les moments : la policy de lecture laisse toujours l'auteur voir les
--  siens ; ici, même les siens restent dans leur annuaire.
create policy "un seul annuaire a la fois"
  on public.souvenirs
  as restrictive for select
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id));

create policy "un seul annuaire a la fois"
  on public.restaurants_sauvegardes
  as restrictive for select
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id));

create policy "un seul annuaire a la fois"
  on public.listes_restaurants
  as restrictive for select
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id));

create policy "un seul annuaire a la fois"
  on public.demandes_avis
  as restrictive for select
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id));

create policy "un seul annuaire a la fois"
  on public.table_propositions
  as restrictive for select
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id));

create policy "un seul annuaire a la fois"
  on public.propositions_restaurant
  as restrictive for select
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id));

create policy "un seul annuaire a la fois"
  on public.infos_restaurants
  as restrictive for select
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id));

create policy "un seul annuaire a la fois"
  on public.avis_infos
  as restrictive for select
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id));


-- ------------------------------------------------------------
--  Les fonctions qui lisent plusieurs restaurants ou moments
-- ------------------------------------------------------------
--  Chacune reprise de sa dernière version, mot pour mot, avec son mode
--  de sécurité ; seul le filtre par annuaire s'ajoute. Les fonctions
--  `security invoker` (recherche) passent déjà par la RLS de
--  `restaurants` ; elles ne lisent plus `lieux_reference` en mode Google.

--  Dernière version : 20261207020000_identifie_voit_toujours.sql.
create or replace function public.peut_voir_souvenir(p_souvenir_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.souvenirs s
    join public.restaurants r on r.id = s.restaurant_id
    where s.id = p_souvenir_id
      -- L'annuaire en cours seulement (un lieu saisi à la main ou
      -- personnel n'a pas de source : commun aux deux).
      and (r.source is null or r.source = public.source_active())
      and (
        -- Auteur : toujours, quel que soit le statut (brouillon inclus).
        s.auteur_id = auth.uid()
        -- Identifié (« Avec qui ») : il voit toujours le moment publié,
        -- quelle que soit l'audience, exclusion comprise ; jamais à
        -- travers un blocage. Lu à chaque fois : retirer le tag le rend
        -- à l'audience choisie, sans rien recopier.
        or (
          s.statut = 'publie'
          and not public.bloque_avec(s.auteur_id)
          and exists (
            select 1 from public.souvenirs_amis_tagues t
            where t.souvenir_id = s.id and t.profil_id = auth.uid()
          )
        )
        or (
          s.statut = 'publie'
          -- Un blocage, dans un sens ou dans l'autre, ferme tout.
          and not public.bloque_avec(s.auteur_id)
          -- Une exclusion l'emporte sur tout le reste.
          and not (
            s.visibilite = 'sauf'
            and exists (
              select 1 from public.souvenirs_audience au
              where au.souvenir_id = s.id and au.profil_id = auth.uid()
            )
          )
          and (
            -- "Tout le monde" (avec ou sans exclusions) : les abonnés
            -- acceptés si le profil est privé, tout le monde sinon.
            (
              s.visibilite in ('tout_le_monde', 'sauf')
              and (
                public.abonnement_accepte(s.auteur_id)
                or exists (
                  select 1 from public.profils p
                  where p.id = s.auteur_id and not p.est_prive
                )
              )
            )
            -- "Seulement…" : personne choisie nommément.
            or (
              s.visibilite = 'seulement'
              and exists (
                select 1 from public.souvenirs_audience au
                where au.souvenir_id = s.id and au.profil_id = auth.uid()
              )
            )
            -- Table associée : membre actif, y compris arrivé après la
            -- publication.
            or exists (
              select 1
              from public.associations_experience_table a
              join public.membres_table m
                on m.table_id = a.table_id
                and m.profil_id = auth.uid()
                and m.statut = 'active'
              where a.souvenir_id = s.id
            )
          )
        )
      )
  );
$$;

--  Dernière version : 20261207020000_identifie_voit_toujours.sql.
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
  -- D'abord les candidats, du plus récent au plus ancien : mes moments,
  -- ceux de mes suivis, les « Seulement… » qui me sont adressés, et ceux
  -- où l'on m'a identifié (je les vois toujours, 2026-12-07).
  -- Matérialisés exprès : sinon le planificateur, qui croit
  -- `peut_voir_souvenir` bon marché, l'appelle sur toute la table avant
  -- ce filtre (3,6 s mesurées au lieu de 30 ms).
  candidats as materialized (
    select s.*
    from public.souvenirs s
    where s.statut = 'publie'
      and not s.est_souvenir
      and (
        s.auteur_id = (select id from moi)
        or s.auteur_id in (
          select a.suivi_id from public.abonnements a
          where a.suiveur_id = (select id from moi) and a.statut = 'accepte'
        )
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
        or exists (
          select 1 from public.souvenirs_amis_tagues t
          where t.souvenir_id = s.id and t.profil_id = (select id from moi)
        )
      )
    order by s.cree_le desc, s.id
  )
  -- Puis la règle de visibilité, la même que partout, lue dans cet ordre
  -- et seulement jusqu'à en avoir assez : pas de tri ici, qui obligerait
  -- à la vérifier sur tous les candidats (l'app retrie ce qu'elle reçoit).
  select c.*
  from candidats c
  -- Mes moments aussi : seulement ceux de l'annuaire en cours.
  where public.restaurant_de_l_annuaire(c.restaurant_id)
    and (c.auteur_id = (select id from moi) or public.peut_voir_souvenir(c.id))
  limit least(greatest(p_limite, 1), 200);
$$;

--  Dernière version : 20261207010000_carte_plusieurs_proches.sql.
create or replace function public.lieux_carte(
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
  p_personnes uuid[] default null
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
        -- ne la suis pas, ou de quelques proches (le filtre « Des
        -- proches ») : leurs moments passent ensuite par la même règle
        -- de visibilité que tout le reste (`peut_voir_souvenir`).
        or s.auteur_id = p_personne
        or s.auteur_id = any (p_personnes)
      )
      and r.latitude between p_sud and p_nord
      and r.longitude between p_ouest and p_est
      and (p_categories is null or r.categories && p_categories)
      and (p_depuis is null or s.date_visite >= p_depuis)
      and (p_personne is null or s.auteur_id = p_personne)
      and (p_personnes is null or s.auteur_id = any (p_personnes))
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
  where (r.source is null or r.source = (select public.source_active()))
    and r.latitude between p_sud and p_nord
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
  order by e.restaurant_id is not null desc,
           coalesce(x.amis, 0) desc,
           coalesce(x.visites, 0) desc,
           coalesce(x.coups_de_coeur, 0) desc,
           r.id
  limit least(greatest(p_limite, 1), 5000);
$$;

--  Dernière version : 20261201010000_apercu_carte.sql.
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
      and (r.source is null or r.source = (select public.source_active()))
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

--  Dernière version : 20261026040000_lieux_personnels.sql.
create or replace function public.rechercher_lieux(
  p_texte text,
  p_latitude double precision default null,
  p_longitude double precision default null,
  p_limite integer default 8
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
  distance_m double precision
)
language sql
stable
set search_path = public, extensions
as $$
  with q as (
    select lower(unaccent(trim(p_texte))) as t
  ),
  candidats as (
    select r.id as restaurant_id, r.fsq_place_id, r.nom, r.adresse, r.ville,
           r.latitude, r.longitude, r.categories,
           greatest(word_similarity(q.t, r.nom_recherche),
                    (word_similarity(q.t, r.nom_recherche)
                     + word_similarity(r.nom_recherche, q.t)) / 2,
                    similarity(q.t, r.nom_recherche)) + 0.05 as score
    from public.restaurants r, q
    where length(q.t) >= 2
      -- Jamais un lieu personnel : ses propres lieux sont proposés à
      -- part par l'app, ceux des autres ne regardent personne.
      and not r.prive
      and (q.t <% r.nom_recherche or r.nom_recherche % q.t)
    union all
    select null, l.fsq_place_id, l.nom, l.adresse, l.ville,
           l.latitude, l.longitude, l.categories,
           greatest(word_similarity(q.t, l.nom_recherche),
                    (word_similarity(q.t, l.nom_recherche)
                     + word_similarity(l.nom_recherche, q.t)) / 2,
                    similarity(q.t, l.nom_recherche))
             - case when l.rafraichi_le < date '2023-01-01' then 0.1 else 0 end
    from public.lieux_reference l, q
    where length(q.t) >= 2
      and (q.t <% l.nom_recherche or l.nom_recherche % q.t)
      and not exists (
        select 1 from public.restaurants r where r.fsq_place_id = l.fsq_place_id
      )
      -- L'annuaire Foursquare, seulement quand c'est lui qu'on consulte.
      and public.source_active() = 'foursquare'
  ),
  avec_distance as (
    select c.*,
      case when p_latitude is null or c.latitude is null then null
      else 6371000 * 2 * asin(sqrt(
        power(sin(radians(c.latitude - p_latitude) / 2), 2)
        + cos(radians(p_latitude)) * cos(radians(c.latitude))
          * power(sin(radians(c.longitude - p_longitude) / 2), 2)
      )) end as distance_m
    from candidats c
  )
  select restaurant_id, fsq_place_id, nom, adresse, ville, latitude, longitude,
         categories, distance_m
  from avec_distance
  -- Pertinence d'abord (par paliers, pour que la proximité départage
  -- les noms aussi ressemblants), puis le plus proche.
  order by round((score * 10)::numeric) desc, distance_m asc nulls last, score desc
  limit least(greatest(p_limite, 1), 20);
$$;

--  Dernière version : 20261026010000_lieux_proches.sql.
create or replace function public.lieux_proches(
  p_latitude double precision,
  p_longitude double precision,
  p_rayon_m double precision default 250,
  p_limite integer default 8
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
  distance_m double precision
)
language sql
stable
set search_path = public
as $$
  with carre as (
    select least(greatest(p_rayon_m, 10), 2000) as rayon,
           least(greatest(p_rayon_m, 10), 2000) / 111320.0 as dlat,
           least(greatest(p_rayon_m, 10), 2000)
             / (111320.0 * greatest(cos(radians(p_latitude)), 0.01)) as dlng
  ),
  candidats as (
    select r.id as restaurant_id, r.fsq_place_id, r.nom, r.adresse, r.ville,
           r.latitude, r.longitude, r.categories
    from public.restaurants r, carre c
    where r.latitude between p_latitude - c.dlat and p_latitude + c.dlat
      and r.longitude between p_longitude - c.dlng and p_longitude + c.dlng
    union all
    select null, l.fsq_place_id, l.nom, l.adresse, l.ville,
           l.latitude, l.longitude, l.categories
    from public.lieux_reference l, carre c
    where l.latitude between p_latitude - c.dlat and p_latitude + c.dlat
      and l.longitude between p_longitude - c.dlng and p_longitude + c.dlng
      and not exists (
        select 1 from public.restaurants r where r.fsq_place_id = l.fsq_place_id
      )
      -- L'annuaire Foursquare, seulement quand c'est lui qu'on consulte.
      and public.source_active() = 'foursquare'
  ),
  avec_distance as (
    select ca.*,
      6371000 * 2 * asin(sqrt(
        power(sin(radians(ca.latitude - p_latitude) / 2), 2)
        + cos(radians(p_latitude)) * cos(radians(ca.latitude))
          * power(sin(radians(ca.longitude - p_longitude) / 2), 2)
      )) as distance_m
    from candidats ca
  )
  select restaurant_id, fsq_place_id, nom, adresse, ville, latitude, longitude,
         categories, distance_m
  from avec_distance, carre c
  where distance_m <= c.rayon
  order by distance_m
  limit least(greatest(p_limite, 1), 20);
$$;

--  Dernière version : 20261203030000_lieux_zone_groupes.sql.
create or replace function public.lieux_zone(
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
      -- L'annuaire Foursquare, seulement quand c'est lui qu'on consulte.
      and public.source_active() = 'foursquare'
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

--  Dernière version : 20261020000000_compteurs_profil.sql.
create or replace function public.compteurs_profil(p_profil uuid)
returns table (moments integer, abonnes integer, abonnements integer)
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select count(*)::integer from public.souvenirs s
      join public.restaurants r on r.id = s.restaurant_id
      where s.auteur_id = p_profil and s.statut = 'publie'
        and (r.source is null or r.source = public.source_active())),
    (select count(*)::integer from public.abonnements
      where suivi_id = p_profil and statut = 'accepte'),
    (select count(*)::integer from public.abonnements
      where suiveur_id = p_profil and statut = 'accepte');
$$;

--  Dernière version : 20261203010000_fiabilite.sql.
create or replace function public.ecriture_permise(p_quoi text)
returns boolean
language sql
volatile
security definer
set search_path = public
as $$
  select case p_quoi
    when 'commentaires' then (
      select count(*) < 30 from public.commentaires
      where auteur_id = auth.uid()
        and cree_le > now() - interval '10 minutes'
    )
    when 'reactions' then (
      select count(*) < 120 from public.reactions
      where profil_id = auth.uid()
        and cree_le > now() - interval '10 minutes'
    )
    when 'commentaires_reactions' then (
      select count(*) < 120 from public.commentaires_reactions
      where profil_id = auth.uid()
        and cree_le > now() - interval '10 minutes'
    )
    when 'abonnements' then (
      select count(*) < 50 from public.abonnements
      where suiveur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'demandes_avis' then (
      select count(*) < 30 from public.demandes_avis
      where demandeur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'retours' then (
      select count(*) filter (where cree_le > now() - interval '1 hour') < 5
         and count(*) < 20
      from public.retours
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 day'
    )
    when 'restaurants' then (
      select count(*) < 20 from public.restaurants
      where cree_par = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'lieux_google' then (
      select count(*) < 20 from public.lieux_google
      where cree_par = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'souvenirs' then (
      select count(*) < 100 from public.souvenirs
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'infos_restaurants' then (
      select count(*) < 30 from public.infos_restaurants
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'avis_infos' then (
      select count(*) < 200 from public.avis_infos
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'propositions_restaurant' then (
      select count(*) < 30 from public.propositions_restaurant
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    -- Les fichiers déposés : le premier dossier du chemin est toujours
    -- celui de l'auteur (policies de dépôt de chaque bucket).
    when 'fichiers' then (
      select count(*) filter (where created_at > now() - interval '1 hour') < 200
         and count(*) < 600
      from storage.objects
      where bucket_id in ('souvenirs', 'instants', 'avatars', 'retours')
        and name like auth.uid()::text || '/%'
        and created_at > now() - interval '1 day'
    )
    else false
  end
$$;


-- ------------------------------------------------------------
--  Pas d'écriture sans fin
-- ------------------------------------------------------------
create policy "pas d'ecriture sans fin" on public.lieux_google
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('lieux_google')
  );
