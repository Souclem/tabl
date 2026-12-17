import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../avatar.dart';

import '../../l10n/textes.dart';

/// En-tête du viewer plein écran (megaprompt Bloc 2, règle 15, 92) :
/// auteur à gauche, position "1 / 3" et fermeture à droite. Un gradient
/// noir très discret en fond, jamais un bandeau opaque.
class TablEnteteViewerInstant extends StatelessWidget {
  const TablEnteteViewerInstant({
    super.key,
    required this.auteurPseudo,
    required this.sousLigne,
    required this.position,
    required this.total,
    required this.onFermer,
    this.onPresseAuteur,
  });

  final String auteurPseudo;

  /// Son pseudo touché : son profil (pas l'instant suivant).
  final VoidCallback? onPresseAuteur;

  /// "Septime · maintenant".
  final String sousLigne;

  /// Index 1-based de l'Instant courant.
  final int position;
  final int total;
  final VoidCallback onFermer;

  @override
  Widget build(BuildContext context) {
    // Posé sur l'Instant (sous un `TablNuit`) : les couleurs de la nuit.
    final c = TablCouleurs.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            TablSurPhoto.voile.withValues(alpha: 0.6),
            TablSurPhoto.voile.withValues(alpha: 0),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TablTokens.espaceM,
            TablTokens.espaceS,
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
                    TablVersProfil(
                      pseudo: auteurPseudo,
                      onPresse: onPresseAuteur,
                      child: Text(
                        auteurPseudo,
                        style: c.pastille.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      sousLigne,
                      style: c.petit.copyWith(color: c.texteDoux),
                    ),
                  ],
                ),
              ),
              if (total > 1)
                Padding(
                  padding: const EdgeInsets.only(right: TablTokens.espaceS),
                  child: Text(
                    '$position / $total',
                    style: c.petit.copyWith(
                      fontWeight: FontWeight.w600,
                      color: c.texteDoux,
                    ),
                  ),
                ),
              Semantics(
                label: tr.fermer,
                child: GestureDetector(
                  onTap: onFermer,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox.square(
                    dimension: TablTokens.tailleRond,
                    child: Icon(Icons.close_rounded, color: c.texte, size: 22),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
