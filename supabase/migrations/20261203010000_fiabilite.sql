-- ============================================================
--  La fiabilité de chacun (décision du 2026-12-02, revue le 2026-12-03 :
--  docs/decisions.md, « La fiabilité de chacun »). Sur une info affichée
--  de la fiche, ceux qui y sont allés disent « Je confirme » ou « Pas
--  d'accord ». Chaque avis franc est jugé par ce que les autres en
--  disaient à la même époque ; le score de chacun pèse ses réponses dans
--  les comptes d'une fiche.
--
--  Une lecture, jamais une règle qui écrit : les réponses des autres ne
--  quittent jamais la base, seuls des comptes en sortent. Le score se
--  garde la nuit, écrit par la fonction Edge `fiabilite` (code applicatif).
-- ============================================================

-- ------------------------------------------------------------
--  1. « Pas d'accord » : les infos auxquelles je dis non franchement.
--  Comme `vues`, toujours parmi `montrees` ; jamais à la fois vue et
--  contestée.
-- ------------------------------------------------------------
alter table public.infos_restaurants
  add column contre text[] not null default '{}',
  add constraint infos_restaurants_contre_longueur check (
    cardinality(contre) <= 60
    and char_length(array_to_string(contre, ',', '')) <= 1500
  ),
  add constraint infos_restaurants_contre_montrees check (contre <@ montrees),
  add constraint infos_restaurants_contre_ou_vues check (not (contre && vues));

grant insert (contre), update (contre) on public.infos_restaurants to authenticated;

-- ------------------------------------------------------------
--  2. Les réglages, ici seulement (et, pour l'affichage, en haut des
--  réglages de `services/restaurants/infos_restaurant.dart`). Changer un
--  nombre : une migration qui recrée cette fonction, rien d'autre.
-- ------------------------------------------------------------
create or replace function public.reglages_fiabilite()
returns table (
  -- Personnes pour qu'une info sorte de la base, et pour qu'un verdict
  -- soit rendu (vraie : oui ; fausse : contre), sans compter qui est jugé.
  personnes_min integer,
  -- Part des avis francs (oui + contre) qui rend une info fausse.
  part_contre numeric,
  -- Un « Pas d'accord » sur une info vraie ne compte contre soi que si
  -- les « Pas d'accord » (le sien compris) font au plus cette part.
  presque_seul numeric,
  -- Le score : (justes + justes_depart) / (jugees + jugees_depart).
  justes_depart integer,
  jugees_depart integer,
  -- Moins de réponses jugées : la réponse pèse `poids_nouveau`.
  jugees_pour_peser integer,
  poids_nouveau numeric,
  poids_min numeric,
  poids_max numeric,
  -- Une réponse plus ancienne ne compte plus, nulle part.
  duree interval,
  -- Un avis est jugé par ceux donnés dans cette fenêtre, avant ou après.
  fenetre interval,
  -- Dans les comptes d'une fiche, une réponse perd la moitié de son poids
  -- tous les `demi_vie_jours`.
  demi_vie_jours numeric,
  -- Ce qui dépend du moment (un midi calme, un samedi animé) : affiché,
  -- jamais jugé.
  infos_subjectives text[]
)
language sql
immutable
set search_path = public
as $$
  select 3, 0.5, 0.10, 3, 4, 5, 0.75, 0.1, 1.33,
         interval '2 years', interval '6 months', 182.5,
         array['calme', 'anime', 'musique', 'romantique', 'decontracte',
               'reservationConseillee', 'carteDesVins']
$$;

revoke execute on function public.reglages_fiabilite() from public, anon;
grant execute on function public.reglages_fiabilite() to authenticated;

-- ------------------------------------------------------------
--  3. Y être allé : un moment publié dans un restaurant. Plus un souvenir
--  (un repas ajouté après coup) : il ouvrait les réponses n'importe où, à
--  n'importe quel compte (dernière version : 20261201020000).
-- ------------------------------------------------------------
create or replace function public.suis_alle_au_restaurant(p_restaurant uuid)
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
    where s.restaurant_id = p_restaurant
      and s.auteur_id = auth.uid()
      and s.statut = 'publie'
      and not s.est_souvenir
      and not r.prive
  )
$$;

