import 'package:flutter/material.dart';

import '../../theme/apparence.dart';
import '../../theme/tokens.dart';

import '../../l10n/textes.dart';

/// « Trié par Récents ⌄ » : un toucher ouvre un petit menu plein, chaque
/// tri avec ce qu'il fait ; le choisi porte une coche.
///
/// Composant pur : les tris arrivent prêts à afficher, le choix repart
/// par [onChoisir].
class TablMenuTri extends StatelessWidget {
  const TablMenuTri({
    super.key,
    required this.options,
    required this.choisi,
    required this.onChoisir,
  });

  final List<({String libelle, String description})> options;
  final int choisi;
  final ValueChanged<int> onChoisir;

  @override
  Widget build(BuildContext context) {
    final palette = PaletteExplorer.of(context);
    final c = TablCouleurs.of(context);
    return PopupMenuButton<int>(
      tooltip: tr.changerLeTri,
      onSelected: onChoisir,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: c.plein,
      elevation: 12,
      shadowColor: c.matiere.ombre.withValues(alpha: 0.3),
      constraints: const BoxConstraints(minWidth: 272, maxWidth: 272),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        side: BorderSide(color: c.bordFin),
      ),
      menuPadding: const EdgeInsets.all(6),
      itemBuilder: (_) => [
        for (var i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            padding: EdgeInsets.zero,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: i == choisi ? c.bordFin : null,
                borderRadius: BorderRadius.circular(TablTokens.arrondiM),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(options[i].libelle, style: c.nom),
                        const SizedBox(height: 2),
                        Text(
                          options[i].description,
                          style: c.petit.copyWith(color: c.texteDetail),
                        ),
                      ],
                    ),
                  ),
                  if (i == choisi)
                    Icon(Icons.check_rounded, size: 20, color: c.accentTexte),
                ],
              ),
            ),
          ),
      ],
      // 44 px de haut : une cible qu'on touche sans viser.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: TablTokens.tailleRond),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr.triePar,
              style: c.pastille.copyWith(color: palette.texteDetail),
            ),
            // Un tri au nom long, un texte agrandi : coupé, jamais débordé.
            Flexible(
              child: Text(
                options[choisi].libelle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: c.pastille.copyWith(
                  fontWeight: FontWeight.w600,
                  color: palette.texte,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: palette.texteDetail,
            ),
          ],
        ),
      ),
    );
  }
}
