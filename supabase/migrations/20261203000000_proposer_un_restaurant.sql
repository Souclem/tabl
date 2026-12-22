-- ============================================================
--  « On y va ? » : proposer un restaurant à une personne (décision du
--  2026-12-02, maquette « 39a »). Les Tables ne sont pas encore ouvertes :
--  on propose à une ou plusieurs personnes, chacune la reçoit seule.
--
--  Comme « Demander un avis » : seulement à quelqu'un qu'on suit (suivi
--  accepté), seuls celui qui propose et celui qui reçoit voient la
--  proposition, et elle arrive par les notifications (`mes_notifications`,
--  type 'proposition', recréée à partir de sa dernière version,
--  20261114000000_lieux_chez.sql) et par la fonction Edge `notifier`.
--  Jamais un lieu personnel : seulement un restaurant.
-- ============================================================

create table public.propositions_restaurant (
  id uuid primary key default gen_random_uuid(),
  auteur_id uuid not null default auth.uid()
    references public.profils (id) on delete cascade,
  destinataire_id uuid not null references public.profils (id) on delete cascade,
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  quand text not null,
  cree_le timestamptz not null default now(),
  constraint propositions_restaurant_quand_longueur
    check (quand in ('ce_soir', 'demain', 'week_end', 'plus_tard')),
  constraint propositions_restaurant_pas_a_soi_meme
    check (auteur_id <> destinataire_id)
);

create index propositions_restaurant_auteur_recents
  on public.propositions_restaurant (auteur_id, cree_le);
create index propositions_restaurant_destinataire
  on public.propositions_restaurant (destinataire_id, cree_le desc);
create index propositions_restaurant_restaurant
  on public.propositions_restaurant (restaurant_id);

alter table public.propositions_restaurant enable row level security;

grant select, delete on public.propositions_restaurant to authenticated;
grant insert (destinataire_id, restaurant_id, quand)
  on public.propositions_restaurant to authenticated;
-- La fonction Edge `notifier` relit la proposition pour prévenir.
grant select (id, auteur_id, destinataire_id, restaurant_id, quand, cree_le)
  on public.propositions_restaurant to service_role;

create policy "lire ses propositions"
  on public.propositions_restaurant for select to authenticated
  using (auth.uid() = auteur_id or auth.uid() = destinataire_id);

-- Proposer : en son nom, à quelqu'un qu'on suit, un restaurant (jamais
-- un lieu personnel).
create policy "proposer un restaurant"
  on public.propositions_restaurant for insert to authenticated
  with check (
    auth.uid() = auteur_id
    and exists (
      select 1 from public.abonnements a
      where a.suiveur_id = auth.uid()
        and a.suivi_id = destinataire_id
        and a.statut = 'accepte'
    )
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and not r.prive
    )
  );

create policy "retirer sa proposition"
  on public.propositions_restaurant for delete to authenticated
  using (auth.uid() = auteur_id);

create policy "rien entre comptes bloques" on public.propositions_restaurant
  as restrictive for select to authenticated
  using (
    not public.bloque_avec(auteur_id)
    and not public.bloque_avec(destinataire_id)
  );

create policy "rien entre comptes bloques a l'envoi"
  on public.propositions_restaurant
  as restrictive for insert to authenticated
  with check (not public.bloque_avec(destinataire_id));

-- Pas d'écriture sans fin (dernière version : 20261201020000, plus un cas).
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

revoke execute on function public.ecriture_permise(text) from public, anon;
grant execute on function public.ecriture_permise(text) to authenticated;

create policy "pas d'ecriture sans fin" on public.propositions_restaurant
  as restrictive for insert to authenticated
  with check (public.ecriture_permise('propositions_restaurant'));

-- ------------------------------------------------------------
--  Les notifications, avec les propositions. Même corps que
--  20261114000000_lieux_chez.sql, plus une source.
-- ------------------------------------------------------------
create or replace function public.mes_notifications(p_limite integer default 80)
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
  order by e.cree_le desc
  limit least(greatest(p_limite, 1), 200);
$$;

revoke execute on function public.mes_notifications(integer) from public, anon;
grant execute on function public.mes_notifications(integer) to authenticated;
