import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Ma carte / Envies / Le cercle — ce sont des MODES de carte, pas des
/// filtres : une vraie hiérarchie de navigation principale, un
/// segmented control premium et sobre, jamais le même composant pill
/// que la portée sociale, les villes ou la période (megaprompt Bloc 1,
/// règles 12-13, 32).
///
/// Composant pur et générique : ne connaît aucune notion de "mode
/// carte" — juste des libellés et un index sélectionné, comme
/// `TablSelecteurEmotion` pour les émotions. C'est l'écran appelant qui
/// fait le lien avec `ModeCarte`.
class TablSegmentModeCarte extends StatelessWidget {
  const TablSegmentModeCarte({
    super.key,
    required this.options,
    required this.selectionne,
    required this.onSelection,
  });

  final List<String> options;
  final int selectionne;
  final ValueChanged<int> onSelection;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    // Comme le contrôle segmenté d'iOS (et les onglets du profil) : une
    // piste teintée, une bulle pleine sous le choisi.
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.bordFin,
        borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < options.length; i++) _segment(c, options[i], i),
        ],
      ),
    );
  }

  Widget _segment(TablCouleurs c, String libelle, int index) {
    final actif = index == selectionne;
    return Semantics(
      label: libelle,
      button: true,
      selected: actif,
      child: GestureDetector(
        onTap: () => onSelection(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(
            horizontal: TablTokens.espaceM,
            vertical: TablTokens.espaceS,
          ),
          decoration: BoxDecoration(
            color: actif ? c.plein : c.plein.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
            border: Border.all(
              color: actif ? c.bord : c.bord.withValues(alpha: 0),
            ),
            boxShadow: actif ? c.ombreCarte : null,
          ),
          child: Text(
            libelle,
            style: c.pastille.copyWith(
              fontWeight: FontWeight.w600,
              color: actif ? c.texte : c.texteDetail,
            ),
          ),
        ),
      ),
    );
  }
}
