-- Les recettes (2026-11-24) : celle d'un repas fait chez soi ou chez
-- quelqu'un, en texte, en photo, ou les deux. L'app ne la propose qu'hors
-- restaurant (lieu personnel « chez moi » / « chez … ») et ne l'envoie que
-- dans ce cas.
--
-- Une table à part, et non des colonnes de `souvenirs` : une recette a sa
-- propre clé et ses propres droits, pour pouvoir la gérer indépendamment
-- du moment plus tard (la modifier, les lister). Une par moment pour
-- l'instant ; elle part avec lui.
--
-- La photo vit dans le bucket privé `souvenirs`, dans le dossier de
-- l'auteur, à côté des photos du moment (`<auteur>/<moment>-recette.jpg`) :
-- elle part avec elles quand le moment est abandonné ou supprimé, et avec
-- le dossier quand le compte l'est.

create table public.recettes (
  id uuid primary key default gen_random_uuid(),
  souvenir_id uuid not null unique
    references public.souvenirs (id) on delete cascade,
  auteur_id uuid not null references public.profils (id) on delete cascade,
  texte text,
  photo_url text,
  cree_le timestamptz not null default now(),
  constraint recette_texte_longueur
    check (texte is null or char_length(texte) <= 4000),
  constraint recette_pas_vide
    check (texte is not null or photo_url is not null)
);

alter table public.recettes enable row level security;

-- Se voit de qui peut voir le moment (`peut_voir_souvenir`, la source
-- unique : l'auteur toujours, brouillon compris).
create policy "voir les recettes des moments visibles"
  on public.recettes for select
  to authenticated
  using (public.peut_voir_souvenir(souvenir_id));

-- Seul l'auteur du moment y joint une recette, à son nom.
create policy "joindre une recette à son moment"
  on public.recettes for insert
  to authenticated
  with check (
    auteur_id = auth.uid()
    and exists (
      select 1 from public.souvenirs s
      where s.id = souvenir_id and s.auteur_id = auth.uid()
    )
  );

create policy "modifier sa recette"
  on public.recettes for update
  to authenticated
  using (auteur_id = auth.uid())
  with check (auteur_id = auth.uid());

create policy "supprimer sa recette"
  on public.recettes for delete
  to authenticated
  using (auteur_id = auth.uid());

-- Pas exposée d'office. Seuls le texte et la photo se modifient : une
-- recette ne change ni de moment ni d'auteur.
grant select, insert, delete on public.recettes to authenticated;
grant update (texte, photo_url) on public.recettes to authenticated;

-- La photo de la recette se voit comme les photos du moment : par qui
-- peut voir le moment, et seulement dans le dossier de son auteur.
-- Corps de 20261103000000_corrections_revue_securite.sql, plus la
-- recette.
drop policy "voir les photos des experiences visibles" on storage.objects;
create policy "voir les photos des experiences visibles"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'souvenirs'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1 from public.souvenirs s
        where (s.photo_url = storage.objects.name or s.boisson_photo_url = storage.objects.name)
          and (storage.foldername(storage.objects.name))[1] in (s.auteur_id::text, 'demo')
          and public.peut_voir_souvenir(s.id)
      )
      or exists (
        select 1 from public.souvenirs_photos p
        join public.souvenirs s on s.id = p.souvenir_id
        where p.chemin = storage.objects.name
          and (storage.foldername(storage.objects.name))[1] in (s.auteur_id::text, 'demo')
          and public.peut_voir_souvenir(p.souvenir_id)
      )
      or exists (
        select 1 from public.recettes r
        join public.souvenirs s on s.id = r.souvenir_id
        where r.photo_url = storage.objects.name
          and (storage.foldername(storage.objects.name))[1] = s.auteur_id::text
          and public.peut_voir_souvenir(r.souvenir_id)
      )
    )
  );
