import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'bulles_personnes.dart';

/// Un encart glissé entre deux publications du Feed : une astuce ou une
/// petite statistique. Blanc comme la bulle d'une publication ; à gauche,
/// les photos des personnes dont il parle, sinon un émoji.
class TablEncartFeed extends StatelessWidget {
  const TablEncartFeed({
    super.key,
    required this.titre,
    required this.texte,
    this.emoji,
    this.personnes = const [],
    this.libelleAction,
    this.onAction,
    this.onFermer,
  });

  final String titre;
  final String texte;
  final String? emoji;
  final List<BullePersonne> personnes;

  /// Montrée seulement avec [onAction].
  final String? libelleAction;
  final VoidCallback? onAction;

  /// Le ✕ : ne plus afficher cet encart. `null` : pas de ✕.
  final VoidCallback? onFermer;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final action = libelleAction;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TablTokens.espaceM,
        vertical: TablTokens.espaceM,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.plein,
          borderRadius: BorderRadius.circular(TablTokens.arrondiL),
          border: Border.all(color: c.bordFin),
          boxShadow: c.ombreCarte,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 6, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (personnes.isNotEmpty)
                TablBullesPersonnes(bulles: personnes, taille: 38)
              else if (emoji != null)
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.fond,
                    shape: BoxShape.circle,
                  ),
                  child: Text(emoji!, style: const TextStyle(fontSize: 21)),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titre, style: c.nom),
                      const SizedBox(height: 3),
                      Text(texte, style: c.detail),
                      if (action != null && onAction != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Semantics(
                            button: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onAction,
                              child: Text(
                                action,
                                style: c.nom.copyWith(color: c.accentTexte),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (onFermer != null)
                IconButton(
                  onPressed: onFermer,
                  tooltip: 'Ne plus afficher',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close_rounded, size: 18, color: c.texteDoux),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
