-- ============================================================
--  Plus de photos de villes (décision du propriétaire, 2026-12-15)
-- ============================================================
--  Les listes par ville se montrent en cartes de couleur : la photo de
--  chaque ville, cherchée sur Wikimedia Commons par la fonction Edge
--  `photo-de-ville` (migration 20261211010000_images_des_listes.sql), ne
--  sert plus. Sa table part, avec ce qu'elle gardait (suppression
--  définitive).
--
--  Restent à faire par le propriétaire, hors SQL (Supabase refuse
--  d'effacer des fichiers du stockage en SQL) :
--  - vider puis supprimer le bucket `villes` (tableau de bord, Storage) ;
--  - `supabase functions delete photo-de-ville` ;
--  - `supabase secrets unset CONTACT_WIKIMEDIA`.
--
--  La couverture d'une liste (`listes.couverture`) et `adresses_de_liste`,
--  de la même migration, restent.
-- ============================================================

drop table if exists public.villes_photos;
