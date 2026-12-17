import 'dart:math' as math;

import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CameraCarte _camera(
  double zoom, {
  double latitude = 46,
  double longitude = 8,
  double cap = 0,
}) => (
  latitude: latitude,
  longitude: longitude,
  zoom: zoom,
  largeur: 390,
  hauteur: 844,
  margeHaut: 0,
  margeBas: 0,
  margeGauche: 0,
  margeDroite: 0,
  cap: cap,
);

AmasNuit _amas(
  String nom,
  double latitude,
  double longitude,
  int tables,
  double rang,
) => AmasNuit(
  cle: nom,
  nom: nom,
  detail: '$tables tables',
  tables: tables,
  rayon: 12,
  rang: rang,
  latitude: latitude,
  longitude: longitude,
);

NuitEtoilee _ciel({int niveaux = 9}) => NuitEtoilee(
  niveaux: [
    for (var z = 0; z < niveaux; z++)
      (
        amas: [
          _amas('Liège', 50.64, 5.57, 12, 0),
          _amas('Rome', 41.9, 12.5, 1, 0.5),
          _amas('Auckland', -36.85, 174.76, 1, 1),
        ],
        liens: const [
          (de: 0, vers: 1, dans: 0, principal: true),
          (de: 1, vers: 2, dans: 1, principal: true),
        ],
      ),
  ],
  etoiles: [
    for (var i = 0; i < 14; i++)
      EtoileNuit(
        repas: 1 + i % 4,
        rang: i / 13,
        amas: List.filled(niveaux, i < 12 ? 0 : i - 11),
        latitude: i < 12
            ? 50.64
            : i == 12
            ? 41.9
            : -36.85,
        longitude: i < 12
            ? 5.57
            : i == 12
            ? 12.5
            : 174.76,
      ),
  ],
);

