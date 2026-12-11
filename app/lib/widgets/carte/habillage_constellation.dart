import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../verre.dart';

import '../../l10n/textes.dart';

/// « Constellation », en grand, et ce qu'elle compte (« 298 tables ·
/// 971 repas · 55 villes »), posés sur le ciel.
///
/// Tout l'habillage de la Constellation vit sous un `TablNuit` : le ciel
/// est toujours la nuit.
class TablTitreConstellation extends StatelessWidget {
  const TablTitreConstellation({super.key, required this.compteurs});

  final String compteurs;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          tr.constellation,
          style: c.titreAccueil.copyWith(shadows: TablSurPhoto.ombreTexte),
        ),
        if (compteurs.isNotEmpty) ...[
          const SizedBox(height: TablTokens.espaceXs),
          Text(
            compteurs,
            style: c.detail.copyWith(
              fontWeight: FontWeight.w500,
              color: c.texteDoux,
              fontFeatures: const [FontFeature.tabularFigures()],
              shadows: TablSurPhoto.ombreTexte,
            ),
          ),
        ],
      ],
    );
  }
}

/// « Pincez pour zoomer · touchez une ville pour l'ouvrir », qui s'efface
/// au premier geste.
class TablAideConstellation extends StatelessWidget {
  const TablAideConstellation({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 600),
      child: Text(
        tr.pincezPourZoomerTouchezUne,
        style: c.detail.copyWith(
          color: c.texteDoux,
          shadows: TablSurPhoto.ombreTexte,
        ),
      ),
    );
  }
}

/// La fiche d'une étoile touchée : son nom, sa ville et ses repas, depuis
/// quand ; « Vous y retournez » à partir de trois repas.
class TablFicheEtoile extends StatelessWidget {
  const TablFicheEtoile({
    super.key,
    required this.nom,
    required this.detail,
    required this.depuis,
    required this.retour,
    this.onPresse,
  });

  final String nom;

  /// « Liège · 5 repas ».
  final String detail;

  /// « Première fois en mars 2022 ».
  final String depuis;
  final bool retour;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final texte = c.detail.copyWith(color: c.texteDoux);
    return GestureDetector(
      onTap: onPresse,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: TablTokens.largeurMaxFormulaire,
        ),
        // Une carte de verre sombre posée sur le ciel.
        child: TablVerre(
          arrondi: TablTokens.arrondiL,
          teinte: TablSurPhoto.verre,
          padding: const EdgeInsets.all(TablTokens.espaceM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(nom, style: c.lieuPhoto),
              const SizedBox(height: TablTokens.espaceXs),
              Text(detail, style: texte),
              const SizedBox(height: 2),
              Text(depuis, style: texte),
              if (retour) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: TablTokens.espaceXs,
                  ),
                  decoration: BoxDecoration(
                    color: c.accent,
                    borderRadius: BorderRadius.circular(
                      TablTokens.arrondiBouton,
                    ),
                  ),
                  child: Text(
                    tr.vousYRetournez,
                    style: c.petit.copyWith(
                      fontWeight: FontWeight.w600,
                      color: c.surAccent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
