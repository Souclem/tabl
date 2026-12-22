import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Un contour en pointillé, aux bouts arrondis : ce qui manque et
/// s'ajoute en le touchant (« Où étiez-vous ? » sur la photo, « Où
/// était-ce ? » dans le Fil). [ombre] : une ombre sous les traits, pour
/// les lire sur une photo claire.
class TablPointilles extends CustomPainter {
  const TablPointilles({
    required this.couleur,
    this.ombre = false,
    this.epaisseur = 1.5,
  });

  final Color couleur;
  final bool ombre;
  final double epaisseur;

  @override
  void paint(Canvas canvas, Size size) {
    final contour = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.height / 2),
        ),
      );
    final traits = Path();
    for (final mesure in contour.computeMetrics()) {
      for (var d = 0.0; d < mesure.length; d += 7) {
        traits.addPath(mesure.extractPath(d, d + 4), Offset.zero);
      }
    }
    if (ombre) {
      canvas.drawPath(
        traits,
        Paint()
          ..color = TablSurPhoto.ombre
          ..style = PaintingStyle.stroke
          ..strokeWidth = epaisseur + 1
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
    }
    canvas.drawPath(
      traits,
      Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = epaisseur,
    );
  }

  @override
  bool shouldRepaint(TablPointilles ancien) =>
      ancien.couleur != couleur ||
      ancien.ombre != ombre ||
      ancien.epaisseur != epaisseur;
}
