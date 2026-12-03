import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Un brouillon de la liste, prêt à l'affichage.
typedef BrouillonAffiche = ({
  String id,

  /// Sa couverture.
  ImageProvider image,

  /// Le lieu, ou « Repas en cours ».
  String titre,

  /// « Aujourd'hui · déjeuner · 12 h 30 · 3 photos ».
  String detail,
});

/// Les moments en cours : les brouillons, un par ligne (toute la ligne le
/// reprend, la corbeille le supprime).
///
/// Toujours sombre, comme la caméra où elle mène.
class TablListeBrouillons extends StatelessWidget {
  const TablListeBrouillons({
    super.key,
    required this.brouillons,
    required this.libelleSupprimer,
    required this.onReprendre,
    required this.onSupprimer,
  });

  static const double largeurMiniature = 44;
  static const double hauteurMiniature = 58;

  final List<BrouillonAffiche> brouillons;

  /// Lu par les lecteurs d'écran sur la corbeille.
  final String libelleSupprimer;

  final ValueChanged<String> onReprendre;

  /// La corbeille ; la confirmation est à l'écran.
  final ValueChanged<String> onSupprimer;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in brouillons)
          _LigneBrouillon(
            key: ValueKey(b.id),
            brouillon: b,
            libelleSupprimer: libelleSupprimer,
            onReprendre: () => onReprendre(b.id),
            onSupprimer: () => onSupprimer(b.id),
          ),
      ],
    );
  }
}

class _LigneBrouillon extends StatelessWidget {
  const _LigneBrouillon({
    super.key,
    required this.brouillon,
    required this.libelleSupprimer,
    required this.onReprendre,
    required this.onSupprimer,
  });

  final BrouillonAffiche brouillon;
  final String libelleSupprimer;
  final VoidCallback onReprendre;
  final VoidCallback onSupprimer;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final vide = ColoredBox(
      color: c.bordFin,
      child: Icon(Icons.photo_outlined, color: c.texteDetail, size: 20),
    );
    return InkWell(
      onTap: onReprendre,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.bordFin)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  boxShadow: [BoxShadow(color: c.texteDetail, spreadRadius: 1)],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: SizedBox(
                    width: TablListeBrouillons.largeurMiniature,
                    height: TablListeBrouillons.hauteurMiniature,
                    child: Image(
                      image: brouillon.image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => vide,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      brouillon.titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TablTokens.policeCreation.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      brouillon.detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TablTokens.policeCreation.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: c.texteDetail,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onSupprimer,
                tooltip: libelleSupprimer,
                icon: const Icon(Icons.delete_outline_rounded, size: 21),
                color: c.texteDetail,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
