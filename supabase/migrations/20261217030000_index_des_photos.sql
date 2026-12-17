-- Qui a le droit de voir une photo : la policy du stockage cherche le
-- moment dont c'est la photo (`souvenirs.photo_url`, ou sa boisson). Sans
-- index, elle relisait tous les moments de l'app pour chaque photo : 50
-- photos du Fil, 50 fois 17 000 lignes, 0,3 à 0,7 s à chaque ouverture
-- (la requête la plus chère du démarrage, mesurée le 2026-12-17), et de
-- plus en plus à mesure que l'app grandit.
--
-- Les photos suivantes d'un moment ont déjà le leur
-- (`souvenirs_photos_chemin`).

create index souvenirs_photo on public.souvenirs (photo_url)
  where photo_url is not null;

create index souvenirs_boisson_photo on public.souvenirs (boisson_photo_url)
  where boisson_photo_url is not null;
