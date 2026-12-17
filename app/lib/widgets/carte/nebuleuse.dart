import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../theme/carte_tables.dart';
import 'cosmos.dart';

/// D'où l'on regarde la galaxie : on tourne autour de [vise], à [recul].
class VueGalaxie {
  VueGalaxie({
    required this.milieu,
    required this.tour,
    required this.penche,
    required this.recul,
    this.vise = (x: 0, y: 0, z: 0),
  }) : _ct = math.cos(tour),
       _st = math.sin(tour),
       _cp = math.cos(penche),
       _sp = math.sin(penche) {
    final v = _tourner(vise.x, vise.y, vise.z);
    _vx = v.x;
    _vy = v.y;
    _vz = v.z;
  }

  /// À ce recul, un point de la galaxie fait un point à l'écran.
  static const reculPose = 640.0;

  final Offset milieu;
  final double tour;
  final double penche;
  final double recul;
  final ({double x, double y, double z}) vise;
  final double _ct, _st, _cp, _sp;
  late final double _vx, _vy, _vz;

  ({double x, double y, double z}) _tourner(double x, double y, double z) {
    final x1 = x * _ct + z * _st, z1 = z * _ct - x * _st;
    return (x: x1, y: y * _cp - z1 * _sp, z: z1 * _cp + y * _sp);
  }

  /// D'où l'on regarde.
  ({double x, double y, double z}) get oeil {
    final a = versGalaxie(0, 0, -recul);
    return (x: vise.x + a.x, y: vise.y + a.y, z: vise.z + a.z);
  }

  /// À quelle profondeur est le cœur de la galaxie.
  double get loinDuCoeur => math.max(30, recul - _vz);

  /// Vers le cœur de la galaxie, depuis un point : droite, haut, vers nous.
  (double, double, double) versLeCoeur(double x, double y, double z) {
    final v = _tourner(-x, -y, -z);
    final l = math.max(1, math.sqrt(x * x + y * y + z * z));
    return (v.x / l, -v.y / l, -v.z / l);
  }

  /// Un déplacement vu de l'écran, dans la galaxie.
  ({double x, double y, double z}) versGalaxie(double x, double y, double z) {
    final y1 = y * _cp + z * _sp, z1 = z * _cp - y * _sp;
    return (x: x * _ct - z1 * _st, y: y1, z: x * _st + z1 * _ct);
  }

  /// Le dernier point placé : où, à quelle échelle (0 : derrière nous), et
  /// à quel point il se voit (ce qui nous frôle s'efface).
  double x = 0, y = 0, echelle = 0, vu = 0;

  void placer(double px, double py, double pz) {
    final x1 = px * _ct + pz * _st, z1 = pz * _ct - px * _st;
    final loin = recul + (z1 * _cp + py * _sp) - _vz;
    if (loin < 24) {
      echelle = vu = 0;
      return;
    }
    echelle = reculPose / loin;
    x = milieu.dx + (x1 - _vx) * echelle;
    y = milieu.dy + (py * _cp - z1 * _sp - _vy) * echelle;
    vu = ((loin - 24) / 130).clamp(0.0, 1.0);
  }
}

/// Une planète, pour le gaz qui l'entoure.
typedef FoyerDeGaz = ({
  double x,
  double y,
  double z,
  Color teinte,
  double taille,
  int groupe,
});

/// Un filament entre deux foyers ; plus [force] est grand, plus il brille.
typedef Filament = ({FoyerDeGaz de, FoyerDeGaz vers, double force});

/// Une nébuleuse autour de quelques planètes.
typedef _Amas = ({double x, double y, double z, double rayon, Color teinte});

/// La galaxie : un vrai volume de gaz (`assets/galaxie.frag`), ses bras
/// d'étoiles autour de moi, une nébuleuse autour de chaque groupe, des filaments entre celles qui se ressemblent.
class Nebuleuse {
  Nebuleuse({required this.foyers, required this.filaments, this.ampleur = 1}) {
    _composer();
  }

  final List<FoyerDeGaz> foyers;
  final List<Filament> filaments;

  /// La galaxie grandit avec ceux qui l'habitent.
  final double ampleur;

  final _amas = <_Amas>[];

  /// x, y, z, rayon de chaque étoile, et sa couleur.
  late final Float32List _etoiles;
  late final List<Color> _teintes;

  /// Autant que dans le programme graphique.
  static const _amasMax = 10;

  ui.Image? _rendu;
  static final ui.Image _point = _dessinerPoint();

  void dispose() => _rendu?.dispose();

