-- ============================================================
--  Réglages › Notifications : les familles coupées
--
--  Chaque compte choisit les notifications qu'il reçoit (abonnés, j'aime,
--  commentaires, avis, sorties) ; le choix suit le compte, d'un téléphone
--  à l'autre. Une colonne de `preferences` (lue et écrite par lui seul),
--  lue par la fonction `notifier` avant chaque envoi : une famille coupée
--  ne part plus. Vide : tout est reçu, comme avant.
-- ============================================================

alter table public.preferences
  add column notifications_coupees text[] not null default '{}',
  add constraint preferences_notifications_coupees_valeurs
    check (notifications_coupees
      <@ array['abonnes', 'jaime', 'commentaires', 'avis', 'sorties']::text[]),
  add constraint preferences_notifications_coupees_longueur
    check (char_length(notifications_coupees::text) <= 200);

-- La fonction `notifier` lit le choix du destinataire (clé de service).
grant select (profil_id, notifications_coupees) on public.preferences
  to service_role;
