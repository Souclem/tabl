-- ============================================================
--  Tags : une limite par moment, et se retirer soi-même
-- ============================================================
--  Jusqu'ici, l'auteur d'un moment pouvait y taguer autant de comptes
--  qu'il voulait, et seul lui pouvait retirer un tag. Désormais :
--  30 personnes au plus par moment (l'app s'arrête à 20 : une version
--  installée n'est jamais refusée ; 3 au plus en base le 2026-11-25),
--  et la personne taguée peut se retirer.

-- Une policy ne relit jamais sa propre table : le compte passe par une
-- fonction. Volatile, pour voir aussi les lignes déjà écrites par la même
-- requête (un seul insert de 31 tags est refusé, pas seulement le 31ᵉ).
create function public.place_pour_un_tag(p_souvenir_id uuid)
returns boolean
language sql
volatile
security definer
set search_path = public
as $$
  select count(*) < 30
  from public.souvenirs_amis_tagues
  where souvenir_id = p_souvenir_id;
$$;

revoke execute on function public.place_pour_un_tag(uuid) from public, anon;
grant execute on function public.place_pour_un_tag(uuid) to authenticated;

create policy "pas plus de 30 personnes taguees"
  on public.souvenirs_amis_tagues
  as restrictive
  for insert
  to authenticated
  with check (public.place_pour_un_tag(souvenir_id));

create policy "se retirer d'un moment ou l'on est tague"
  on public.souvenirs_amis_tagues
  for delete
  to authenticated
  using (profil_id = auth.uid());
