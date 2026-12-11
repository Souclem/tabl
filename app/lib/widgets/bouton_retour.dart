import 'package:flutter/material.dart';

import '../theme/tokens.dart';

import '../l10n/textes.dart';

/// Bouton retour : un rond plein de 44 px, une flèche, rien de plus.
///
/// Prévu pour être posé en haut à gauche d'un écran (via `Positioned` ou
/// `Align`) ; ne se positionne pas lui-même.
class TablBoutonRetour extends StatelessWidget {
  const TablBoutonRetour({super.key, required this.onPresse});

  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Material(
      // Fond opaque, pas transparent : ce bouton flotte au-dessus d'un
      // contenu qui peut défiler dessous (formulaire) — un fond transparent
      // laisserait voir ce contenu à travers, façon collision visuelle.
      color: c.plein,
      shape: CircleBorder(side: BorderSide(color: c.bordFin)),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: tr.retour,
        onPressed: onPresse,
        icon: const Icon(Icons.arrow_back_rounded, size: 20),
        color: c.texte,
        splashRadius: 22,
      ),
    );
  }
}

/// Le haut d'un écran qu'on ouvre depuis un autre : le bouton retour,
/// puis son titre, qui va à la ligne plutôt que de déborder (un titre
/// plus long dans une autre langue, un texte agrandi). Les marges
/// restent à l'écran.
class TablTitreAvecRetour extends StatelessWidget {
  const TablTitreAvecRetour({
    super.key,
    required this.titre,
    required this.onRetour,
    this.style,
    this.ecart = TablTokens.espaceS,
  });

  final String titre;
  final VoidCallback onRetour;

  /// `null` : le style d'un titre d'écran.
  final TextStyle? style;

  /// Entre le bouton et le titre.
  final double ecart;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      TablBoutonRetour(onPresse: onRetour),
      SizedBox(width: ecart),
      Expanded(
        child: Text(titre, style: style ?? TablCouleurs.of(context).titreEcran),
      ),
    ],
  );
}
