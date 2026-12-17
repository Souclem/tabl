import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Ce que la galaxie demande à la puce graphique, préparé une fois pour
/// toutes : ses deux programmes (`assets/*.frag`) et un cube de bruit, d'où
/// viennent le gaz et les nuages.
abstract final class Cosmos {
  static ui.FragmentShader? galaxie;
  static ui.FragmentShader? planete;

  /// Le cube de bruit, en 8 × 8 tranches bordées d'un point.
  static ui.Image? bruit;

  /// Des nuages à plat, pour les planètes.
  static ui.Image? nuages;

  static bool get pret => nuages != null && planete != null;

  static Future<void>? _enCours;

  /// Si la puce n'en veut pas, on reste devant sa Terre.
  static Future<void> preparer() => _enCours ??= () async {
    try {
      final (g, p, (cube, plat)) = await (
        ui.FragmentProgram.fromAsset('assets/galaxie.frag'),
        ui.FragmentProgram.fromAsset('assets/planete.frag'),
        compute(calculerBruit, null),
      ).wait;
      bruit = await _image(cube, 528, 528);
      galaxie = g.fragmentShader();
      planete = p.fragmentShader();
      nuages = await _image(plat, 512, 256);
    } catch (e) {
      debugPrint('Cosmos: $e');
    }
  }();

  static Future<ui.Image> _image(Uint8List pixels, int l, int h) {
    final fini = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      l,
      h,
      ui.PixelFormat.rgba8888,
      fini.complete,
    );
    return fini.future;
  }
}

/// Un cube de 64 points de côté qui se répète sans couture : de grandes
/// masses (rouge), des crêtes fines (vert), une dérive (bleu). Et des nuages
/// enroulés autour d'une boule, à plat.
@visibleForTesting
(Uint8List, Uint8List) calculerBruit(void _) {
  final h = math.Random(4);
  final hasard = Float64List.fromList([
    for (var i = 0; i < 4096; i++) h.nextDouble(),
  ]);
  double au(int x, int y, int z, int g) =>
      hasard[(x + y * 157 + z * 1013 + g * 331) & 4095];

  // Un bruit doux qui se répète tous les [n].
  double bruit(double x, double y, double z, int n, int g) {
    final xi = x.floor(), yi = y.floor(), zi = z.floor();
    double s(double t) => t * t * t * (t * (t * 6 - 15) + 10);
    final u = s(x - xi), v = s(y - yi), w = s(z - zi);
    final x0 = xi % n, x1 = (xi + 1) % n, y0 = yi % n, y1 = (yi + 1) % n;
    final z0 = zi % n, z1 = (zi + 1) % n;
    double l(double a, double b, double t) => a + (b - a) * t;
    return l(
      l(
        l(au(x0, y0, z0, g), au(x1, y0, z0, g), u),
        l(au(x0, y1, z0, g), au(x1, y1, z0, g), u),
        v,
      ),
      l(
        l(au(x0, y0, z1, g), au(x1, y0, z1, g), u),
        l(au(x0, y1, z1, g), au(x1, y1, z1, g), u),
        v,
      ),
      w,
    );
  }

  double masses(double x, double y, double z, int n, int g, int octaves) {
    var somme = 0.0, force = 0.5, total = 0.0;
    for (var i = 0; i < octaves; i++) {
      final f = 1 << i;
      somme += bruit(x * f, y * f, z * f, n * f, g + i) * force;
      total += force;
      force *= 0.52;
    }
    return somme / total;
  }

  double cretes(double x, double y, double z, int n, int g) {
    var somme = 0.0, force = 0.5, total = 0.0;
    for (var i = 0; i < 3; i++) {
      final f = 1 << i;
      final b = 1 - (2 * bruit(x * f, y * f, z * f, n * f, g + i) - 1).abs();
      somme += b * b * force;
      total += force;
      force *= 0.5;
    }
    return somme / total;
  }

  int octet(double v) => (v.clamp(0.0, 1.0) * 255).round();
  double tendre(double v) => ((v - 0.5) * 1.75 + 0.5).clamp(0.0, 1.0);

  final cube = Uint8List(64 * 64 * 64 * 3);
  for (var z = 0, i = 0; z < 64; z++) {
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++, i += 3) {
        final px = x / 16, py = y / 16, pz = z / 16;
        cube[i] = octet(tendre(masses(px, py, pz, 4, 0, 4)));
        cube[i + 1] = octet(cretes(px, py, pz, 4, 11));
        cube[i + 2] = octet(tendre(masses(px, py, pz, 4, 23, 2)));
      }
    }
  }
  const cote = 528;
  final atlas = Uint8List(cote * cote * 4);
  for (var y = 0; y < cote; y++) {
    for (var x = 0; x < cote; x++) {
      final z = x ~/ 66 + 8 * (y ~/ 66);
      // Le bord reprend l'autre côté : lisser ne fait pas de couture.
      final cx = (x % 66 + 63) % 64, cy = (y % 66 + 63) % 64;
      final de = (z * 4096 + cy * 64 + cx) * 3, vers = (y * cote + x) * 4;
      atlas[vers] = cube[de];
      atlas[vers + 1] = cube[de + 1];
      atlas[vers + 2] = cube[de + 2];
      atlas[vers + 3] = 255;
    }
  }

  final plat = Uint8List(512 * 256 * 4);
  for (var y = 0; y < 256; y++) {
    final phi = (0.5 - y / 256) * math.pi;
    for (var x = 0; x < 512; x++) {
      final l = x / 512 * 2 * math.pi;
      final bx = math.cos(phi) * math.sin(l) * 2 + 8;
      final by = math.sin(phi) * 3.4 + 8,
          bz = math.cos(phi) * math.cos(l) * 2 + 8;
      final tord = masses(bx, by, bz, 32, 40, 2);
      final n = octet(
        tendre(masses(bx + tord * 1.6, by + tord * 0.5, bz, 32, 50, 5)),
      );
      final i = (y * 512 + x) * 4;
      plat[i] = plat[i + 1] = plat[i + 2] = n;
      plat[i + 3] = 255;
    }
  }
  return (atlas, plat);
}
