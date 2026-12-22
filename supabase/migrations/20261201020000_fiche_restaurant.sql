-- ============================================================
--  La fiche d'un restaurant (décision du 2026-12-01, maquette « 39a ») :
--  ce que chacun y a vu, et sa place parmi tous ceux qui y sont allés.
-- ============================================================

-- ------------------------------------------------------------
--  1. Ce qu'on a vu : une réponse par personne et par restaurant, qu'on
--  peut refaire. `montrees` : les cases qui lui ont été proposées ;
--  `vues` : celles cochées. Sans `montrees`, on ne saurait pas faire la
--  différence entre « pas vu » et « pas demandé ».
--
--  Avec qui on y était (enfants, fauteuil, en amoureux…) ne sert qu'à
--  choisir les cases : ça reste sur le téléphone, jamais ici.
-- ------------------------------------------------------------
create table public.infos_restaurants (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  auteur_id uuid not null default auth.uid()
    references public.profils (id) on delete cascade,
  -- Le prix d'un plat principal, de 1 (moins de 15 €) à 4 (plus de 35 €).
  prix smallint,
  montrees text[] not null default '{}',
  vues text[] not null default '{}',
  repondu_le date not null default current_date,
  cree_le timestamptz not null default now(),
  constraint infos_restaurants_une_par_personne unique (restaurant_id, auteur_id),
  constraint infos_restaurants_prix check (prix between 1 and 4),
  constraint infos_restaurants_montrees_longueur check (
    cardinality(montrees) <= 60
    and char_length(array_to_string(montrees, ',', '')) <= 1500
  ),
  constraint infos_restaurants_vues_longueur check (
    cardinality(vues) <= 60
    and char_length(array_to_string(vues, ',', '')) <= 1500
  ),
  -- On ne coche que ce qui a été proposé.
  constraint infos_restaurants_vues_montrees check (vues <@ montrees)
);

create index infos_restaurants_auteur_recents
  on public.infos_restaurants (auteur_id, cree_le);

alter table public.infos_restaurants enable row level security;

grant select, delete on public.infos_restaurants to authenticated;
grant insert (restaurant_id, auteur_id, prix, montrees, vues, repondu_le)
  on public.infos_restaurants to authenticated;
-- `restaurant_id` et `auteur_id` : l'app enregistre par « upsert », qui
-- les récrit à l'identique ; les policies les tiennent.
grant update (restaurant_id, auteur_id, prix, montrees, vues, repondu_le)
  on public.infos_restaurants to authenticated;

-- Y être allé : un moment publié, dans un restaurant (jamais un lieu
-- personnel).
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
      and not r.prive
  )
$$;

revoke execute on function public.suis_alle_au_restaurant(uuid) from public, anon;
grant execute on function public.suis_alle_au_restaurant(uuid) to authenticated;

-- Une réponse ne se lit que par son auteur : les autres n'en voient que
-- des comptes (`infos_du_restaurant`).
create policy "voir sa reponse"
  on public.infos_restaurants for select to authenticated
  using (auteur_id = auth.uid());
create policy "repondre ou l'on est alle"
  on public.infos_restaurants for insert to authenticated
  with check (
    auteur_id = auth.uid()
    and repondu_le between current_date - 1 and current_date + 1
    and public.suis_alle_au_restaurant(restaurant_id)
  );
create policy "refaire sa reponse"
  on public.infos_restaurants for update to authenticated
  using (auteur_id = auth.uid())
  with check (
    auteur_id = auth.uid()
    and repondu_le between current_date - 1 and current_date + 1
    and public.suis_alle_au_restaurant(restaurant_id)
  );
create policy "retirer sa reponse"
  on public.infos_restaurants for delete to authenticated
  using (auteur_id = auth.uid());

-- Pas d'écriture sans fin (dernière version : 20261125000000, plus un cas).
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

revoke execute on function public.ecriture_permise(text) from public, anon;
grant execute on function public.ecriture_permise(text) to authenticated;

create policy "pas d'ecriture sans fin" on public.infos_restaurants
  as restrictive for insert to authenticated
  with check (public.ecriture_permise('infos_restaurants'));