revoke execute on function public.suis_alle_au_restaurant(uuid) from public, anon;
grant execute on function public.suis_alle_au_restaurant(uuid) to authenticated;

-- ------------------------------------------------------------
--  4. Chaque avis franc donné, gardé : on ajoute, on ne change ni ne
--  retire jamais. Changer d'avis ou le retirer n'efface pas le premier,
--  qui reste jugé tel qu'il était. Une ligne par info, par sens et par
--  année au plus (l'app renvoie tous ses avis à chaque réponse).
-- ------------------------------------------------------------
create table public.avis_infos (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  auteur_id uuid not null default auth.uid()
    references public.profils (id) on delete cascade,
  info text not null,
  -- true : oui (cochée, confirmée) ; false : « Pas d'accord ».
  oui boolean not null,
  cree_le timestamptz not null default now(),
  annee integer generated always as
    (extract(year from (cree_le at time zone 'UTC'))::integer) stored,
  constraint avis_infos_info_longueur check (char_length(info) <= 40),
  constraint avis_infos_un_par_an unique (restaurant_id, auteur_id, info, oui, annee)
);

create index avis_infos_auteur_recents on public.avis_infos (auteur_id, cree_le);
create index avis_infos_info on public.avis_infos (restaurant_id, info, cree_le);

alter table public.avis_infos enable row level security;

grant select on public.avis_infos to authenticated;
grant insert (restaurant_id, info, oui) on public.avis_infos to authenticated;

create policy "voir ses avis"
  on public.avis_infos for select to authenticated
  using (auteur_id = auth.uid());
create policy "donner un avis ou l'on est alle"
  on public.avis_infos for insert to authenticated
  with check (
    auteur_id = auth.uid()
    and public.suis_alle_au_restaurant(restaurant_id)
  );
create policy "pas d'ecriture sans fin"
  on public.avis_infos as restrictive for insert to authenticated
  with check (public.ecriture_permise('avis_infos'));

-- Les réponses d'avant (déjà en base) : leur premier avis, à leur date.
insert into public.avis_infos (restaurant_id, auteur_id, info, oui, cree_le)
select i.restaurant_id, i.auteur_id, v.info, true, i.repondu_le::timestamptz
from public.infos_restaurants i
cross join lateral unnest(i.vues) as v (info)
on conflict do nothing;

-- Pas d'écriture sans fin (dernière version : 20261203000000, plus un cas).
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
--  5. Une réponse ne dit oui ou « Pas d'accord » que si l'avis est gardé
--  (4) : personne n'échappe au jugement en écrivant seulement sa réponse.
-- ------------------------------------------------------------
create or replace function public.avis_gardes(
  p_restaurant uuid,
  p_vues text[],
  p_contre text[]
)
returns boolean
language sql
stable
set search_path = public
as $$
  select not exists (
    select 1
    from (
      select unnest(p_vues) as info, true as oui
      union
      select unnest(p_contre), false
    ) a
    where not exists (
      select 1
      from public.avis_infos x
      cross join public.reglages_fiabilite() r
      where x.restaurant_id = p_restaurant
        and x.auteur_id = auth.uid()
        and x.info = a.info
        and x.oui = a.oui
        and x.cree_le > now() - r.duree
    )
  )
$$;

revoke execute on function public.avis_gardes(uuid, text[], text[]) from public, anon;
grant execute on function public.avis_gardes(uuid, text[], text[]) to authenticated;

create policy "chaque avis franc est garde"
  on public.infos_restaurants as restrictive for insert to authenticated
  with check (public.avis_gardes(restaurant_id, vues, contre));
create policy "chaque avis franc est garde a nouveau"
  on public.infos_restaurants as restrictive for update to authenticated
  with check (public.avis_gardes(restaurant_id, vues, contre));

-- ------------------------------------------------------------
--  6. La fiabilité de quelques personnes : combien de leurs avis ont été
--  jugés, combien étaient justes, et le poids de leurs réponses.
--
--  Le premier avis franc de chacun sur une info d'un restaurant (hors
--  infos subjectives) est jugé par ce qu'en disaient les AUTRES dans les
--  6 mois autour (le dernier avis de chacun dans la fenêtre), chacun
--  comptant pour un. Verdict : vraie dès 3 oui et moins de la moitié de
--  contre ; fausse dès 3 contre et au moins la moitié ; sinon personne
--  n'est jugé. Puis :
--  - oui sur une vraie, contre sur une fausse : juste, sauf si au moins
--    3 autres l'avaient déjà dit avant (suivre ne rapporte rien) ;
--  - oui sur une fausse : faux ;
--  - contre sur une vraie : faux seulement presque seul (au plus 10 %
--    des avis francs, le sien compris), sinon pas jugé.
--  Un non faible (montrée, ni vue ni contestée) ne compte jamais.
--
--  Score = (justes + 3) / (jugées + 4) ; poids = score / 75 %, entre
--  0,1 et 1,33 ; 0,75 tant que moins de 5 réponses sont jugées.
--
--  Fermée à tous les comptes : la fiabilité d'un autre ne se lit pas.
-- ------------------------------------------------------------
create or replace function public.fiabilite_des(p_personnes uuid[])
returns table (personne_id uuid, justes integer, jugees integer, poids numeric)
language sql
stable
security definer
set search_path = public
as $$
  with r as (select * from public.reglages_fiabilite()),
  premiers as materialized (
    select distinct on (x.auteur_id, x.restaurant_id, x.info)
           x.auteur_id, x.restaurant_id, x.info, x.oui, x.cree_le
    from public.avis_infos x
    cross join r
    where x.auteur_id = any (p_personnes)
      and x.cree_le > now() - r.duree
      and not (x.info = any (r.infos_subjectives))
    order by x.auteur_id, x.restaurant_id, x.info, x.cree_le
  ),
  jugements as (
    select p.auteur_id, p.oui, v.oui_n, v.contre_n, d.deja
    from premiers p
    cross join r
    cross join lateral (
      select count(*) filter (where o.oui)::int as oui_n,
             count(*) filter (where not o.oui)::int as contre_n
      from (
        select distinct on (q.auteur_id) q.oui
        from public.avis_infos q
        where q.restaurant_id = p.restaurant_id
          and q.info = p.info
          and q.auteur_id <> p.auteur_id
          and q.cree_le between p.cree_le - r.fenetre and p.cree_le + r.fenetre
        order by q.auteur_id, q.cree_le desc
      ) o
    ) v
    cross join lateral (
      select count(distinct q.auteur_id)::int as deja
      from public.avis_infos q
      where q.restaurant_id = p.restaurant_id
        and q.info = p.info
        and q.auteur_id <> p.auteur_id
        and q.oui = p.oui
        and q.cree_le < p.cree_le
        and q.cree_le >= p.cree_le - r.fenetre
    ) d
  ),
  -- 1 : juste ; 0 : faux ; null : pas jugé.
  notes as (
    select j.auteur_id,
           case
             when j.oui_n >= r.personnes_min
                  and j.contre_n < r.part_contre * (j.oui_n + j.contre_n) then
               case
                 when j.oui and j.deja >= r.personnes_min then null
                 when j.oui then 1
                 when j.contre_n + 1
                      <= r.presque_seul * (j.oui_n + j.contre_n + 1) then 0
               end
             when j.contre_n >= r.personnes_min
                  and j.contre_n >= r.part_contre * (j.oui_n + j.contre_n) then
               case
                 when j.oui then 0
                 when j.deja >= r.personnes_min then null
                 else 1
               end
           end as juste
    from jugements j
    cross join r
  ),
  totaux as (
    select p.id,
           coalesce(sum(n.juste), 0)::int as justes,
           count(n.juste)::int as jugees
    from unnest(p_personnes) as p (id)
    left join notes n on n.auteur_id = p.id
    group by p.id
  )
  select t.id, t.justes, t.jugees,
         case
           when t.jugees < r.jugees_pour_peser then r.poids_nouveau
           else least(
             r.poids_max,
             greatest(
               r.poids_min,
               ((t.justes + r.justes_depart)::numeric
                 / (t.jugees + r.jugees_depart))
               / (r.justes_depart::numeric / r.jugees_depart)
             )
           )
         end
  from totaux t
  cross join r
