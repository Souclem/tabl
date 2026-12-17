import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../theme/carte_tables.dart';
import 'cosmos.dart';

/// Comment une planète se présente : où elle est tournée, d'où vient la
/// lumière.
typedef PosePlanete = ({
  double latitude,
  double longitude,
  double cap,

  /// De l'œil au centre de la planète, en rayons : la même perspective que
  /// la carte, pour s'y poser sans un saut.
  double distance,

  /// Droite, haut, vers nous.
  (double, double, double) lumiere,

  /// 1 : comme la carte de nuit ; 0 : un jour et une nuit.
  double nuit,
  double jour,
  double vu,
});

/// Une planète en vraie boule (`assets/planete.frag`).
class PeintrePlanete extends CustomPainter {
  PeintrePlanete({
    required this.rayon,
    required this.teinte,
    required this.pose,
    required this.carte,
    required this.villes,
    required this.temps,
  });

  final double rayon;
  final TeintePlanete teinte;
  final PosePlanete pose;
  final ui.Image carte;
  final ui.Image villes;
  final double temps;

  /// Le dessin va jusque-là, en rayons : l'air autour de la planète.
  static const cadre = 1.36;

  @override
  void paint(Canvas c, Size taille) {
    final s = Cosmos.planete;
    if (s == null) return;
    final phi = pose.latitude * math.pi / 180;
    final lambda = pose.longitude * math.pi / 180;
    final cap = pose.cap * math.pi / 180;
    var i = 0;
    void f(double v) => s.setFloat(i++, v);
    void teinter(Color v) {
      f(v.r);
      f(v.g);
      f(v.b);
    }

    f(taille.width / 2);
    f(taille.height / 2);
    f(rayon);
    f(pose.distance);
    f(math.sin(phi));
    f(math.cos(phi));
    f(math.sin(lambda));
    f(math.cos(lambda));
    f(math.sin(cap));
    f(math.cos(cap));
    f(pose.lumiere.$1);
    f(pose.lumiere.$2);
    f(pose.lumiere.$3);
    f(pose.nuit);
    f(pose.jour);
    f(pose.vu);
    f(temps);
    teinter(teinte.mer);
    teinter(teinte.terre);
    teinter(teinte.cote);
    teinter(teinte.air);
    teinter(NuitDuCiel.or);
    s
      ..setImageSampler(0, carte, filterQuality: FilterQuality.low)
      ..setImageSampler(1, villes, filterQuality: FilterQuality.low);
    c.drawRect(Offset.zero & taille, Paint()..shader = s);
  }

  @override
  bool shouldRepaint(PeintrePlanete ancien) => true;
}

/// Le monde à plat que portent toutes les planètes : les terres en rouge,
/// les côtes et les frontières en vert, les nuages en bleu.
ui.Image dessinerMonde(List<Float64List> terres, ui.Image nuages) {
  const l = 2048.0, h = 1024.0;
  // Couleur : trois calques de données, jamais montrés tels quels.
  const terre = Color(0xFFFF0000), cote = Color(0xFF00FF00);
  const bleu = Color(0xFF0000FF), noir = Color(0xFF000000);
  return _enImage(l, h, (c) {
    c.drawRect(const Rect.fromLTWH(0, 0, l, h), Paint()..color = noir);
    final traces = <Path>[];
    for (final t in terres) {
      final points = <Offset>[];
      var deborde = false;
      for (var i = 0; i + 1 < t.length; i += 2) {
        var x = (t[i + 1] + 180) / 360 * l;
        // La Russie passe de l'autre côté de la carte : on la suit, au lieu
        // de la refermer en travers du monde.
        if (points.isNotEmpty) {
          x += ((points.last.dx - x) / l).round() * l;
        }
        deborde |= x < 0 || x > l;
        points.add(Offset(x, (90 - t[i]) / 180 * h));
      }
      for (final decale in deborde ? [0.0, l, -l] : [0.0]) {
        traces.add(
          Path()..addPolygon([
            for (final p in points) p.translate(decale, 0),
          ], true),
        );
      }
    }
    for (final t in traces) {
      c.drawPath(t, Paint()..color = terre);
    }
    for (final t in traces) {
      c.drawPath(
        t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round
          ..blendMode = BlendMode.plus
          ..color = cote,
      );
    }
    c.drawImageRect(
      nuages,
      Rect.fromLTWH(0, 0, nuages.width + 0.0, nuages.height + 0.0),
      const Rect.fromLTWH(0, 0, l, h),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = BlendMode.plus
        ..colorFilter = const ColorFilter.mode(bleu, BlendMode.modulate),
    );
  });
}

/// Là où une personne a mangé, à plat, en lumières : [cote] points de large.
ui.Image dessinerVilles(
  List<({double latitude, double longitude, int tables})> etoiles,
  List<(int, int)> liens,
  double cote,
) {
  // Couleur : un calque de données (rouge), jamais montré tel quel.
  const rouge = Color(0xFFFF0000), noir = Color(0xFF000000);
  return _enImage(cote, cote / 2, (c) {
    c
      ..drawRect(Rect.fromLTWH(0, 0, cote, cote / 2), Paint()..color = noir)
      ..scale(cote / 360);
    Offset ou(int i) =>
        Offset(etoiles[i].longitude + 180, 90 - etoiles[i].latitude);
    for (final (a, b) in liens) {
      var de = ou(a), vers = ou(b);
      // Par le plus court : en passant par le bord de la carte.
      if ((de.dx - vers.dx).abs() > 180) {
        vers = vers.translate(de.dx > vers.dx ? 360 : -360, 0);
      }
      final milieu = Offset.lerp(
        de,
        vers,
        0.5,
      )!.translate(0, -math.min(16.0, (de - vers).distance * 0.16));
      for (final decale in [0.0, 360.0, -360.0]) {
        c.drawPath(
          Path()
            ..moveTo(de.dx + decale, de.dy)
            ..quadraticBezierTo(
              milieu.dx + decale,
              milieu.dy,
              vers.dx + decale,
              vers.dy,
            ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..blendMode = BlendMode.plus
            ..color = rouge.withValues(alpha: 0.42),
        );
      }
    }
    for (final (i, e) in etoiles.indexed) {
      final eclat = (math.log(1 + e.tables) / 4).clamp(0.25, 1.0);
      final r = 2.6 + 5.5 * eclat;
      final large =
          1.0 / math.max<double>(0.25, math.cos(e.latitude * math.pi / 180));
      c
        ..save()
        ..translate(ou(i).dx, ou(i).dy)
        ..scale(large, 1)
        ..drawCircle(
          Offset.zero,
          r,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.radial(
              Offset.zero,
              r,
              [
                rouge,
                rouge.withValues(alpha: 0.42 * eclat),
                rouge.withValues(alpha: 0.1),
                rouge.withValues(alpha: 0),
              ],
              const [0, 0.2, 0.5, 1],
            ),
        )
        ..restore();
    }
  });
}

ui.Image _enImage(double l, double h, void Function(Canvas c) peindre) {
  final e = ui.PictureRecorder();
  peindre(Canvas(e));
  final dessin = e.endRecording();
  final image = dessin.toImageSync(l.round(), h.round());
  dessin.dispose();
  return image;
}
