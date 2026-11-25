-- ============================================================
--  Une Table invite, elle ne fait jamais entrer d'office
-- ============================================================
--  Un admin pouvait inscrire n'importe qui comme membre actif (et même
--  admin) sans son accord : il voyait alors la Table, et la Table le
--  voyait. L'app invite toujours « en attente », sans droits d'admin ;
--  la base l'exige désormais. Seul le créateur s'inscrit lui-même, actif
--  et admin, en créant sa Table (la policy existante l'y limite).
--
--  Et inviter est une façon d'atteindre quelqu'un : entre comptes
--  bloqués, rien (règle « Bloquer ferme tout, dans les deux sens »), ni
--  en l'inscrivant, ni en remettant « en attente » quelqu'un qui était
--  parti. Le retirer de la Table, lui, reste possible.

create policy "inviter sans faire entrer d'office"
  on public.membres_table
  as restrictive
  for insert
  to authenticated
  with check (
    profil_id = auth.uid()
    or (statut = 'en_attente' and not est_admin)
  );

create policy "rien entre comptes bloques"
  on public.membres_table
  as restrictive
  for insert
  to authenticated
  with check (not public.bloque_avec(profil_id));

create policy "pas de nouvelle invitation entre comptes bloques"
  on public.membres_table
  as restrictive
  for update
  to authenticated
  using (true)
  with check (statut <> 'en_attente' or not public.bloque_avec(profil_id));
