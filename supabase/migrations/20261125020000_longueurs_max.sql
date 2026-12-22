-- ============================================================
--  Longueurs maximales : aucun texte sans fin
-- ============================================================
--  Les limites d'écriture comptent les lignes, pas leur taille : sans
--  plafond, une légende de plusieurs Mo partait chez chaque abonné qui
--  ouvre le Feed. Chaque texte, chemin ou liste que l'app écrit au nom
--  d'un utilisateur reçoit sa longueur maximale.
--
--  La base garde de la marge sur l'app (le mot d'un moment : 300 dans
--  l'app, 1 000 ici) : elle arrête l'abus, l'app arrête la saisie, et
--  une version déjà installée n'est jamais refusée. Les plus longues
--  valeurs en base le 2026-11-25 sont loin dessous (légende 87, nom de
--  restaurant 52, annuaire 110).
--
--  Les textes déjà plafonnés ne bougent pas : pseudo (20), commentaire
--  (500), message à l'équipe (2 000), demande d'avis (300), recette
--  (4 000), liste (80 / 300), message d'organisation.

-- Un moment
alter table public.souvenirs
  add constraint souvenirs_legende_longueur
    check (char_length(legende) <= 1000),
  add constraint souvenirs_boisson_texte_longueur
    check (char_length(boisson_texte) <= 300),
  add constraint souvenirs_emotion_longueur
    check (char_length(emotion) <= 16),
  add constraint souvenirs_photo_url_longueur
    check (char_length(photo_url) <= 300),
  add constraint souvenirs_boisson_photo_url_longueur
    check (char_length(boisson_photo_url) <= 300),
  add constraint souvenirs_impressions_longueur
    check (cardinality(impressions) <= 20
           and char_length(impressions::text) <= 1000),
  -- Quelques étoiles et cinq plats de 40 caractères au plus.
  add constraint souvenirs_notes_longueur
    check (char_length(notes::text) <= 4000);

alter table public.souvenirs_photos
  add constraint souvenirs_photos_chemin_longueur
    check (char_length(chemin) <= 300);

alter table public.souvenirs_empreintes
  add constraint souvenirs_empreintes_empreinte_longueur
    check (char_length(empreinte) <= 128);

alter table public.instants
  add constraint instants_media_url_longueur
    check (char_length(media_url) <= 300);

alter table public.recettes
  add constraint recettes_photo_url_longueur
    check (char_length(photo_url) <= 300);

-- Un lieu (créé à la main, ou recopié de l'annuaire)
alter table public.restaurants
  add constraint restaurants_nom_longueur
    check (char_length(nom) <= 200),
  -- Le nom sans accents ni majuscules : un peu plus long parfois (œ → oe).
  add constraint restaurants_nom_recherche_longueur
    check (char_length(nom_recherche) <= 300),
  add constraint restaurants_ville_longueur
    check (char_length(ville) <= 120),
  add constraint restaurants_quartier_longueur
    check (char_length(quartier) <= 120),
  add constraint restaurants_cuisine_longueur
    check (char_length(cuisine) <= 120),
  add constraint restaurants_adresse_longueur
    check (char_length(adresse) <= 300),
  add constraint restaurants_fsq_place_id_longueur
    check (char_length(fsq_place_id) <= 64),
  add constraint restaurants_categories_longueur
    check (cardinality(categories) <= 20
           and char_length(categories::text) <= 1000);

-- Un profil, une Table
alter table public.profils
  add constraint profils_photo_url_longueur
    check (char_length(photo_url) <= 300);

alter table public.tables
  add constraint tables_nom_longueur
    check (char_length(nom) <= 120),
  add constraint tables_emoji_longueur
    check (char_length(emoji) <= 16),
  add constraint tables_signature_longueur
    check (char_length(signature) <= 200),
  add constraint tables_couverture_photo_url_longueur
    check (char_length(couverture_photo_url) <= 300);

alter table public.confirmations_proposition
  add constraint confirmations_proposition_fuseau_horaire_longueur
    check (char_length(fuseau_horaire) <= 64);

-- Un message à l'équipe : ce que l'app y joint d'elle-même
alter table public.retours
  add constraint retours_plateforme_longueur
    check (char_length(plateforme) <= 20),
  add constraint retours_systeme_longueur
    check (char_length(systeme) <= 200),
  add constraint retours_captures_longueur
    check (char_length(captures::text) <= 1000);