$$;

revoke execute on function public.fiabilite_des(uuid[])
  from public, anon, authenticated;
grant execute on function public.fiabilite_des(uuid[]) to service_role;

-- ------------------------------------------------------------
--  7. Le score gardé : recalculé chaque nuit par la fonction Edge
--  `fiabilite` (clé de service), lu par la fiche. Une ligne de plus de deux
--  jours ne compte plus : la fiche recalcule elle-même, plus lentement.
-- ------------------------------------------------------------
create table public.fiabilites (
  profil_id uuid primary key references public.profils (id) on delete cascade,
  justes integer not null,
  jugees integer not null,
  poids numeric not null,
  calcule_le timestamptz not null default now()
);

alter table public.fiabilites enable row level security;

grant select, insert, update on public.fiabilites to service_role;
-- La fonction Edge parcourt `profils.id` : déjà permis (20261020030000).

-- ------------------------------------------------------------
--  8. Ce que tous ont vu (dernière version : 20261201020000), avec les
--  « Pas d'accord » et le poids de chacun : sa fiabilité, et une réponse
--  qui perd la moitié de son poids tous les 6 mois. `oui`, `sur`,
--  `contre` : des personnes ; `oui_fiables` : celles qui disent oui et
--  dont la fiabilité n'est pas tombée sous celle d'un nouveau venu ;
--  `*_poids` : pesés, au dixième. Toujours rien avant 3 « oui ».
-- ------------------------------------------------------------
drop function public.infos_du_restaurant(uuid);