  static ui.Image _dessinerPoint() {
    final e = ui.PictureRecorder();
    Canvas(e).drawCircle(
      const Offset(16, 16),
      16,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(16, 16),
          16,
          const [
            Color(0xFFFFFFFF), // Couleur : un masque, teinté au dessin.
            Color(0x55FFFFFF),
            Color(0x00FFFFFF),
          ],
          const [0, 0.28, 1],
        ),
    );
    return e.endRecording().toImageSync(32, 32);
  }

  /// Le plan du disque, de travers dans le ciel.
  static ({double x, double y, double z}) _disque(
    double r,
    double a,
    double h,
  ) {
    final x = r * math.cos(a), z = r * math.sin(a);
    const i = 0.95, t = -0.55;
    final y1 = h * math.cos(i) - z * math.sin(i);
    final z1 = h * math.sin(i) + z * math.cos(i);
    return (
      x: x * math.cos(t) - y1 * math.sin(t),
      y: x * math.sin(t) + y1 * math.cos(t),
      z: z1,
    );
  }

  double get _rayon => 430.0 * ampleur;

  static double _bras(int bras, double part) =>
      bras * math.pi * 1.06 + 1.1 + math.log(0.12 + part) * 2.3;

  void _composer() {
    final h = math.Random(23);
    double autour() => h.nextDouble() + h.nextDouble() - 1;
    const gaz = NuitDuCiel.gaz;

    // Les groupes les plus fournis ont leur nébuleuse.
    final groupes = <int, List<FoyerDeGaz>>{};
    for (final f in foyers) {
      (groupes[f.groupe] ??= []).add(f);
    }
    double poids(List<FoyerDeGaz> g) => g.fold(0, (n, f) => n + f.taille);
    final fournis = groupes.values.toList()
      ..sort((a, b) => poids(b).compareTo(poids(a)));
    for (final g in fournis.take(_amasMax)) {
      double milieu(double Function(FoyerDeGaz) de) =>
          g.fold(0.0, (n, f) => n + de(f)) / g.length;
      final x = milieu((f) => f.x), y = milieu((f) => f.y);
      final z = milieu((f) => f.z);
      final loin = g
          .map((f) {
            final dx = f.x - x, dy = f.y - y, dz = f.z - z;
            return math.sqrt(dx * dx + dy * dy + dz * dz);
          })
          .reduce(math.max);
      _amas.add((
        x: x,
        y: y,
        z: z,
        rayon: math.min(290, 120 + loin),
        teinte: g.first.teinte,
      ));
    }

    // Les étoiles : serrées dans les bras, rares ailleurs.
    const combien = 2000;
    _etoiles = Float32List(combien * 4);
    _teintes = [];
    for (var i = 0; i < combien; i++) {
      final double x, y, z;
      var part = 1.0;
      if (i % 5 == 0) {
        x = autour() * 620 * ampleur;
        y = autour() * 720 * ampleur;
        z = autour() * 560 * ampleur;
      } else {
        part = math.pow(h.nextDouble(), 0.75).toDouble();
        final b = h.nextInt(2);
        final p = _disque(
          part * _rayon * (b == 0 ? 1.1 : 0.86),
          _bras(b, part) + autour() * (0.3 + 0.35 * h.nextDouble()),
          autour() * (44 - 30 * part),
        );
        (x, y, z) = (p.x, p.y, p.z);
      }
      final gros = math.pow(h.nextDouble(), 9).toDouble();
      _etoiles
        ..[i * 4] = x
        ..[i * 4 + 1] = y
        ..[i * 4 + 2] = z
        ..[i * 4 + 3] = 0.9 + 1.1 * h.nextDouble() + 5 * gros;
      _teintes.add(
        Color.lerp(
          NuitDuCiel.etoiles[h.nextInt(NuitDuCiel.etoiles.length)],
          gaz[(part * 2.99).floor()],
          0.45 * h.nextDouble(),
        )!.withValues(alpha: 0.35 + 0.55 * h.nextDouble()),
      );
    }
  }

  /// [filets] : de 0 (pas encore) à 1 (les liens sont tirés).
  void peindre(
    Canvas c,
    Size taille,
    VueGalaxie vue,
    double temps,
    double filets,
  ) {
    _peindreEtoiles(c, taille, vue, temps, derriere: true);
    _peindreGaz(c, taille, vue, temps);
    _peindreEtoiles(c, taille, vue, temps, derriere: false);
    if (filets > 0) _peindreFilaments(c, vue, temps, filets);
  }

  /// Le gaz est flou : calculé moins fin que l'écran, il coûte vingt fois
  /// moins.
  static double _finesse = 0.66;
  double _lenteur = 16;

  /// Un téléphone qui peine ([ms] entre deux images) calcule le gaz moins
  /// fin : le mouvement compte plus que le détail.
  void alleger(double ms) {
    if (ms <= 0 || ms > 120) return;
    _lenteur += (ms - _lenteur) * 0.03;
    if (_lenteur < 23 || _finesse < 0.34) return;
    _finesse *= 0.8;
    _lenteur = 16;
  }

  void _peindreGaz(Canvas c, Size taille, VueGalaxie vue, double temps) {
    final s = Cosmos.galaxie, bruit = Cosmos.bruit;
    if (s == null || bruit == null) return;
    var i = 0;
    void f(double v) => s.setFloat(i++, v);
    void vec(({double x, double y, double z}) v) {
      f(v.x);
      f(v.y);
      f(v.z);
    }

    void teinter(Color v) {
      f(v.r);
      f(v.g);
      f(v.b);
    }

    f(vue.milieu.dx);
    f(vue.milieu.dy);
    vec(vue.oeil);
    vec(vue.versGalaxie(1 / VueGalaxie.reculPose, 0, 0));
    vec(vue.versGalaxie(0, 1 / VueGalaxie.reculPose, 0));
    vec(vue.versGalaxie(0, 0, 1));
    f(ampleur);
    f(temps);
    // Dans le gaz, l'œil s'habitue : il brille moins fort que de loin.
    f(0.3 + 0.7 * ((vue.loinDuCoeur - 120) / 480).clamp(0.0, 1.0));
    NuitDuCiel.gaz.forEach(teinter);
    for (var k = 0; k < _amasMax; k++) {
      final a = _amas.elementAtOrNull(k);
      vec(a == null ? (x: 0, y: 0, z: 0) : (x: a.x, y: a.y, z: a.z));
      f(a?.rayon ?? 0);
    }
    for (var k = 0; k < _amasMax; k++) {
      teinter(_amas.elementAtOrNull(k)?.teinte ?? NuitDuCiel.espaceBas);
    }
    s.setImageSampler(0, bruit, filterQuality: FilterQuality.low);

    final e = ui.PictureRecorder();
    Canvas(e)
      ..scale(_finesse)
      ..drawRect(Offset.zero & taille, Paint()..shader = s);
    final dessin = e.endRecording();
    _rendu?.dispose();
    final rendu = _rendu = dessin.toImageSync(
      (taille.width * _finesse).ceil(),
      (taille.height * _finesse).ceil(),
    );
    dessin.dispose();
    c.drawImageRect(
      rendu,
      Rect.fromLTWH(0, 0, rendu.width + 0.0, rendu.height + 0.0),
      Rect.fromLTWH(0, 0, rendu.width / _finesse, rendu.height / _finesse),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Les étoiles [derriere] le cœur, que le gaz cache ; puis celles devant.
  void _peindreEtoiles(
    Canvas c,
    Size taille,
    VueGalaxie vue,
    double temps, {
    required bool derriere,
  }) {
    final coeur = VueGalaxie.reculPose / vue.loinDuCoeur;
    final poses = <RSTransform>[];
    final couleurs = <Color>[];
    for (var i = 0; i < _teintes.length; i++) {
      vue.placer(_etoiles[i * 4], _etoiles[i * 4 + 1], _etoiles[i * 4 + 2]);
      if ((vue.echelle < coeur) != derriere ||
          vue.vu < 0.05 ||
          vue.x < -8 ||
          vue.y < -8 ||
          vue.x > taille.width + 8 ||
          vue.y > taille.height + 8) {
        continue;
      }
      final r = _etoiles[i * 4 + 3] * math.min(vue.echelle, 2.4);
      poses.add(RSTransform(r / 16, 0, vue.x - r, vue.y - r));
      final t = _teintes[i];
      final vif = i % 6 == 0 ? 0.65 + 0.35 * math.sin(temps * 1.7 + i) : 1.0;
      couleurs.add(
        t.withValues(alpha: (t.a * vue.vu * vif * vue.echelle).clamp(0.0, 1.0)),
      );
    }
    _points(c, poses, couleurs);
  }

  static void _points(
    Canvas c,
    List<RSTransform> poses,
    List<Color> couleurs,
  ) => c.drawAtlas(
    _point,
    poses,
    List.filled(poses.length, const Rect.fromLTWH(0, 0, 32, 32)),
    couleurs,
    BlendMode.modulate,
    null,
    Paint()
      ..blendMode = BlendMode.plus
      ..filterQuality = FilterQuality.low,
  );

  void _peindreFilaments(Canvas c, VueGalaxie vue, double temps, double part) {
    final poses = <RSTransform>[];
    final couleurs = <Color>[];
    for (final (i, l) in filaments.indexed) {
      final chemin = _Chemin(l, i);
      vue.placer(l.de.x, l.de.y, l.de.z);
      final a = Offset(vue.x, vue.y), vuA = vue.vu;
      vue.placer(l.vers.x, l.vers.y, l.vers.z);
      final b = Offset(vue.x, vue.y);
      final vu = math.min(vuA, vue.vu) * part;
      if (vu < 0.02 || (a - b).distance < 2) continue;
      // Un lien fort a plus de brins, qui s'enroulent.
      final brins = filaments.length > 40
          ? 1 + (l.force * 2).round()
          : 2 + (l.force * 4).round();
      for (var k = 0; k < brins; k++) {
        final trace = Path();
        var debut = true;
        for (var j = 0; j <= 26; j++) {
          final t = j / 26 * part;
          chemin.au(t, k, temps);
          vue.placer(chemin.x, chemin.y, chemin.z);
          if (vue.echelle == 0) {
            debut = true;
            continue;
          }
          debut ? trace.moveTo(vue.x, vue.y) : trace.lineTo(vue.x, vue.y);
          debut = false;
        }
        final fort = vu * (0.16 + 0.34 * l.force) * (k == 0 ? 1.5 : 0.8);
        final encre = Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(
            a,
            b,
            [
              l.de.teinte.withValues(alpha: fort),
              NuitDuCiel.aurore.withValues(alpha: fort * 0.8),
              l.vers.teinte.withValues(alpha: fort),
            ],
            const [0.05, 0.5, 0.95],
          );
        if (k == 0) {
          c.drawPath(
            trace,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6 + 8 * l.force
              ..strokeJoin = StrokeJoin.round
              ..blendMode = BlendMode.plus
              ..shader = ui.Gradient.linear(a, b, [
                l.de.teinte.withValues(alpha: fort * 0.16),
                l.vers.teinte.withValues(alpha: fort * 0.16),
              ]),
          );
        }
        c.drawPath(trace, encre..strokeWidth = 0.7 + (k == 0 ? l.force : 0));
      }
      // La lumière passe de l'un à l'autre.
      final grains = 2 + (l.force * 9).round();
      for (var k = 0; k < grains; k++) {
        final t = (k / grains + temps * (0.03 + 0.01 * (k % 3))) % 1;
        chemin.au(k.isEven ? t : 1 - t, k % brins, temps);
        vue.placer(chemin.x, chemin.y, chemin.z);
        if (vue.echelle == 0) continue;
        final r = (2.2 + 1.8 * l.force) * vue.echelle;
        poses.add(RSTransform(r / 16, 0, vue.x - r, vue.y - r));
        couleurs.add(
          NuitDuCiel.aurore.withValues(
            alpha: (vu * math.sin(t * math.pi) * 0.9).clamp(0.0, 1.0),
          ),
        );
      }
    }
    _points(c, poses, couleurs);
  }
}

/// Un filament va d'une planète à l'autre en se courbant.
class _Chemin {
  _Chemin(this.l, int rang) : phase = rang * 2.4 {
    final dx = l.vers.x - l.de.x, dy = l.vers.y - l.de.y;
    final long = math.max(1.0, math.sqrt(dx * dx + dy * dy));
    _nx = -dy / long;
    _ny = dx / long;
    _courbe = (rang.isEven ? 1 : -1) * (14 + (rang * 7) % 20);
  }

  final Filament l;
  final double phase;
  late final double _nx, _ny, _courbe;
  double x = 0, y = 0, z = 0;

  void au(double t, int brin, double temps) {
    final creux = math.sin(t * math.pi);
    final a = phase + brin * 1.9 + t * (3 + brin % 3) + temps * 0.25;
    final large = creux * (brin == 0 ? 0 : 7.0 + 3 * (brin % 3));
    final cote = creux * _courbe + large * math.sin(a);
    x = l.de.x + (l.vers.x - l.de.x) * t + _nx * cote;
    y = l.de.y + (l.vers.y - l.de.y) * t + _ny * cote;
    z = l.de.z + (l.vers.z - l.de.z) * t + large * math.cos(a) + creux * 12;
  }
}
