import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

import '../l10n/textes.dart';

/// Le « J'aime » d'un commentaire : un cœur, vide au repos, plein
/// d'accent une fois aimé, qui saute un peu quand on aime (avant le
/// 2026-12-02 : la cloche de service). Rien que l'icône : pas de libellé,
/// le geste se comprend tout seul.
///
/// Composant pur : ne décide jamais lui-même s'il faut réagir ou pas,
/// prévient via [onPresse] ; [actif] (plein ou non) vient de l'écran.
class TablBoutonReaction extends StatelessWidget {
  const TablBoutonReaction({
    super.key,
    required this.actif,
    required this.onPresse,
    this.taille = 30,
  });

  final bool actif;
  final VoidCallback onPresse;

  /// Côté de l'icône ; la zone touchable fait toujours au moins 44 px.
  final double taille;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final coeur = Icon(
      actif ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: taille,
      color: actif ? c.accent : c.texteDetail,
    );
    return Tooltip(
      message: actif ? tr.aime : tr.jAime,
      child: Semantics(
        button: true,
        toggled: actif,
        label: tr.jAime,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: math.max(44, taille + 8),
            height: 44,
            child: Center(
              child: MediaQuery.disableAnimationsOf(context)
                  ? coeur
                  : TweenAnimationBuilder<double>(
                      key: ValueKey(actif),
                      tween: Tween(begin: actif ? 0.5 : 1, end: 1),
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.elasticOut,
                      builder: (context, echelle, enfant) =>
                          Transform.scale(scale: echelle, child: enfant),
                      child: coeur,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
