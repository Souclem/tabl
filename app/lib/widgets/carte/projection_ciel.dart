import 'dart:math' as math;

import 'calques_tables.dart' show CameraCarte;

/// Un endroit du ciel : sa place sur la Terre ronde et sur la carte à plat.
class PointDuCiel {
  factory PointDuCiel(double latitude, double longitude) {
    final phi = latitude.clamp(-85.0, 85.0) * math.pi / 180;
    final lambda = longitude * math.pi / 180;
    return PointDuCiel._(
      math.cos(phi) * math.sin(lambda),
      math.sin(phi),
      math.cos(phi) * math.cos(lambda),
      longitude / 360 + 0.5,
      0.5 - math.log(math.tan(math.pi / 4 + phi / 2)) / (2 * math.pi),
    );
  }

  const PointDuCiel._(this.ux, this.uy, this.uz, this.mx, this.my);

  /// Sur la Terre ronde, de rayon 1.
  final double ux;
  final double uy;
  final double uz;

  /// Sur la carte à plat (Mercator, de 0 à 1).
  final double mx;
  final double my;

  /// Le chemin le plus court sur la Terre, de [a] à [b], un peu bombé vers
  /// le nord : [n] + 1 points.
  static List<PointDuCiel> chemin(PointDuCiel a, PointDuCiel b, int n) {
    final cos = (a.ux * b.ux + a.uy * b.uy + a.uz * b.uz).clamp(-1.0, 1.0);
    final angle = math.acos(cos);
    final sin = math.sin(angle);
    // De côté : perpendiculaire au trajet, vers le nord.
    var cx = a.uy * b.uz - a.uz * b.uy;
    var cy = a.uz * b.ux - a.ux * b.uz;
    var cz = a.ux * b.uy - a.uy * b.ux;
    final l = math.sqrt(cx * cx + cy * cy + cz * cz);
    final sens = (cy < 0 ? -1 : 1) / math.max(l, 1e-12);
    cx *= sens;
    cy *= sens;
    cz *= sens;
    final bombe = 0.08 * math.min(angle, 0.7);
    return [
      for (var i = 0; i <= n; i++)
        () {
          final t = i / n;
          final ka = sin < 1e-6 ? 1 - t : math.sin((1 - t) * angle) / sin;
          final kb = sin < 1e-6 ? t : math.sin(t * angle) / sin;
          final k = l < 1e-12 ? 0.0 : bombe * math.sin(math.pi * t);
          final x = a.ux * ka + b.ux * kb + cx * k;
          final y = a.uy * ka + b.uy * kb + cy * k;
          final z = a.uz * ka + b.uz * kb + cz * k;
          final r = math.sqrt(x * x + y * y + z * z);
          return PointDuCiel(
            math.asin((y / r).clamp(-1.0, 1.0)) * 180 / math.pi,
            math.atan2(x, z) * 180 / math.pi,
          );
        }(),
    ];
  }
}

/// Où tombe un endroit à l'écran, exactement comme la carte de Mapbox le
/// dessine : une Terre ronde de loin, qui se déplie entre les zooms 5 et 6.
class ProjectionCiel {
  ProjectionCiel(CameraCarte c)
    : largeur = c.largeur,
      hauteur = c.hauteur,
      zoom = c.zoom,
      cx = (c.largeur + c.margeGauche - c.margeDroite) / 2,
      cy = (c.hauteur + c.margeHaut - c.margeBas) / 2,
      _monde = 512 * math.pow(2, c.zoom).toDouble(),
      _recul = 1.5 * c.hauteur,
      _centre = PointDuCiel(c.latitude, c.longitude) {
    final phi = c.latitude * math.pi / 180,
        lambda = c.longitude * math.pi / 180;
    _sinPhi = math.sin(phi);
    _cosPhi = math.cos(phi);
    _sinLambda = math.sin(lambda);
    _cosLambda = math.cos(lambda);
    _sinCap = math.sin(c.cap * math.pi / 180);
    _cosCap = math.cos(c.cap * math.pi / 180);
    final t = ((c.zoom - 5) / 1).clamp(0.0, 1.0);
    plat = t * t * (3 - 2 * t);
    // De loin, Mapbox garde l'échelle de la latitude 45 ; de près, celle
    // du milieu de l'écran.
    final echelle =
        math.sqrt2 + (1 / math.max(0.05, _cosPhi) - math.sqrt2) * plat;
    rayon = _monde / (2 * math.pi) * echelle;
    final d = _recul + rayon;
    bord = _recul * rayon / math.sqrt(d * d - rayon * rayon);
    _horizon = rayon * rayon / d;
  }

  final double largeur;
  final double hauteur;
  final double zoom;

  /// Le milieu de la Terre à l'écran.
  final double cx;
  final double cy;

  /// De 0 (une boule) à 1 (une carte à plat).
  late final double plat;

  /// Le rayon de la Terre, et celui de son bord tel qu'on le voit.
  late final double rayon;
  late final double bord;

  final double _monde;
  final double _recul;
  final PointDuCiel _centre;
  late final double _sinPhi;
  late final double _cosPhi;
  late final double _sinLambda;
  late final double _cosLambda;
  late final double _horizon;
  late final double _sinCap;
  late final double _cosCap;

  /// Vers où la Terre est tournée, de -1 à 1 : sans saut quand un pôle
  /// passe au milieu, contrairement à la longitude.
  double get tourX => -_sinLambda * _cosCap + _sinPhi * _cosLambda * _sinCap;
  double get tourY => _sinPhi;

  /// Le résultat du dernier [placer] : où, et combien on le voit (0 de
  /// l'autre côté de la Terre).
  double x = 0;
  double y = 0;
  double vu = 0;

  /// [altitude] : au-dessus du sol, en rayons de la Terre.
  void placer(PointDuCiel p, [double altitude = 0]) {
    var gx = 0.0, gy = 0.0, gvu = 1.0;
    if (plat < 1) {
      final ex = p.ux * _cosLambda - p.uz * _sinLambda;
      final ez = p.ux * _sinLambda + p.uz * _cosLambda;
      final ny = p.uy * _cosPhi - ez * _sinPhi;
      final nz = p.uy * _sinPhi + ez * _cosPhi;
      final r = rayon * (1 + altitude * (1 - plat));
      final k = _recul / (_recul + rayon - nz * r);
      gx = ex * r * k;
      gy = -ny * r * k;
      // Derrière l'horizon, sauf ce qui dépasse du bord.
      final derriere = ((nz * r - _horizon) / (0.10 * rayon)).clamp(0.0, 1.0);
      final depasse = ((math.sqrt(gx * gx + gy * gy) - bord) / 3).clamp(
        0.0,
        1.0,
      );
      gvu = math.max(derriere, depasse);
    }
    if (plat > 0) {
      var dx = p.mx - _centre.mx;
      dx -= dx.roundToDouble();
      final px = dx * _monde, py = (p.my - _centre.my) * _monde;
      gx += (px - gx) * plat;
      gy += (py - gy) * plat;
      gvu += (1 - gvu) * plat;
    }
    x = cx + gx * _cosCap + gy * _sinCap;
    y = cy + gy * _cosCap - gx * _sinCap;
    vu = gvu;
  }
}