-- ------------------------------------------------------------
--  2. Ce que tous ont vu, en comptes : pour chaque case, combien l'ont
--  cochée (`oui`) sur combien à qui elle a été proposée (`sur`) ; pour le
--  prix d'un plat, une ligne par tranche (`prix_1`…`prix_4`).
--
--  Jamais qui. Et rien tant que trois personnes ne l'ont pas coché (ou
--  donné le prix) : à une ou deux, on devinerait de qui ça vient. Ce qui
--  est assez sûr pour être affiché se décide dans l'app
--  (`services/restaurants/infos_restaurant.dart`). Une réponse de plus de
--  deux ans ne compte plus : une terrasse ferme, un prix monte.
-- ------------------------------------------------------------
create or replace function public.infos_du_restaurant(p_restaurant uuid)
returns table (info text, oui integer, sur integer)
language sql
stable
security definer
set search_path = public
as $$
  with reponses as materialized (
    select montrees, vues, prix
    from public.infos_restaurants
    where restaurant_id = p_restaurant
      and repondu_le > current_date - interval '2 years'
  ),
  cases as (
    select m.info,
           count(*) filter (where m.info = any (r.vues))::int as oui,
           count(*)::int as sur
    from reponses r
    cross join lateral (select distinct unnest(r.montrees) as info) m
    group by m.info
  ),
  prix as (
    select 'prix_' || r.prix as info,
           count(*)::int as oui,
           (sum(count(*)) over ())::int as sur
    from reponses r
    where r.prix is not null
    group by r.prix
  )
  select c.info, c.oui, c.sur from cases c where c.oui >= 3
  union all
  select p.info, p.oui, p.sur from prix p where p.sur >= 3
$$;

revoke execute on function public.infos_du_restaurant(uuid) from public, anon;
grant execute on function public.infos_du_restaurant(uuid) to authenticated;

-- ------------------------------------------------------------
--  3. La place de mes proches (et la mienne) parmi tous ceux qui y sont
--  allés, dans toute l'app, par nombre de visites. Demandé par le
--  propriétaire du projet (2026-12-01).
--
--  Une visite compte quand je peux la voir (`peut_voir_souvenir`) ou
--  qu'elle est « Tout le monde » (ou « Sauf… » qui ne m'exclut pas) :
--  comme `lieux_reseau_etendu`, les comptes privés que je ne suis pas sont
--  comptés sans être montrés. Jamais un « Seulement… » qui ne m'est pas
--  adressé, un compte bloqué dans un sens ou dans l'autre, ni un lieu
--  personnel. Seulement les moments : un souvenir (`est_souvenir`, un
--  repas ajouté après coup) ne compte pas, ce serait de la triche
--  (décision du 2026-12-02).
--
--  Ne rend une ligne que pour moi et mes abonnements : `rang` (ex æquo
--  compris : deux premiers, puis troisième), `jusqua` (combien de
--  personnes y sont allées au moins autant), `total`. Les autres ne sont
--  qu'un nombre.
--
--  Les candidats d'abord, dans un CTE matérialisé, puis
--  `peut_voir_souvenir` sur les seuls « Seulement… » de mon réseau.
-- ------------------------------------------------------------
create or replace function public.classement_restaurant(p_restaurant uuid)
returns table (
  personne uuid,
  visites integer,
  rang integer,
  jusqua integer,
  total integer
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
  bloques as materialized (
    select b.bloque_id as id from public.blocages b
    where b.bloqueur_id = (select id from moi)
    union
    select b.bloqueur_id from public.blocages b
    where b.bloque_id = (select id from moi)
  ),
  ici as materialized (
    select s.id, s.auteur_id, s.visibilite
    from public.souvenirs s
    join public.restaurants r on r.id = s.restaurant_id
    where s.restaurant_id = p_restaurant
      and s.statut = 'publie'
      and not s.est_souvenir
      and not r.prive
      and s.auteur_id not in (select id from bloques)
  ),
  ouverts as (
    select i.id, i.auteur_id
    from ici i
    where i.auteur_id = (select id from moi)
       or i.visibilite = 'tout_le_monde'
       or (
         i.visibilite = 'sauf'
         and not exists (
           select 1 from public.souvenirs_audience au
           where au.souvenir_id = i.id and au.profil_id = (select id from moi)
         )
       )
  ),
  choisis as materialized (
    select i.id, i.auteur_id
    from ici i
    where i.auteur_id in (select id from suivis)
      and i.visibilite = 'seulement'
  ),
  comptes as (
    select auteur_id from ouverts
    union all
    select auteur_id from choisis c where public.peut_voir_souvenir(c.id)
  ),
  personnes as (
    select auteur_id, count(*)::int as visites
    from comptes
    group by auteur_id
  ),
  classees as (
    select auteur_id,
           visites,
           (rank() over (order by visites desc))::int as rang,
           (count(*) over (order by visites desc))::int as jusqua,
           (count(*) over ())::int as total
    from personnes
  )
  select c.auteur_id, c.visites, c.rang, c.jusqua, c.total
  from classees c
  where c.auteur_id = (select id from moi)
     or c.auteur_id in (select id from suivis)
$$;

revoke execute on function public.classement_restaurant(uuid) from public, anon;
grant execute on function public.classement_restaurant(uuid) to authenticated;
