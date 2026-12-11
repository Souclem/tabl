-- ============================================================
--  D'où vient un enregistrement (2026-12-07)
-- ============================================================
--  On partage une publication de TikTok, Instagram, YouTube… vers Tabl :
--  le restaurant entre dans « Enregistrement », avec le lien de la
--  publication d'où il vient. Le lien vit sur l'enregistrement — une
--  personne et un restaurant —, jamais sur le restaurant : chacun a le
--  sien, personne ne voit celui des autres (la table ne se lit que par
--  son propriétaire, policy « lire ses restaurants gardes »).
--
--  Un enregistrement fait à la main n'a pas de lien. On ne le change
--  jamais : un deuxième partage du même restaurant garde le premier lien
--  (celui d'où vient l'enregistrement), d'où pas de droit `update`.
--
--  Les droits d'insertion sont ceux de la table (accordés à toutes ses
--  colonnes) : rien à ajouter.

alter table public.restaurants_sauvegardes
  add column source_url text,
  add column source_plateforme text;

alter table public.restaurants_sauvegardes
  -- La base garde de la marge sur l'app (2 000 caractères là-bas).
  add constraint restaurants_sauvegardes_source_url_longueur
    check (char_length(source_url) <= 2048),
  -- Ouvert tel quel par le téléphone : jamais autre chose qu'un lien web.
  add constraint restaurants_sauvegardes_source_url_web
    check (source_url ~ '^https://[^[:space:]]+$'),
  add constraint restaurants_sauvegardes_source_plateforme_longueur
    check (char_length(source_plateforme) <= 20),
  add constraint restaurants_sauvegardes_source_plateforme_connue
    check (source_plateforme in (
      'tiktok', 'instagram', 'facebook', 'youtube', 'snapchat',
      'google_maps', 'pinterest', 'x', 'threads', 'autre'
    )),
  -- L'un ne va jamais sans l'autre.
  add constraint restaurants_sauvegardes_source_complete
    check ((source_url is null) = (source_plateforme is null));
