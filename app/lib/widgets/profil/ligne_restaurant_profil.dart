import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

import '../../l10n/textes.dart';

/// Un restaurant de l'onglet Restaurants d'un profil : son nom, « Liège ·
/// 3 visites » ; touché, il s'ouvre sur sa dernière visite et « Voir le
/// restaurant ».
///
/// Composant pur : les textes arrivent prêts.
class TablLigneRestaurantProfil extends StatelessWidget {
  const TablLigneRestaurantProfil({
    super.key,
    required this.nom,
    required this.detail,
    required this.derniereVisite,
    required this.ouvert,
    required this.onPresse,
    required this.onVoir,
  });

  final String nom;

  /// « Liège · 3 visites ».
  final String detail;

  /// « Dernière visite le 12 mars ».
  final String derniereVisite;
  final bool ouvert;

  /// Ouvre ou referme la ligne.
  final VoidCallback onPresse;

  /// « Voir le restaurant ».
  final VoidCallback onVoir;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: ouvert,
          child: InkWell(
            onTap: onPresse,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.margeEcran,
                vertical: 12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nom,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: c.nom,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: c.detail,
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: ouvert ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: c.texteDetail,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !ouvert
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeEcran,
                    0,
                    TablTokens.margeEcran,
                    TablTokens.espaceM,
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(derniereVisite, style: c.detail)),
                      TextButton(
                        onPressed: onVoir,
                        child: Text(
                          tr.voirLeRestaurant,
                          style: c.nom.copyWith(color: c.accentTexte),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        Divider(
          height: 1,
          thickness: 0.5,
          indent: TablTokens.margeEcran,
          endIndent: TablTokens.margeEcran,
          color: c.bordFin,
        ),
      ],
    );
  }
}
