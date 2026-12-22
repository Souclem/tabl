-- ============================================================
--  Deux mondes séparés, un seul interrupteur
-- ============================================================
--  Décision du propriétaire (2026-12-08) : Foursquare et Google sont deux
--  mondes complètement séparés. Chaque restaurant appartient au monde où
--  il a été créé : ceux d'un annuaire, ceux écrits à la main (« Pas dans
--  Tabl ? ») et les lieux personnels (« Chez moi », « Chez Mamy »…).
--  Rien n'est commun aux deux, sauf les comptes et les abonnements (ce
--  sont les mêmes personnes). En mode Google, on repart de zéro ; en
--  revenant à Foursquare, tout revient. Remplace le « commun aux deux »
--  de 20261208000000_sources_separees.
--
--  Un seul interrupteur pour toute l'app : la table `annuaire_actif`
--  (une ligne). La changer bascule tout le monde à la fois ; l'app la
--  relit à chaque lancement et à chaque retour au premier plan, pour
--  chercher dans le bon annuaire. L'en-tête `x-tabl-source` ne sert
--  plus. Basculer (tableau de bord Supabase, éditeur SQL) :
--
--    update public.annuaire_actif set source = 'google', change_le = now();
--
--  Tout ce qui existe aujourd'hui sans annuaire (écrit à la main,
--  personnel) appartient à Foursquare : c'est là qu'il a été créé.
-- ============================================================


-- ------------------------------------------------------------
--  L'interrupteur
-- ------------------------------------------------------------
create table public.annuaire_actif (
  id boolean primary key default true
    constraint annuaire_actif_une_seule_ligne check (id),
  source text not null default 'foursquare'
    constraint annuaire_actif_source_connue
      check (source in ('foursquare', 'google')),
  change_le timestamptz not null default now()
);

insert into public.annuaire_actif default values;

alter table public.annuaire_actif enable row level security;

-- Lisible sans compte : l'app choisit son annuaire dès le lancement.
-- Personne ne l'écrit depuis l'app : seul le propriétaire bascule.
grant select on public.annuaire_actif to anon, authenticated, service_role;

create policy "tout le monde lit l'annuaire actif"
  on public.annuaire_actif for select
  to anon, authenticated, service_role
  using (true);


-- ------------------------------------------------------------
--  Le monde en cours : celui de l'interrupteur
-- ------------------------------------------------------------
--  Dernière version : 20261208000000_sources_separees.sql (l'en-tête de
--  l'app). Même mode (security invoker) et mêmes droits.
create or replace function public.source_active()
returns text
language sql
stable
set search_path = ''
as $$
  select coalesce(
    (select a.source from public.annuaire_actif a),
    'foursquare'
  )
$$;


-- ------------------------------------------------------------
--  Chaque restaurant a son monde
-- ------------------------------------------------------------
--  `source` cesse d'être déduite du lien : elle devient une vraie
--  colonne, jamais vide, posée par la base à la création (le monde en
--  cours). L'app ne l'envoie pas et ne peut pas en choisir une autre.
alter table public.restaurants alter column source drop expression;

update public.restaurants set source = 'foursquare' where source is null;

alter table public.restaurants
  alter column source set default public.source_active(),
  alter column source set not null,
  -- Un lien vers un annuaire reste dans son monde.
  add constraint restaurants_source_du_lien check (
    (fsq_place_id is null or source = 'foursquare')
    and (lieu_google_id is null or source = 'google')
  );

drop policy "un seul annuaire a la fois" on public.restaurants;

create policy "un seul annuaire a la fois"
  on public.restaurants
  as restrictive for select
  to authenticated
  using (source = (select public.source_active()));

--  Créer : seulement dans le monde en cours (la valeur par défaut le
--  fait ; ceci refuse qu'on en envoie une autre).
create policy "creer dans le monde en cours"
  on public.restaurants
  as restrictive for insert
  to authenticated
  with check (source = (select public.source_active()));


-- ------------------------------------------------------------
--  Ce qui pointe vers un restaurant suit son monde
-- ------------------------------------------------------------
--  Dernière version : 20261208000000_sources_separees.sql.
create or replace function public.restaurant_de_l_annuaire(p_restaurant uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.restaurants r
    where r.id = p_restaurant
      and r.source = (select public.source_active())
  )
$$;

--  Lire, et maintenant écrire : rien ne vise un restaurant de l'autre
--  monde (un brouillon commencé avant la bascule n'y publie pas en
--  cachette ; l'app le dit en échec, on change de restaurant). Les
--  fonctions Edge (service_role) ne sont pas concernées.

drop policy "un seul annuaire a la fois" on public.souvenirs;
create policy "un seul annuaire a la fois"
  on public.souvenirs
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));

drop policy "un seul annuaire a la fois" on public.restaurants_sauvegardes;
create policy "un seul annuaire a la fois"
  on public.restaurants_sauvegardes
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));

drop policy "un seul annuaire a la fois" on public.listes_restaurants;
create policy "un seul annuaire a la fois"
  on public.listes_restaurants
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));

drop policy "un seul annuaire a la fois" on public.demandes_avis;
create policy "un seul annuaire a la fois"
  on public.demandes_avis
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));

drop policy "un seul annuaire a la fois" on public.table_propositions;
create policy "un seul annuaire a la fois"
  on public.table_propositions
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));

drop policy "un seul annuaire a la fois" on public.propositions_restaurant;
create policy "un seul annuaire a la fois"
  on public.propositions_restaurant
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));

drop policy "un seul annuaire a la fois" on public.infos_restaurants;
create policy "un seul annuaire a la fois"
  on public.infos_restaurants
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));

drop policy "un seul annuaire a la fois" on public.avis_infos;
create policy "un seul annuaire a la fois"
  on public.avis_infos
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));


-- ------------------------------------------------------------
--  Les fonctions qui lisent plusieurs restaurants ou moments
-- ------------------------------------------------------------
--  Chacune reprise mot pour mot de sa dernière version, avec son mode de
--  sécurité ; seul le filtre change : plus d'exception « sans source ».
--  Les fonctions de recherche (security invoker) suivent la RLS de
--  `restaurants` sans changer.

--  Dernière version : 20261208000000_sources_separees.sql.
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
      -- Le monde en cours seulement : tout restaurant a le sien.
      and r.source = (select public.source_active())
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

--  Dernière version : 20261208000000_sources_separees.sql.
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
  where r.source = (select public.source_active())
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

--  Dernière version : 20261208000000_sources_separees.sql.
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
      and r.source = (select public.source_active())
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

--  Dernière version : 20261208000000_sources_separees.sql.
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
        and r.source = (select public.source_active())),
    (select count(*)::integer from public.abonnements
      where suivi_id = p_profil and statut = 'accepte'),
    (select count(*)::integer from public.abonnements
      where suiveur_id = p_profil and statut = 'accepte');
$$;

