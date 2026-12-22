import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/menu_fiche.dart';
import '../../theme/tokens.dart';

/// Un badge de la fiche d'un restaurant (maquette du 2026-12-02), posé
/// dans un coin du menu, dans son double filet, un peu penché : un
/// sceau rond, son texte sur deux arcs (« MIEUX NOTÉ » en haut, « VOS
/// ABONNEMENTS » en bas) et, au centre, « TOP » au-dessus de « 3 », ou
/// « 4 » suivi de « /6 ». À l'encre noire, ou à l'or des habitués ([or]).
/// Le toucher prévient [onPresse].
class TablBadgeFiche extends StatelessWidget {
  const TablBadgeFiche({
    super.key,
    required this.haut,
    required this.grand,
    required this.bas,
    required this.libelle,
    required this.onPresse,
    this.avant,
    this.apres,
    this.or = false,
    this.angle = 0,
  });

  /// Son diamètre.
  static const taille = 72.0;

  final String haut;
  final String? avant;
  final String grand;
  final String? apres;
  final String bas;

  /// Ce que lit le lecteur d'écran : « Mieux noté, top 3 ».
  final String libelle;
  final bool or;

  /// Penché de tant de degrés.
  final double angle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    const k = taille / 100;
    final trait = or
        ? (c.estSombre
              ? TablMenuFicheStyles.or
              : TablMenuFicheStyles.orTraitBadge)
        : c.texte;
    final texte = or
        ? (c.estSombre
              ? TablMenuFicheStyles.or
              : TablMenuFicheStyles.orTexteBadge)
        : c.texte;
    TextStyle style(TextStyle base) => base.copyWith(
      color: texte,
      fontSize: base.fontSize! * k,
      letterSpacing: (base.letterSpacing ?? 0) * k,
    );
    final avant = this.avant;
    final apres = this.apres;
    return Semantics(
      button: true,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: Transform.rotate(
          angle: angle * math.pi / 180,
          child: SizedBox.square(
            dimension: taille,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.plein,
                      boxShadow: c.ombreCarte,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Sceau(
                      haut: haut,
                      bas: bas,
                      encre: trait,
                      styleHaut: style(TablMenuFicheStyles.arcBadge),
                      styleBas: style(TablMenuFicheStyles.arcBasBadge),
                    ),
                  ),
                ),
                MediaQuery.withNoTextScaling(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (avant != null) ...[
                        Text(
                          avant,
                          style: style(TablMenuFicheStyles.avantBadge),
                        ),
                        SizedBox(height: 2 * k),
                      ],
                      // Plus large que le rond du milieu (« 10 % »,
                      // « 12/15 ») : il rétrécit pour y tenir.
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 42 * k),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                grand,
                                style: style(TablMenuFicheStyles.grandBadge),
                              ),
                              if (apres != null)
                                Text(
                                  apres,
                                  style: style(TablMenuFicheStyles.apresBadge),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Les anneaux, les deux points et le texte sur les arcs, dessinés à
/// l'échelle d'un badge de 100.
class _Sceau extends CustomPainter {
  _Sceau({
    required this.haut,
    required this.bas,
    required this.encre,
    required this.styleHaut,
    required this.styleBas,
  });

  final String haut;
  final String bas;
  final Color encre;
  final TextStyle styleHaut;
  final TextStyle styleBas;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 100;
    final centre = size.center(Offset.zero);
    Paint trait(double epaisseur) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur * k
      ..color = encre;
    canvas
      ..drawCircle(centre, 46.8 * k, trait(2.2))
      ..drawCircle(centre, 44.2 * k, trait(0.7))
      ..drawCircle(centre, 27.5 * k, trait(1.4));
    final point = Paint()..color = encre;
    canvas
      ..drawCircle(centre.translate(-38.5 * k, 0), 1.5 * k, point)
      ..drawCircle(centre.translate(38.5 * k, 0), 1.5 * k, point);
    _surArc(canvas, centre, haut, 33.6 * k, styleHaut, enHaut: true);
    _surArc(canvas, centre, bas, 41.8 * k, styleBas, enHaut: false);
  }

  /// [mot] centré sur l'arc du haut (les lettres vers l'extérieur) ou du
  /// bas (vers le centre), lisible de gauche à droite.
  void _surArc(
    Canvas canvas,
    Offset centre,
    String mot,
    double r,
    TextStyle style, {
    required bool enHaut,
  }) {
    final espace = style.letterSpacing ?? 0;
    final sansEspace = style.copyWith(letterSpacing: 0);
    final lettres = [
      for (final l in mot.characters)
        TextPainter(
          text: TextSpan(text: l, style: sansEspace),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.noScaling,
        )..layout(),
    ];
    if (lettres.isEmpty) return;
    final longueur =
        lettres.fold<double>(0, (t, l) => t + l.width) +
        espace * (lettres.length - 1);
    var avance = 0.0;
    for (final l in lettres) {
      final milieu = (avance + l.width / 2 - longueur / 2) / r;
      final angle = enHaut ? -math.pi / 2 + milieu : math.pi / 2 - milieu;
      final ligne = l.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      canvas
        ..save()
        ..translate(
          centre.dx + r * math.cos(angle),
          centre.dy + r * math.sin(angle),
        )
        ..rotate(enHaut ? angle + math.pi / 2 : angle - math.pi / 2);
      l.paint(canvas, Offset(-l.width / 2, -ligne));
      canvas.restore();
      avance += l.width + espace;
    }
    for (final l in lettres) {
      l.dispose();
    }
  }

  @override
  bool shouldRepaint(_Sceau ancien) =>
      ancien.haut != haut ||
      ancien.bas != bas ||
      ancien.encre != encre ||
      ancien.styleHaut != styleHaut ||
      ancien.styleBas != styleBas;
}
