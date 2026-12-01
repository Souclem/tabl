import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'verre_camera.dart';

/// Un geste du rail : son nom, son icône (voir `icones_creation.dart`), et
/// `renseigne` quand il y a déjà quelque chose derrière.
typedef ActionRail = ({
  String libelle,
  Widget icone,
  bool renseigne,
  VoidCallback onPresse,
});

/// Le rail à droite de la photo à la finalisation (« Ajouter un mot »,
/// « Ce qui ressort », « Avec qui », et « La recette » chez soi ou chez
/// quelqu'un) : son nom, puis son icône, sans fond derrière (rien ne cache
/// la photo, une ombre suffit à les lire), un point d'accent quand il est
/// renseigné. Toute la ligne est le bouton.
class TablRailFinalisation extends StatelessWidget {
  const TablRailFinalisation({super.key, required this.actions});

  /// La place de l'icône (le doigt la touche, l'icône est plus petite).
  static const double tailleRond = 42;

  final List<ActionRail> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < actions.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: _LigneRail(action: actions[i]),
          ),
      ],
    );
  }
}

class _LigneRail extends StatelessWidget {
  const _LigneRail({required this.action});

  final ActionRail action;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Semantics(
      button: true,
      label: action.libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: action.onPresse,
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              action.libelle,
              maxLines: 1,
              style: TablTokens.policeCreation.copyWith(
                fontSize: 14.5,
                color: c.texte,
                shadows: TablSurPhoto.ombreTexte,
              ),
            ),
            const SizedBox(width: 10),
            SizedBox.square(
              dimension: TablRailFinalisation.tailleRond,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Center(child: OmbreSurPhoto(child: action.icone)),
                  ),
                  Positioned(
                    right: 3,
                    top: 3,
                    child: AnimatedScale(
                      scale: action.renseigne ? 1 : 0.4,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      child: AnimatedOpacity(
                        opacity: action.renseigne ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: c.fond.withValues(alpha: 0.6),
                                spreadRadius: 1.5,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
