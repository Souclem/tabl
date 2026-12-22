import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/barre.dart';

/// La bulle de verre qui suit le doigt, comme sur l'iPhone : elle grossit
/// ce qu'elle survole. Sur la barre de navigation et sur le choix de
/// l'objectif de la caméra (« 0,5 », « 1× »), la même. Elle prend la
/// taille que son parent lui donne et laisse passer le doigt.
class TablBulleLoupe extends StatelessWidget {
  const TablBulleLoupe({
    super.key,
    required this.apparition,
    required this.matiere,
  });

  /// De 0 (absente) à 1 (posée sous le doigt).
  final double apparition;

  /// Son verre ([TablStyleBarre.bulle], ou [TablStyleBarre.bulleDeNuit]).
  final MatiereBarre matiere;

  @override
  Widget build(BuildContext context) {
    final b = apparition.clamp(0.0, 1.0);
    return IgnorePointer(
      child: Opacity(
        opacity: b,
        child: Transform.scale(
          scale: 0.72 + 0.28 * Curves.easeOutBack.transform(b),
          child: LayoutBuilder(
            builder: (context, contraintes) => Stack(
              fit: StackFit.expand,
              children: [
                RawMagnifier(
                  size: contraintes.biggest,
                  magnificationScale: lerpDouble(1, TablStyleBarre.loupe, b)!,
                  decoration: const MagnifierDecoration(shape: StadiumBorder()),
                ),
                CustomPaint(painter: PeintreMatiereBarre(matiere)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
