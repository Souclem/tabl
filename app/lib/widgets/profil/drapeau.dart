import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/couverture.dart';

/// Le petit drapeau d'un pays, de la hauteur demandée et de la largeur de
/// son drapeau ([Drapeau.rapport]) ; trois bandes grises pour un pays
/// qu'on ne sait pas dessiner.
class TablDrapeau extends StatelessWidget {
  const TablDrapeau({
    super.key,
    required this.code,
    required this.hauteur,
    required this.contour,
  });

  /// Code ISO à deux lettres ; `null` : inconnu.
  final String? code;
  final double hauteur;

  /// Le filet d'un demi-point autour, pour qu'un drapeau blanc se voie.
  final Color contour;

  /// Sa largeur, à cette hauteur.
  static double largeur(String? code, double hauteur) =>
      (hauteur * Drapeau.de(code).rapport).roundToDouble();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: largeur(code, hauteur),
      height: hauteur,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(1.5),
        boxShadow: [BoxShadow(color: contour, spreadRadius: 0.5)],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(painter: _PeintreDrapeau(Drapeau.de(code))),
    );
  }
}

class _PeintreDrapeau extends CustomPainter {
  _PeintreDrapeau(this.d);

  final Drapeau d;

  @override
  void paint(Canvas canvas, Size taille) {
    final w = taille.width, h = taille.height;
    final m = math.min(w, h), cx = w / 2, cy = h / 2;
    final c = d.couleurs;
    void rect(double x, double y, double l, double t, Color couleur) =>
        canvas.drawRect(
          Rect.fromLTWH(x, y, l + 0.3, t + 0.3),
          Paint()..color = couleur,
        );
    void rond(double x, double y, double r, Color couleur) =>
        canvas.drawCircle(Offset(x, y), r, Paint()..color = couleur);
    void etoile(double x, double y, double r, Color couleur) {
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final a = -math.pi / 2 + i * math.pi / 5;
        final rr = i.isOdd ? r * 0.42 : r;
        final pt = Offset(x + rr * math.cos(a), y + rr * math.sin(a));
        i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(p..close(), Paint()..color = couleur);
    }

    switch (d.forme) {
      case 'v' || 'h':
        final poids = d.poids ?? [for (final _ in c) 1];
        final total = poids.fold(0, (a, b) => a + b);
        var cumul = 0;
        for (var i = 0; i < c.length; i++) {
          final f0 = cumul / total, f1 = (cumul + poids[i]) / total;
          cumul += poids[i];
          d.forme == 'v'
              ? rect(w * f0, 0, w * (f1 - f0), h, c[i])
              : rect(0, h * f0, w, h * (f1 - f0), c[i]);
        }
        final mc = d.couleurMotif;
        if (mc != null) {
          switch (d.motif) {
            case 'rond':
              rond(cx, cy, m * 0.13, mc);
            case 'disquePortugal':
              rond(w * 0.4, cy, m * 0.2, mc);
            case 'arbre':
              canvas.drawPath(
                Path()
                  ..moveTo(cx, h * 0.3)
                  ..lineTo(cx + m * 0.2, h * 0.68)
                  ..lineTo(cx - m * 0.2, h * 0.68)
                  ..close(),
                Paint()..color = mc,
              );
            case 'etoile':
              etoile(cx, cy, m * 0.2, mc);
            case 'anneau':
              canvas.drawCircle(
                Offset(cx, cy),
                m * 0.12,
                Paint()
                  ..color = mc
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = m * 0.03,
              );
          }
        }
      case 'disque':
        rect(0, 0, w, h, c[0]);
        rond(cx, cy, m * 0.3, c[1]);
      case 'etoile':
        rect(0, 0, w, h, c[0]);
        etoile(cx, cy, m * 0.34, c[1]);
      case 'croix':
        rect(0, 0, w, h, c[0]);
        rect(w * 0.3125, 0, h * 0.18, h, c[1]);
        rect(0, h * 0.41, w, h * 0.18, c[1]);
      case 'croixDouble':
        rect(0, 0, w, h, c[0]);
        rect(w * 0.28, 0, h * 0.25, h, c[1]);
        rect(0, h * 0.375, w, h * 0.25, c[1]);
        rect(w * 0.28 + h * 0.0625, 0, h * 0.125, h, c[2]);
        rect(0, h * 0.4375, w, h * 0.125, c[2]);
      case 'suisse':
        rect(0, 0, w, h, c[0]);
        rect(w * 0.4, h * 0.19, w * 0.2, h * 0.62, c[1]);
        rect(w * 0.19, h * 0.4, w * 0.62, h * 0.2, c[1]);
      case 'coree':
        final r = m * 0.26;
        rect(0, 0, w, h, c[0]);
        final cercle = Rect.fromCircle(center: Offset(cx, cy), radius: r);
        canvas.drawArc(cercle, math.pi, math.pi, true, Paint()..color = c[1]);
        canvas.drawArc(cercle, 0, math.pi, true, Paint()..color = c[2]);
      case 'grece':
        for (var i = 0; i < 9; i++) {
          rect(0, h * i / 9, w, h / 9, i.isOdd ? c[1] : c[0]);
        }
        final k = h * 5 / 9;
        rect(0, 0, k, k, c[0]);
        rect(k * 0.4, 0, k * 0.2, k, c[1]);
        rect(0, k * 0.4, k, k * 0.2, c[1]);
      case 'usa':
        for (var i = 0; i < 13; i++) {
          rect(0, h * i / 13, w, h / 13, i.isOdd ? c[1] : c[0]);
        }
        rect(0, 0, w * 0.4, h * 7 / 13, c[2]);
      case 'tcheque':
        rect(0, 0, w, h / 2, c[0]);
        rect(0, h / 2, w, h / 2, c[1]);
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(w / 2, cy)
            ..lineTo(0, h)
            ..close(),
          Paint()..color = c[2],
        );
      case 'bresil':
        rect(0, 0, w, h, c[0]);
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.085, cy)
            ..lineTo(cx, h * 0.12)
            ..lineTo(w * 0.915, cy)
            ..lineTo(cx, h * 0.88)
            ..close(),
          Paint()..color = c[1],
        );
        rond(cx, cy, m * 0.25, c[2]);
      case 'turquie':
        rect(0, 0, w, h, c[0]);
        rond(w * 0.37, cy, m * 0.25, c[1]);
        rond(w * 0.41, cy, m * 0.2, c[0]);
        etoile(w * 0.56, cy, m * 0.11, c[1]);
    }
  }

  @override
  bool shouldRepaint(_PeintreDrapeau ancien) => ancien.d != d;
}
