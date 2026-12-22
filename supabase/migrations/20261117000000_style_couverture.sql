-- ============================================================
--  Le style de la couverture du profil (docs/decisions.md, Profil)
-- ============================================================
--  Choisi par son propriétaire dans « Personnaliser ma couverture », vu
--  de tous ceux qui voient le profil (la lecture de `profils` est déjà
--  ouverte, et chacun ne modifie que sa ligne). Les valeurs suivent
--  `StyleCouverture` côté app.
-- ============================================================

alter table public.profils
  add column style_couverture text not null default 'affiche_ivoire';

alter table public.profils
  add constraint profils_style_couverture_valide
  check (style_couverture in (
    'affiche_ivoire', 'affiche_moutarde', 'affiche_bleu_nuit',
    'ardoise_verte', 'ardoise_noire', 'ardoise_bordeaux'
  ));