create function public.infos_du_restaurant(p_restaurant uuid)
returns table (
  info text,
  oui integer,
  sur integer,
  contre integer,
  oui_fiables integer,
  oui_poids numeric,
  sur_poids numeric,
  contre_poids numeric
)
language sql
stable
security definer
set search_path = public
as $$
  with r as (select * from public.reglages_fiabilite()),
  reponses as materialized (
    select i.auteur_id, i.montrees, i.vues, i.contre, i.prix,
           power(0.5, (current_date - i.repondu_le) / r.demi_vie_jours) as fraicheur
    from public.infos_restaurants i
    cross join r
    where i.restaurant_id = p_restaurant
      and i.repondu_le > current_date - r.duree
  ),
  gardes as materialized (
    select f.profil_id as personne_id, f.poids
    from public.fiabilites f
    where f.profil_id in (select auteur_id from reponses)
      and f.calcule_le > now() - interval '2 days'
  ),
  poids as materialized (
    select g.personne_id, g.poids from gardes g
    union all
    select l.personne_id, l.poids
    from public.fiabilite_des(array(
      select auteur_id from reponses
      except
      select personne_id from gardes
    )) l
  ),
  cases as (
    select m.info,
           count(*) filter (where m.info = any (x.vues))::int as oui,
           count(*)::int as sur,
           count(*) filter (where m.info = any (x.contre))::int as contre,
           count(*) filter (
             where m.info = any (x.vues) and p.poids >= r.poids_nouveau
           )::int as oui_fiables,
           round(coalesce(sum(p.poids * x.fraicheur)
             filter (where m.info = any (x.vues)), 0), 1) as oui_poids,
           round(sum(p.poids * x.fraicheur), 1) as sur_poids,
           round(coalesce(sum(p.poids * x.fraicheur)
             filter (where m.info = any (x.contre)), 0), 1) as contre_poids
    from reponses x
    join poids p on p.personne_id = x.auteur_id
    cross join r
    cross join lateral (select distinct unnest(x.montrees) as info) m
    group by m.info
  ),
  prix as (
    select 'prix_' || x.prix as info,
           count(*)::int as oui,
           (sum(count(*)) over ())::int as sur
    from reponses x
    where x.prix is not null
    group by x.prix
  )
  select c.info, c.oui, c.sur, c.contre, c.oui_fiables,
         c.oui_poids, c.sur_poids, c.contre_poids
  from cases c
  cross join r
  where c.oui >= r.personnes_min
  union all
  select p.info, p.oui, p.sur, 0, p.oui, p.oui::numeric, p.sur::numeric, 0::numeric
  from prix p
  cross join r
  where p.sur >= r.personnes_min
$$;

revoke execute on function public.infos_du_restaurant(uuid) from public, anon;
grant execute on function public.infos_du_restaurant(uuid) to authenticated;