void main() {
  group('la Terre ronde, comme Mapbox la dessine', () {
    test('le centre de la carte tombe au milieu de l’écran', () {
      for (final zoom in [0.95, 3.2, 5.5, 8.0]) {
        final p = ProjectionCiel(_camera(zoom))..placer(PointDuCiel(46, 8));
        expect(p.x, closeTo(195, 0.01), reason: '$zoom');
        expect(p.y, closeTo(422, 0.01), reason: '$zoom');
        expect(p.vu, closeTo(1, 0.01), reason: '$zoom');
      }
    });

    test('l’autre côté de la Terre ne se voit pas', () {
      final p = ProjectionCiel(_camera(0.95))
        ..placer(PointDuCiel(-36.85, 174.76));
      expect(p.vu, 0);
    });

    test('elle se déplie sans à-coup', () {
      double x(double zoom) =>
          (ProjectionCiel(_camera(zoom))..placer(PointDuCiel(47, 10))).x;
      for (var z = 4.8; z < 6.2; z += 0.01) {
        expect((x(z + 0.01) - x(z)).abs(), lessThan(3), reason: '$z');
      }
    });

    test('un trajet part d’une ville et arrive à l’autre, même la même', () {
      final a = PointDuCiel(50.64, 5.57), b = PointDuCiel(-36.85, 174.76);
      final c = PointDuCiel.chemin(a, b, 28);
      expect(c, hasLength(29));
      expect(c.first.mx, closeTo(a.mx, 1e-6));
      expect(c.last.my, closeTo(b.my, 1e-6));
      expect(PointDuCiel.chemin(a, a, 4).every((p) => p.mx.isFinite), isTrue);
    });
  });

  group('la Terre qu’on fait rouler', () {
    const rayon = 200.0;
    ViseeGlobe rouler(
      GlobeLibre g,
      double dx,
      double dy, {
      int fois = 60,
      void Function(ViseeGlobe)? chaque,
    }) {
      late ViseeGlobe v;
      for (var i = 0; i < fois; i++) {
        g.glisser(dx / fois, dy / fois, rayon);
        v = g.avancer(1 / 60, rayon, tenu: true).visee;
        chaque?.call(v);
      }
      return v;
    }

    (double, double) place(ViseeGlobe v, double lat, double lng) {
      final p = ProjectionCiel(
        _camera(0.95, latitude: v.latitude, longitude: v.longitude, cap: v.cap),
      )..placer(PointDuCiel(lat, lng));
      return (p.x, p.y);
    }

    test('posée sans bouger, elle reste où elle est', () {
      final g = GlobeLibre()..saisir((latitude: 46, longitude: 8, cap: 20));
      final v = g.avancer(1 / 60, rayon, tenu: true).visee;
      expect(v.latitude, closeTo(46, 1e-6));
      expect(v.longitude, closeTo(8, 1e-6));
      expect(v.cap, closeTo(20, 1e-6));
    });

    test('elle suit le doigt : vers le bas, on monte au nord ; vers la '
        'droite, à l’ouest', () {
      final g = GlobeLibre()..saisir((latitude: 0, longitude: 0, cap: 0));
      expect(rouler(g, 0, 100).latitude, closeTo(100 / rayon * 57.3, 0.1));
      g.saisir((latitude: 0, longitude: 0, cap: 0));
      expect(rouler(g, 100, 0).longitude, closeTo(-100 / rayon * 57.3, 0.1));
    });

    test('du nord au sud sans fin, par-dessus les pôles, sans un saut', () {
      final g = GlobeLibre()..saisir((latitude: 50, longitude: 5, cap: 0));
      final avant = [
        for (final (la, lo) in const [(50.0, 5.0), (80.0, 5.0), (70.0, -170.0)])
          (la, lo),
      ];
      var v = (latitude: 50.0, longitude: 5.0, cap: 0.0);
      var places = [for (final (a, b) in avant) place(v, a, b)];
      var saut = 0.0;
      // Un tour complet, un peu de travers.
      rouler(
        g,
        3,
        rayon * 2 * math.pi,
        fois: 240,
        chaque: (n) {
          v = n;
          final ici = [for (final (a, b) in avant) place(v, a, b)];
          for (var i = 0; i < ici.length; i++) {
            final dx = ici[i].$1 - places[i].$1, dy = ici[i].$2 - places[i].$2;
            saut = math.max(saut, math.sqrt(dx * dx + dy * dy));
          }
          places = ici;
          expect(v.latitude.abs(), lessThanOrEqualTo(85.01));
        },
      );
      // Cinq points par image au doigt, un peu plus en contournant le
      // pôle ; sans le contourner, la Terre bondirait de 35 points.
      expect(saut, lessThan(18));
      expect(v.latitude, closeTo(50, 2));
      expect(v.longitude, closeTo(5, 4));
    });

    test('elle continue sur son élan, s’arrête, et se redresse', () {
      final g = GlobeLibre()..saisir((latitude: 30, longitude: 0, cap: 25));
      g.lacher(600, 0);
      var r = g.avancer(1 / 60, rayon, tenu: false);
      var fois = 0;
      while (r.bouge && fois++ < 600) {
        r = g.avancer(1 / 60, rayon, tenu: false);
      }
      expect(fois, inInclusiveRange(30, 400));
      expect(r.visee.cap.abs(), lessThan(1));
      expect(r.visee.longitude, lessThan(-20));
    });
  });

  group('le ciel', () {
    Future<ValueNotifier<CameraCarte?>> poser(
      WidgetTester tester,
      NuitEtoilee ciel, {
      bool sansAnimation = false,
    }) async {
      final camera = ValueNotifier<CameraCarte?>(null);
      addTearDown(camera.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: sansAnimation),
            child: TablCielDeNuit(
              ciel: ciel,
              camera: camera,
              nuit: (pleine: 8, finie: 9),
            ),
          ),
        ),
      );
      return camera;
    }

    testWidgets('se dessine de la rue à l’espace, et tourne avec la Terre', (
      tester,
    ) async {
      final camera = await poser(tester, _ciel());
      for (var zoom = 9.5; zoom > 0.3; zoom -= 0.25) {
        camera.value = _camera(zoom);
        await tester.pump(const Duration(milliseconds: 120));
      }
      for (var l = -180.0; l <= 180; l += 45) {
        camera.value = _camera(0.95, latitude: l / 3, longitude: l);
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('ne tourne que de loin, et jamais sans restaurant', (
      tester,
    ) async {
      final camera = await poser(tester, _ciel());
      // S'il tournait, l'attente ne finirait pas.
      await tester.pumpAndSettle();
      camera.value = _camera(5);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isTrue);
      camera.value = _camera(12);
      await tester.pumpAndSettle();

      final autre = await poser(tester, NuitEtoilee.vide);
      autre.value = _camera(2);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('immobile quand le téléphone réduit les animations', (
      tester,
    ) async {
      final camera = await poser(tester, _ciel(), sansAnimation: true);
      camera.value = _camera(2);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
