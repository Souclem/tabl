import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'feuille_menu.dart';
import 'image_reseau.dart';

/// La recette d'un repas fait chez soi ou chez quelqu'un, ouverte depuis
/// la pastille « Recette » de la photo : le [lieu] (« Chez Léa »), la
/// photo de la recette en entier, puis son texte, qu'on peut copier.
class TablRecette extends StatelessWidget {
  const TablRecette({super.key, required this.lieu, this.photoUrl, this.texte});

  final String lieu;
  final String? photoUrl;
  final String? texte;

  static Future<void> ouvrir(
    BuildContext context, {
    required String lieu,
    String? photoUrl,
    String? texte,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => TablRecette(lieu: lieu, photoUrl: photoUrl, texte: texte),
  );

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final photoUrl = this.photoUrl;
    final texte = this.texte;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: TablTokens.espaceS),
              child: TablPoigneeFeuille(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TablTokens.margeFeuille,
                TablTokens.espaceS,
                TablTokens.margeFeuille,
                TablTokens.espaceM,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('La recette', style: c.titreFeuille),
                  const SizedBox(height: TablTokens.espaceXs),
                  Text(lieu, style: c.detail),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeFeuille,
                  0,
                  TablTokens.margeFeuille,
                  TablTokens.espaceL,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (photoUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          TablTokens.arrondiL,
                        ),
                        child: TablImageReseau(photoUrl, fit: BoxFit.fitWidth),
                      ),
                    if (photoUrl != null && texte != null)
                      const SizedBox(height: TablTokens.espaceM),
                    if (texte != null) SelectableText(texte, style: c.corps),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
