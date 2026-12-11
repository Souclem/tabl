import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

import '../../l10n/textes.dart';

/// Pied du viewer (megaprompt Bloc 2, règle 93, 38) : le restaurant
/// reste toujours présent, avec une action pour rejoindre l'expérience
/// complète.
class TablPiedViewerInstant extends StatelessWidget {
  const TablPiedViewerInstant({
    super.key,
    required this.restaurantNom,
    required this.ville,
    required this.onVoirExperience,
  });

  final String restaurantNom;
  final String ville;
  final VoidCallback onVoirExperience;

  @override
  Widget build(BuildContext context) {
    // Posé sur l'Instant (sous un `TablNuit`) : les couleurs de la nuit.
    final c = TablCouleurs.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            TablSurPhoto.voile.withValues(alpha: 0.6),
            TablSurPhoto.voile.withValues(alpha: 0),
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TablTokens.espaceM,
            TablTokens.espaceL,
            TablTokens.espaceM,
            TablTokens.espaceM,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(restaurantNom, style: c.nom),
                    Text(ville, style: c.petit.copyWith(color: c.texteDoux)),
                  ],
                ),
              ),
              TextButton(
                onPressed: onVoirExperience,
                style: TextButton.styleFrom(foregroundColor: c.texte),
                child: Text(tr.voirLExperience),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
