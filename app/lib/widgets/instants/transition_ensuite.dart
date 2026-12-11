import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

import '../../l10n/textes.dart';

/// Interstitiel "Ensuite" (megaprompt Bloc 2, règle 17, 19) : après le
/// dernier Instant d'une expérience, on propose la suivante mais on ne
/// bascule jamais automatiquement. L'utilisateur garde le contrôle.
class TablTransitionEnsuite extends StatelessWidget {
  const TablTransitionEnsuite({
    super.key,
    required this.auteurPseudo,
    required this.restaurantNom,
    required this.nombreInstants,
    required this.onContinuer,
    required this.onFermer,
  });

  final String auteurPseudo;
  final String restaurantNom;
  final int nombreInstants;
  final VoidCallback onContinuer;
  final VoidCallback onFermer;

  @override
  Widget build(BuildContext context) {
    // Entre deux Instants (sous un `TablNuit`) : les couleurs de la nuit.
    final c = TablCouleurs.of(context);
    return Center(
      child: GestureDetector(
        onTap: onContinuer,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr.ensuite,
              style: c.detail.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: TablTokens.espaceS),
            Text(auteurPseudo, style: c.lieuPhoto),
            const SizedBox(height: 2),
            Text(
              '$restaurantNom · ${tr.nbInstants(nombreInstants)}',
              style: c.corps.copyWith(color: c.texteDoux),
            ),
            const SizedBox(height: TablTokens.espaceL),
            TextButton(
              onPressed: onFermer,
              style: TextButton.styleFrom(foregroundColor: c.texteDoux),
              child: Text(tr.fermer),
            ),
          ],
        ),
      ),
    );
  }
}
