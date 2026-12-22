-- ============================================================
--  Bloquer un compte
-- ============================================================
--  Bloquer coupe tout, dans les deux sens, sans prévenir l'autre : ses
--  moments, ses commentaires et ses j'aime disparaissent de chez moi, et
--  les miens de chez lui. Il ne peut plus me suivre ni me taguer (moi non
--  plus, sans débloquer d'abord), ses demandes d'avis s'effacent, et on
--  ne se voit plus suggérés. L'app retire aussi les abonnements entre nous
--  deux, dans les deux sens.
--
--  Signaler n'a pas de table : un signalement est un message d'« Aide et
--  contact » de type 'signalement', recopié dans la feuille de l'équipe
--  comme les autres.
--
--  Chacun ne voit que ses propres blocages : personne ne sait qui l'a
--  bloqué. Le test dans les deux sens passe par `bloque_avec`, en security
--  definer (une policy ne relit jamais sa propre table, et la ligne de
--  l'autre m'est invisible).

create table public.blocages (
  id uuid primary key default gen_random_uuid(),
  bloqueur_id uuid not null references public.profils (id) on delete cascade,
  bloque_id uuid not null references public.profils (id) on delete cascade,
  cree_le timestamptz not null default now(),
  constraint blocage_unique unique (bloqueur_id, bloque_id),
  constraint blocage_pas_soi_meme check (bloqueur_id <> bloque_id)
);

-- L'autre sens de la clé unique : « m'a-t-il bloqué ? ».
create index blocages_bloque on public.blocages (bloque_id, bloqueur_id);

alter table public.blocages enable row level security;
grant select, insert, delete on public.blocages to authenticated;

create policy "voir ses blocages" on public.blocages
  for select to authenticated using (bloqueur_id = auth.uid());
create policy "bloquer un compte" on public.blocages
  for insert to authenticated with check (bloqueur_id = auth.uid());
create policy "debloquer un compte" on public.blocages
  for delete to authenticated using (bloqueur_id = auth.uid());

-- Un blocage entre moi et [p_autre], dans un sens ou dans l'autre.
create or replace function public.bloque_avec(p_autre uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.blocages
    where bloqueur_id = auth.uid() and bloque_id = p_autre
  ) or exists (
    select 1 from public.blocages
    where bloqueur_id = p_autre and bloque_id = auth.uid()
  )
$$;

revoke execute on function public.bloque_avec(uuid) from public, anon;
grant execute on function public.bloque_avec(uuid) to authenticated;

-- ------------------------------------------------------------
--  Les moments : la source unique de leur visibilité (dernière version,
--  20261016000000), avec le blocage en plus. Photos, Instants, recettes,
--  commentaires et j'aime suivent.
-- ------------------------------------------------------------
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
    where s.id = p_souvenir_id
      and (
        -- Auteur : toujours, quel que soit le statut (brouillon inclus).
        s.auteur_id = auth.uid()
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

-- ------------------------------------------------------------
--  Ce qui ne passe pas par un moment
-- ------------------------------------------------------------
-- Ses commentaires et ses j'aime sous les moments des autres.
create policy "rien entre comptes bloques" on public.commentaires
  as restrictive for select to authenticated
  using (not public.bloque_avec(auteur_id));

create policy "rien entre comptes bloques" on public.reactions
  as restrictive for select to authenticated
  using (not public.bloque_avec(profil_id));

-- Ses demandes d'avis déjà envoyées (et les miennes chez lui).
create policy "rien entre comptes bloques" on public.demandes_avis
  as restrictive for select to authenticated
  using (
    not public.bloque_avec(demandeur_id)
    and not public.bloque_avec(destinataire_id)
  );

-- Me suivre, me taguer.
create policy "rien entre comptes bloques" on public.abonnements
  as restrictive for insert to authenticated
  with check (not public.bloque_avec(suivi_id));

create policy "rien entre comptes bloques" on public.souvenirs_amis_tagues
  as restrictive for insert to authenticated
  with check (not public.bloque_avec(profil_id));

-- ------------------------------------------------------------
--  Les suggestions d'amis (dernière version, 20261102010000) : jamais
--  quelqu'un avec qui il y a un blocage.
-- ------------------------------------------------------------
create or replace function public.suggestions_amis()
returns table (
  profil_id uuid,
  pseudo text,
  photo_url text,
  me_suit boolean,
  moments_communs integer,
  amis_communs integer,
  noms_amis_communs text[]
)
language sql
stable
security definer
set search_path = public
as $$
  with
  -- Ceux que je suis ou à qui j'ai demandé : jamais suggérés.
  mes_suivis as (
    select a.suivi_id as id, a.statut
    from public.abonnements a
    where a.suiveur_id = auth.uid()
  ),
  me_suivent as (
    select a.suiveur_id as id
    from public.abonnements a
    where a.suivi_id = auth.uid() and a.statut = 'accepte'
  ),
  m_attendent as (
    select a.suiveur_id as id
    from public.abonnements a
    where a.suivi_id = auth.uid() and a.statut = 'en_attente'
  ),
  moments as (
    -- Tagués dans mes moments.
    select t.profil_id as id, s.id as souvenir_id
    from public.souvenirs s
    join public.souvenirs_amis_tagues t on t.souvenir_id = s.id
    where s.auteur_id = auth.uid() and s.statut = 'publie'
    union
    -- Auteurs des moments où je suis tagué.
    select s.auteur_id, s.id
    from public.souvenirs s
    join public.souvenirs_amis_tagues t on t.souvenir_id = s.id
    where t.profil_id = auth.uid() and s.statut = 'publie'
    union
    -- Tagués avec moi dans le moment de quelqu'un d'autre.
    select autre.profil_id, s.id
    from public.souvenirs_amis_tagues moi
    join public.souvenirs s on s.id = moi.souvenir_id
    join public.souvenirs_amis_tagues autre on autre.souvenir_id = s.id
    where moi.profil_id = auth.uid() and s.statut = 'publie'
  ),
  -- Suivis par ceux que je suis, avec le pseudo de l'ami en commun.
  amis as (
    select a.suivi_id as id, ami.pseudo
    from mes_suivis ms
    join public.abonnements a
      on a.suiveur_id = ms.id and a.statut = 'accepte'
    join public.profils ami on ami.id = ms.id
    where ms.statut = 'accepte'
  ),
  candidats as (
    select id from me_suivent
    union select id from moments
    union select id from amis
  )
  select
    p.id,
    p.pseudo,
    p.photo_url,
    exists (select 1 from me_suivent x where x.id = p.id),
    (select count(distinct x.souvenir_id) from moments x where x.id = p.id)::int,
    (select count(*) from amis x where x.id = p.id)::int,
    coalesce(
      (select (array_agg(x.pseudo order by x.pseudo))[1:2]
       from amis x where x.id = p.id),
      '{}'
    )
  from candidats c
  join public.profils p on p.id = c.id
  where p.id <> auth.uid()
    and not public.bloque_avec(p.id)
    and p.id not in (select id from mes_suivis)
    and p.id not in (select id from m_attendent)
    and p.id not in (
      select e.ecarte_id from public.suggestions_ecartees e
      where e.profil_id = auth.uid()
    )
  -- Un garde-fou : l'app n'en montre qu'une dizaine.
  limit 50;
$$;
