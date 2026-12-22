import 'package:flutter/material.dart';

import '../theme/tokens.dart';

import '../l10n/textes.dart';

/// À la place d'un morceau d'écran qui n'a pas pu se dessiner (une erreur
/// dans l'app publiée) : une mention discrète, au lieu du gris de Flutter.
/// Ailleurs qu'en version publiée, Flutter montre l'erreur elle-même.
///
/// Peut apparaître n'importe où, même sans thème ni sens d'écriture
/// au-dessus : il se les donne.
class TablErreurAffichage extends StatelessWidget {
  const TablErreurAffichage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        type: MaterialType.transparency,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(TablTokens.espaceM),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 20,
                  color: c.texteDetail,
                ),
                const SizedBox(height: TablTokens.espaceS),
                Text(
                  tr.impossibleDAfficherCeci,
                  textAlign: TextAlign.center,
                  style: c.detail,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
