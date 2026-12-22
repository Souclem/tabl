-- Une réaction, un commentaire, une personne identifiée se voient de qui
-- voit le moment. Leur policy le demandait en lisant `souvenirs` à travers
-- sa propre RLS : deux fonctions par ligne (l'annuaire en cours, puis la
-- visibilité, qui vérifie déjà l'annuaire). `peut_voir_souvenir` est cette
-- même règle, demandée une fois : deux à trois fois plus rapide, à chaque
-- ouverture du Fil et d'un profil (2026-12-17).
--
-- Personne ne voit plus ni moins : `scripts/tester_visibilite_pglite.mjs`.

alter policy "lire les reactions des souvenirs visibles"
  on public.reactions
  using (public.peut_voir_souvenir(souvenir_id));

alter policy "lire les commentaires des souvenirs visibles"
  on public.commentaires
  using (public.peut_voir_souvenir(souvenir_id));

alter policy "lire les amis tagues des souvenirs visibles"
  on public.souvenirs_amis_tagues
  using (public.peut_voir_souvenir(souvenir_id));

-- Une colonne par laquelle une policy cherche a son index : la photo d'un
-- Instant et la couverture d'une Table, cherchées à chaque photo signée.
create index instants_media on public.instants (media_url);
create index tables_couverture on public.tables (couverture_photo_url)
  where couverture_photo_url is not null;
