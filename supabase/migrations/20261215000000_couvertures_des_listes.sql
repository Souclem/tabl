-- ============================================================
--  La couverture d'une liste, prise dans les photos du téléphone
--  (décision du propriétaire, 2026-12-15)
-- ============================================================
--  Une liste faite maison propose les photos de toutes les publications
--  de son auteur ; il peut aussi choisir une autre photo, de son
--  téléphone. Elle va dans le bucket privé `couvertures`, sous
--  `<auteur>/<liste>/…`, et `listes.couverture` la nomme
--  `couvertures/<chemin>` (les autres chemins sont ceux du bucket
--  `souvenirs`).
--
--  - Seul l'auteur d'une liste y dépose une photo, dans son dossier à
--    lui et celui de sa liste ; il l'en retire.
--  - La voit qui voit la liste (la RLS de `listes`, donc
--    `peut_voir_liste`), et seulement si le chemin est bien celui de son
--    auteur (règle du stockage, docs/regles.md).
--  - Comptée avec les autres fichiers déposés (`ecriture_permise`,
--    « pas de dépôt sans fin »).
-- ============================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('couvertures', 'couvertures', false, 5242880, array['image/jpeg'])
on conflict (id) do nothing;

create policy "deposer la couverture de ma liste"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'couvertures'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1 from public.listes l
      where l.id::text = (storage.foldername(name))[2]
        and l.auteur_id = auth.uid()
    )
  );

create policy "voir la couverture d'une liste visible"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'couvertures'
    and exists (
      select 1 from public.listes l
      where l.id::text = (storage.foldername(storage.objects.name))[2]
        and l.auteur_id::text = (storage.foldername(storage.objects.name))[1]
    )
  );

create policy "retirer la couverture de ma liste"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'couvertures'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ------------------------------------------------------------
--  Les fichiers déposés comptent aussi ceux des couvertures (dernière
--  version : 20261208000000_sources_separees.sql)
-- ------------------------------------------------------------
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
      where bucket_id in ('souvenirs', 'instants', 'avatars', 'retours', 'couvertures')
        and name like auth.uid()::text || '/%'
        and created_at > now() - interval '1 day'
    )
    else false
  end
$$;

