-- Les photos des moments retrouvent leur index (2026-12-22). Depuis
-- 20261217060000_miniatures_des_photos.sql, la policy compare les
-- chemins gardés en base à `photo_d_origine(name)`. Une fonction dans
-- la comparaison la rend « non étanche » (pas leakproof) : Postgres doit
-- alors appliquer d'abord la RLS des moments, ligne par ligne, et ne
-- peut plus passer par l'index (`souvenirs_photo`,
-- `souvenirs_boisson_photo`, `souvenirs_photos_chemin`). Chaque photo
-- lue relisait tous les moments, avec `peut_voir_souvenir` sur chacun :
-- sur PGlite, avec 2 500 moments, 0,2 s par photo lue au lieu de moins
-- d'une milliseconde avec l'index (mesuré par l'appel, 2026-12-22), et
-- `scripts/tester_visibilite_pglite.mjs` ne finissait plus sur GitHub.
--
-- Le chemin d'origine est calculé à part (`offset 0` : Postgres ne le
-- remet pas dans la comparaison), puis comparé tel quel : une égalité
-- entre deux colonnes, que l'index sert. Qui voit quoi ne change pas
-- (vérifié par tester_visibilite_pglite.mjs et
-- tester_miniatures_pglite.mjs).
--
-- Corps de 20261217060000_miniatures_des_photos.sql ; seules les deux
-- comparaisons à la photo d'origine changent.

drop policy "voir les photos des experiences visibles" on storage.objects;
create policy "voir les photos des experiences visibles"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'souvenirs'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1
        from (select public.photo_d_origine(storage.objects.name) as chemin offset 0) o
        join public.souvenirs s
          on s.photo_url = o.chemin or s.boisson_photo_url = o.chemin
        where (storage.foldername(storage.objects.name))[1] in (s.auteur_id::text, 'demo')
          and public.peut_voir_souvenir(s.id)
      )
      or exists (
        select 1
        from (select public.photo_d_origine(storage.objects.name) as chemin offset 0) o
        join public.souvenirs_photos p on p.chemin = o.chemin
        join public.souvenirs s on s.id = p.souvenir_id
        where (storage.foldername(storage.objects.name))[1] in (s.auteur_id::text, 'demo')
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
