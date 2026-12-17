-- Les miniatures des photos (2026-12-17 : « quand les photos sont plus
-- petites, il ne faut pas charger la photo entière ») : l'app dépose à
-- côté de chaque photo d'un moment sa miniature, sous le même nom suivi de
-- « -vignette.jpg » (`cheminVignette`, app/lib/services/stockage/
-- photos_legeres.dart). Elle se voit exactement comme sa photo : la policy
-- de lecture compare désormais la photo d'origine (`photo_d_origine`) aux
-- chemins gardés en base. Rien d'autre ne change.
--
-- Les couvertures des listes suivent leur dossier : leurs miniatures s'y
-- lisent déjà.

create or replace function public.photo_d_origine(p_chemin text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when p_chemin like '%-vignette.jpg'
      then left(p_chemin, length(p_chemin) - length('-vignette.jpg'))
    else p_chemin
  end
$$;
revoke execute on function public.photo_d_origine(text) from public, anon;
grant execute on function public.photo_d_origine(text) to authenticated;

-- Corps de 20261207000000_recettes_photos.sql ; la photo d'origine à la
-- place du nom (les recettes, montrées en grand, n'ont pas de miniature).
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
        where (s.photo_url = public.photo_d_origine(storage.objects.name)
               or s.boisson_photo_url = public.photo_d_origine(storage.objects.name))
          and (storage.foldername(storage.objects.name))[1] in (s.auteur_id::text, 'demo')
          and public.peut_voir_souvenir(s.id)
      )
      or exists (
        select 1 from public.souvenirs_photos p
        join public.souvenirs s on s.id = p.souvenir_id
        where p.chemin = public.photo_d_origine(storage.objects.name)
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
