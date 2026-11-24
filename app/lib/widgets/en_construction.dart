import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'etat_vide.dart';
import 'verre.dart';

/// Une page pas encore prête : son titre et un mot d'explication, au
/// centre de l'écran.
///
/// Composant pur : les textes arrivent prêts à l'affichage.
class TablEnConstruction extends StatelessWidget {
  const TablEnConstruction({
    super.key,
    required this.titre,
    required this.message,
  });

  /// « Vos Tables ».
  final String titre;

  /// « Cette page est en construction… ».
  final String message;

  @override
  Widget build(BuildContext context) {
    // Un écran principal qui n'a encore rien : l'état vide de la charte.
    return Scaffold(
      backgroundColor: TablCouleurs.of(context).fond,
      body: TablFond(
        child: SafeArea(
          child: Center(
            child: Padding(
              // Un peu plus haut que le centre : la barre de navigation
              // flotte en bas.
              padding: const EdgeInsets.only(bottom: TablTokens.espaceXxl),
              child: TablEtatVide(
                icone: Icons.construction_rounded,
                titre: titre,
                texte: message,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
