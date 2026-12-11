-- Plusieurs photos par recette (2026-12-07). `photos` les garde toutes,
-- dans l'ordre ; `photo_url` reste la première, pour les versions
-- installées qui ne lisent qu'elle. Une recette d'une seule photo peut
-- n'avoir que `photo_url` (`photos` vide) : c'est ce qu'écrivaient les
-- versions précédentes.
--
-- Les photos vivent dans le dossier de l'auteur, à côté de celles du
-- moment (`<auteur>/<moment>-recette-….jpg`) : elles partent avec elles.

alter table public.recettes
  add column photos text[] not null default '{}';

-- L'app en met six au plus ; la base garde de la marge (voir
-- docs/regles.md, « Tout texte écrit par l'app a sa longueur maximale »).
alter table public.recettes
  add constraint recettes_photos_longueur
    check (cardinality(photos) <= 12
           and char_length(photos::text) <= 4000);

alter table public.recettes drop constraint recette_pas_vide;
alter table public.recettes
  add constraint recette_pas_vide
    check (texte is not null or photo_url is not null
           or cardinality(photos) > 0);

grant update (photos) on public.recettes to authenticated;

-- Les photos de la recette se voient comme celles du moment : par qui
-- peut voir le moment, et seulement dans le dossier de son auteur.
-- Corps de 20261124000000_recettes.sql, plus `photos`.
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
        where (r.photo_url = storage.objects.name
               or storage.objects.name = any (r.photos))
          and (storage.foldername(storage.objects.name))[1] = s.auteur_id::text
          and public.peut_voir_souvenir(r.souvenir_id)
      )
    )
  );
