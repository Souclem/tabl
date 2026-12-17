import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'avatar.dart';

/// Une personne dans une liste : sa tête, son pseudo, une précision
/// (« Vous suit »), et à droite ce qu'on peut faire avec elle. Toute la
/// ligne ouvre son profil, pas seulement le nom.
///
/// Composant pur : la précision arrive prête à afficher, les boutons sont
/// fournis par l'écran.
class TablLignePersonne extends StatelessWidget {
  const TablLignePersonne({
    super.key,
    required this.pseudo,
    required this.onPresse,
    this.photoUrl,
    this.precision,
    this.actions = const [],
    this.actionsDessous = false,
  });

  final String pseudo;
  final String? photoUrl;

  /// Sous le pseudo, en plus discret ; `null` : rien.
  final String? precision;

  /// Ouvre son profil.
  final VoidCallback onPresse;

  /// Des [TablPetitBouton], de gauche à droite.
  final List<Widget> actions;

  /// Sous le pseudo plutôt qu'à sa droite : deux boutons (« Accepter »,
  /// « Refuser ») ne laissaient au pseudo que quelques lettres.
  final bool actionsDessous;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return InkWell(
      onTap: onPresse,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TablTokens.margeEcran,
          vertical: 12,
        ),
        child: Row(
          children: [
            // Profil : toute la ligne ouvre son profil (onPresse).
            TablAvatar(
              pseudo: pseudo,
              photoUrl: photoUrl,
              rayon: TablTokens.tailleRond / 2,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    pseudo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: c.nom,
                  ),
                  if (precision != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      precision!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.petit.copyWith(color: c.texteDetail),
                    ),
                  ],
                  if (actionsDessous && actions.isNotEmpty) ...[
                    const SizedBox(height: TablTokens.espaceS),
                    Wrap(
                      spacing: TablTokens.espaceS,
                      runSpacing: TablTokens.espaceS,
                      children: actions,
                    ),
                  ],
                ],
              ),
            ),
            if (!actionsDessous)
              for (final action in actions) ...[
                const SizedBox(width: TablTokens.espaceS),
                action,
              ],
          ],
        ),
      ),
    );
  }
}
