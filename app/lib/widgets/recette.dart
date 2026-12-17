import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'feuille_menu.dart';
import 'image_reseau.dart';
import 'visionneuse_zoom.dart';
import 'zoom_photo.dart';

import '../l10n/textes.dart';

/// La recette d'un repas fait chez soi ou chez quelqu'un, ouverte depuis
/// la pastille « Recette » de la photo : le [lieu] (« Chez Léa »), les
/// photos de la recette en entier, l'une sous l'autre, puis son texte,
/// qu'on peut copier. Une photo touchée s'ouvre en grand, où elle reste
/// agrandie le temps de la lire ([TablVisionneuseZoom]).
class TablRecette extends StatelessWidget {
  const TablRecette({
    super.key,
    required this.lieu,
    this.photosUrls = const [],
    this.texte,
  });

  final String lieu;
  final List<String> photosUrls;
  final String? texte;

  static Future<void> ouvrir(
    BuildContext context, {
    required String lieu,
    List<String> photosUrls = const [],
    String? texte,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) =>
        TablRecette(lieu: lieu, photosUrls: photosUrls, texte: texte),
  );

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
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
                  Text(tr.laRecette, style: c.titreFeuille),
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
                    for (final (i, url) in photosUrls.indexed) ...[
                      if (i > 0) const SizedBox(height: TablTokens.espaceS),
                      Semantics(
                        button: true,
                        label: tr.photoValeurDeLaRecette(i + 1),
                        child: GestureDetector(
                          onTap: () => TablVisionneuseZoom.ouvrir(
                            context,
                            nombre: photosUrls.length,
                            depart: i,
                            photo: (_, j) => TablImageReseau(
                              photosUrls[j],
                              fit: BoxFit.contain,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              TablTokens.arrondiL,
                            ),
                            child: TablZoomPhoto(
                              arrondi: TablTokens.arrondiL,
                              // Une place d'attente : sans elle, la photo
                              // faisait 0 point de haut jusqu'à son arrivée,
                              // puis poussait les suivantes.
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 200,
                                ),
                                child: TablImageReseau(
                                  url,
                                  fit: BoxFit.fitWidth,
                                  attente: ColoredBox(
                                    color: TablCouleurs.of(context).bordFin,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (photosUrls.isNotEmpty && texte != null)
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
