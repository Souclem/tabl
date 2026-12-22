-- ============================================================
--  Ni la date de création ni l'identifiant ne se réécrivent
-- ============================================================
--  Six tables laissaient l'app modifier toutes leurs colonnes, `cree_le`
--  et `id` compris. L'app ne les écrit jamais, mais la date comptait :
--  les limites d'écriture comptent les lignes récentes par `cree_le`
--  (`ecriture_permise`), et antidater ses moments les aurait contournées.
--
--  Ces tables passent aux droits par colonne : tout ce que l'app modifie
--  (rien de ce qu'une version installée envoie ne change), sauf `id` et
--  `cree_le`. Une nouvelle colonne que l'app modifie demandera son
--  `grant update (colonne)`.
--
--  Retirer le droit sur la table retire aussi ses droits par colonne :
--  on retire d'abord, on rend ensuite colonne par colonne.

revoke update on
  public.listes,
  public.listes_restaurants,
  public.profils,
  public.souvenirs,
  public.table_propositions,
  public.tables
from authenticated;

grant update (auteur_id, nom, description, publique, modifiee_le)
  on public.listes to authenticated;

grant update (liste_id, restaurant_id, rang, ajoute_le)
  on public.listes_restaurants to authenticated;

grant update (pseudo, est_prive, photo_url, notifications_vues_le, style_couverture)
  on public.profils to authenticated;

grant update (
  auteur_id, restaurant_id, photo_url, legende, emotion, moment, date_visite,
  statut, visibilite, golden_buzzer, boisson_texte, boisson_photo_url,
  impressions, est_souvenir, jour_connu, notes
) on public.souvenirs to authenticated;

grant update (table_id, restaurant_id, cree_par, etat, maj_le)
  on public.table_propositions to authenticated;

grant update (nom, emoji, signature, couverture_photo_url, cree_par, maj_le)
  on public.tables to authenticated;
