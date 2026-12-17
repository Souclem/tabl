// Vérification visuelle de la Constellation (vue Moi de l'Explorer, quand
// on s'éloigne) sur la vraie carte : de la rue à la Terre entière.
// Services simulés : rien n'est lu ni écrit dans la vraie base.
//
//   flutter test integration_test/constellation_visuel_test.dart \
//     -d <simulateur> --dart-define-from-file=.env
//     [--dart-define=SOMBRE=true] [--dart-define=SEULEMENT=film]
//
// Chaque « CAPTURE:nom » du journal marque le moment d'une capture d'écran.
import 'dart:math' as math;
import 'dart:ui' show FrameTiming;

import 'package:app/config_mapbox.dart';
import 'package:app/ecrans/ecran_carte.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/services/services_simules.dart';

const _sombre = bool.fromEnvironment('SOMBRE');
const _seulement = String.fromEnvironment('SEULEMENT');

/// Peu de restaurants, dans une seule région : le ciel d'un nouveau venu.
const _peu = bool.fromEnvironment('PEU');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la constellation, de la rue à la Terre entière', (tester) async {
    MapboxOptions.setAccessToken(ConfigMapbox.token);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        theme: _sombre ? TablTheme.nuit() : TablTheme.charte(),
        debugShowCheckedModeBanner: false,
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: EcranCarte(
          carteService: _FauxCarte(),
          abonnementService: const _FauxAbonnements(),
          estOnglet: false,
        ),
      ),
    );
    await _attendre(tester, 9);
    final carte = tester
        .widget<TablCarteMapbox>(find.byType(TablCarteMapbox))
        .controleur!;

    Future<void> capturer(String nom) async {
      debugPrint('CAPTURE:$nom');
      await _attendre(tester, 3);
    }

    Future<void> aller(String nom, double lat, double lng, double zoom) async {
      await carte.centrerSur(lat, lng, zoom: zoom);
      await _attendre(tester, 4.5);
      await capturer(nom);
    }

    final taille = tester.view.physicalSize / tester.view.devicePixelRatio;
    await tester.dragFrom(
      Offset(taille.width / 2, taille.height * 0.742),
      const Offset(0, 320),
    );
    await _attendre(tester, 1.5);
    await tester.tap(find.bySemanticsLabel(ModeExplorer.mesAdresses.libelle));
    await _attendre(tester, 3);

    if (_seulement == 'couleurs') {
      await aller('04-belgique', 50.7, 4.7, 6.6);
      await aller('06-europe', 46.5, 5, 3.6);
      await aller('08-terre', 42, 8, 0.95);
      return;
    }

    // Plus loin que la Terre : on continue de pincer, les planètes des
    // autres arrivent ; on en touche une.
    if (_seulement == 'planetes') {
      await aller('20-terre', 46, 8, 0.6);
      final galaxie = tester.widget<TablGalaxie>(find.byType(TablGalaxie));
      debugPrint(
        'PLANETES:zoom ${galaxie.camera.value?.zoom}, '
        '${galaxie.autres.length} planètes, ${galaxie.terres.length} terres',
      );
      debugPrint('CAPTURE:film');
      await _attendre(tester, 1);
      final images = <double>[], rendus = <double>[];
      void mesurer(List<FrameTiming> t) {
        for (final f in t) {
          images.add(f.buildDuration.inMicroseconds / 1000);
          rendus.add(f.rasterDuration.inMicroseconds / 1000);
        }
      }

      WidgetsBinding.instance.addTimingsCallback(mesurer);
      final milieu = Offset(taille.width / 2, taille.height * 0.45);
      final a = await tester.startGesture(
        milieu - const Offset(120, 0),
        pointer: 11,
      );
      final b = await tester.startGesture(
        milieu + const Offset(120, 0),
        pointer: 12,
      );
      for (var i = 0; i < 70; i++) {
        await a.moveBy(const Offset(1, 0));
        await b.moveBy(const Offset(-1, 0));
        await tester.pump(const Duration(milliseconds: 16));
        if (i == 30) await capturer('21-en-chemin');
      }
      await a.up();
      await b.up();
      await _attendre(tester, 2);
      await capturer('22-planetes');
      // La fluidité devant la galaxie, qui tourne.
      images.clear();
      rendus.clear();
      await tester.timedDragFrom(
        milieu,
        const Offset(150, 0),
        const Duration(seconds: 2),
      );
      await _attendre(tester, 1);
      debugPrint(
        'GALAXIE:dessin ${([...rendus]..sort())[rendus.length ~/ 2]} / '
        '${([...rendus]..sort())[(rendus.length * 0.95).floor()]} ms, calcul '
        '${([...images]..sort())[(images.length * 0.95).floor()]}',
      );
      await tester.timedDragFrom(
        milieu + const Offset(0, 60),
        const Offset(-90, -120),
        const Duration(milliseconds: 500),
      );
      await _attendre(tester, 1.5);
      await capturer('23-glisse');
      await tester.timedDragFrom(
        milieu - const Offset(0, 60),
        const Offset(90, 120),
        const Duration(milliseconds: 500),
      );
      await _attendre(tester, 1.5);
      await tester.tap(find.bySemanticsLabel('emma').first);
      await _attendre(tester, 0.35);
      debugPrint('CAPTURE:24-plongee');
      await _attendre(tester, 4);
      await capturer('25-chez-emma');
      // On s'approche de sa Terre, puis on repart dans la galaxie.
      await aller('26-emma-pres', 50.7, 4.7, 6.6);
      await aller('27-emma-loin', 46, 8, 0.6);
      final c = await tester.startGesture(
        milieu - const Offset(120, 0),
        pointer: 21,
      );
      final e = await tester.startGesture(
        milieu + const Offset(120, 0),
        pointer: 22,
      );
      for (var i = 0; i < 70; i++) {
        await c.moveBy(const Offset(1, 0));
        await e.moveBy(const Offset(-1, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await c.up();
      await e.up();
      await _attendre(tester, 2);
      // On s'approche d'un coin de la galaxie, sans entrer nulle part.
      final f = await tester.startGesture(
        Offset(taille.width * 0.5, taille.height * 0.62),
        pointer: 31,
      );
      final g = await tester.startGesture(
        Offset(taille.width * 0.6, taille.height * 0.66),
        pointer: 32,
      );
      for (var i = 0; i < 45; i++) {
        await f.moveBy(const Offset(-1.6, -1));
        await g.moveBy(const Offset(1.6, 1));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await f.up();
      await g.up();
      await _attendre(tester, 1.5);
      await capturer('28-promenade');
      debugPrint('FILM:fin');
      double au(List<double> l, double q) =>
          ([...l]..sort())[((l.length - 1) * q).floor()];
      debugPrint(
        'FLUIDITE:${images.length} images ; calcul ${au(images, 0.5)} / '
        '${au(images, 0.95)} / ${au(images, 1)} ; dessin ${au(rendus, 0.5)} / '
        '${au(rendus, 0.95)} / ${au(rendus, 1)}',
      );
      await _attendre(tester, 1);
      return;
    }

    if (_seulement == 'film') {
      // À filmer : on s'éloigne de la rue jusqu'à l'espace, on tourne, et on
      // redescend.
      carte.placer(50.6412, 5.5718, 13);
      await _attendre(tester, 4);
      debugPrint('CAPTURE:film');
      final images = <double>[], rendus = <double>[];
      WidgetsBinding.instance.addTimingsCallback((t) {
        for (final f in t) {
          images.add(f.buildDuration.inMicroseconds / 1000);
          rendus.add(f.rasterDuration.inMicroseconds / 1000);
        }
      });
      await _attendre(tester, 1.5);
      Future<void> voyage(
        (double, double, double) de,
        (double, double, double) vers,
        double duree,
      ) async {
        final debut = DateTime.now();
        while (true) {
          final t = math.min(
            1.0,
            DateTime.now().difference(debut).inMilliseconds / (duree * 1000),
          );
          final e = t * t * (3 - 2 * t);
          carte.placer(
            de.$1 + (vers.$1 - de.$1) * e,
            de.$2 + (vers.$2 - de.$2) * e,
            de.$3 + (vers.$3 - de.$3) * e,
          );
          await tester.pump(const Duration(milliseconds: 16));
          if (t >= 1) return;
        }
      }

      await voyage((50.6412, 5.5718, 13), (50.64, 5.3, 6.6), 4);
      await _attendre(tester, 1.5);
      await voyage((50.64, 5.3, 6.6), (46, 8, 0.95), 5);
      await _attendre(tester, 2.5);
      await voyage((46, 8, 0.95), (30, 100, 0.95), 4);
      await _attendre(tester, 1);
      await voyage((30, 100, 0.95), (48, 6, 4), 4);
      await _attendre(tester, 2);
      debugPrint('FILM:fin');
      String mesure(List<double> l) {
        final t = [...l]..sort();
        return 'milieu ${t[t.length ~/ 2].toStringAsFixed(1)} ms, '
            '95 % ${t[(t.length * 0.95).floor()].toStringAsFixed(1)} ms';
      }

      debugPrint(
        'FLUIDITE:${images.length} images ; calcul ${mesure(images)} ; '
        'dessin ${mesure(rendus)}',
      );
      await _attendre(tester, 2);
      return;
    }

    await aller('01-ville', 50.6412, 5.5718, 11.5);
    await aller('02-crepuscule', 50.64, 5.45, 8.6);
    await aller('03-etoiles', 50.64, 5.3, 7.6);
    await aller('04-belgique', 50.7, 4.7, 6.6);
    await aller('05-pays', 49.6, 4.2, 5.4);
    // Les étoiles tombent là où Mapbox met leurs villes.
    for (final (lat, lng, zoom) in const [
      (49.6, 4.2, 5.4),
      (46.0, 5.0, 3.2),
      (46.0, 8.0, 0.95),
    ]) {
      carte.placer(lat, lng, zoom);
      await _attendre(tester, 1.5);
      final ciel = tester.widget<TablCielDeNuit>(find.byType(TablCielDeNuit));
      final p = ProjectionCiel(ciel.camera.value!);
      for (final (nom, la, lo) in const [
        ('Liège', 50.64, 5.57),
        ('Lisbonne', 38.72, -9.14),
        ('Rome', 41.9, 12.5),
      ]) {
        p.placer(PointDuCiel(la, lo));
        final vrai = await carte.pixel(la, lo);
        debugPrint(
          'ECART:$zoom $nom calculé ${p.x.toStringAsFixed(1)},'
          '${p.y.toStringAsFixed(1)} Mapbox ${vrai?.dx.toStringAsFixed(1)},'
          '${vrai?.dy.toStringAsFixed(1)}',
        );
      }
    }
    await aller('06-europe', 46.5, 5, 3.6);
    await aller('07-continent', 45, 10, 2.4);
    await aller('08-terre', 42, 8, 0.95);
    await aller('09-terre-asie', 25, 110, 0.95);
    await aller('10-terre-ameriques', 15, -70, 1.1);
    // Une galaxie touchée s'ouvre.
    // La Terre roule sous le doigt, par-dessus le pôle, et Mapbox la
    // montre là où le ciel la dessine.
    await aller('13-avant-rouler', 45, 8, 0.95);
    final milieu = Offset(taille.width / 2, taille.height * 0.5);
    for (final (nom, geste) in const [
      ('14-pole', Offset(0, 170)),
      ('15-autre-cote', Offset(0, 170)),
      ('16-sud', Offset(40, 170)),
      ('17-travers', Offset(-150, -120)),
    ]) {
      await tester.timedDragFrom(
        milieu - geste / 2,
        geste,
        const Duration(milliseconds: 700),
      );
      await _attendre(tester, 2.5);
      final camera = tester
          .widget<TablCielDeNuit>(find.byType(TablCielDeNuit))
          .camera
          .value!;
      debugPrint(
        'ROULE:$nom ${camera.latitude.toStringAsFixed(1)} '
        '${camera.longitude.toStringAsFixed(1)} '
        'cap ${camera.cap.toStringAsFixed(1)}',
      );
      final p = ProjectionCiel(camera);
      for (final (la, lo) in const [(64.0, -20.0), (10.0, 100.0)]) {
        p.placer(PointDuCiel(la, lo));
        final vrai = await carte.pixel(la, lo);
        debugPrint(
          'ECART:$nom calculé ${p.x.toStringAsFixed(1)},'
          '${p.y.toStringAsFixed(1)} (vu ${p.vu.toStringAsFixed(1)}) Mapbox '
          '${vrai?.dx.toStringAsFixed(1)},${vrai?.dy.toStringAsFixed(1)}',
        );
      }
      await capturer(nom);
    }
    await aller('11-avant-toucher', 46.5, 5, 3.6);
    final vue = tester.widget<TablCarteMapbox>(find.byType(TablCarteMapbox));
    final ciel = tester.widget<TablCielDeNuit>(find.byType(TablCielDeNuit));
    vue.tables!.onTapBulle(
      ciel.ciel.niveaux[ciel.camera.value!.zoom.round()].amas.first.cle,
    );
    await _attendre(tester, 3);
    await capturer('11-galaxie-ouverte');
    await tester.tap(find.bySemanticsLabel(ModeExplorer.cercle.libelle));
    await _attendre(tester, 3);
    await capturer('12-amis');
  }, timeout: const Timeout(Duration(minutes: 8)));
}

Future<void> _attendre(WidgetTester tester, double secondes) async {
  final fin = DateTime.now().add(
    Duration(milliseconds: (secondes * 1000).round()),
  );
  while (DateTime.now().isBefore(fin)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Ville, latitude, longitude, restaurants, étendue en degrés, année.
const _villes = [
  ('Liège', 50.6412, 5.5718, 64, 0.030, 2016),
  ('Bruxelles', 50.8467, 4.3525, 34, 0.045, 2017),
  ('Anvers', 51.2194, 4.4025, 10, 0.03, 2019),
  ('Gand', 51.0543, 3.7174, 8, 0.02, 2019),
  ('Bruges', 51.2093, 3.2247, 6, 0.02, 2020),
  ('Louvain', 50.8798, 4.7005, 7, 0.02, 2020),
  ('Namur', 50.4669, 4.8675, 9, 0.02, 2018),
  ('Mons', 50.4542, 3.9567, 4, 0.02, 2020),
  ('Charleroi', 50.4108, 4.4446, 3, 0.02, 2021),
  ('Hasselt', 50.9307, 5.3325, 4, 0.02, 2021),
  ('Ostende', 51.23, 2.92, 5, 0.02, 2022),
  ('Verviers', 50.5891, 5.8628, 4, 0.02, 2018),
  ('Spa', 50.492, 5.864, 3, 0.01, 2018),
  ('Durbuy', 50.3527, 5.4568, 2, 0.01, 2023),
  ('Dinant', 50.2606, 4.9122, 2, 0.01, 2023),
  ('Huy', 50.5181, 5.239, 3, 0.01, 2021),
  ('Arlon', 49.6833, 5.8167, 1, 0.01, 2021),
  ('Bastogne', 50.0034, 5.7213, 1, 0.01, 2024),
  ('Maastricht', 50.8514, 5.691, 8, 0.02, 2018),
  ('Aix-la-Chapelle', 50.7753, 6.0839, 3, 0.02, 2019),
  ('Paris', 48.8566, 2.3522, 22, 0.06, 2017),
  ('Lille', 50.6292, 3.0573, 4, 0.02, 2019),
  ('Lyon', 45.764, 4.8357, 6, 0.03, 2021),
  ('Londres', 51.5072, -0.1276, 9, 0.07, 2018),
  ('Amsterdam', 52.3676, 4.9041, 7, 0.04, 2019),
  ('Berlin', 52.52, 13.405, 5, 0.06, 2022),
  ('Copenhague', 55.6761, 12.5683, 4, 0.04, 2022),
  ('Milan', 45.4642, 9.19, 5, 0.03, 2021),
  ('Rome', 41.9028, 12.4964, 8, 0.04, 2018),
  ('Barcelone', 41.3874, 2.1686, 7, 0.04, 2019),
  ('Lisbonne', 38.7223, -9.1393, 9, 0.03, 2020),
  ('Marrakech', 31.6295, -7.9811, 4, 0.02, 2020),
  ('Istanbul', 41.0082, 28.9784, 4, 0.05, 2022),
  ('New York', 40.7128, -74.006, 12, 0.06, 2022),
  ('Montréal', 45.5019, -73.5674, 4, 0.04, 2022),
  ('Mexico', 19.4326, -99.1332, 5, 0.05, 2024),
  ('Rio de Janeiro', -22.9068, -43.1729, 3, 0.05, 2025),
  ('Dubaï', 25.2048, 55.2708, 2, 0.04, 2024),
  ('Bangkok', 13.7563, 100.5018, 6, 0.05, 2023),
  ('Tokyo', 35.6762, 139.6503, 11, 0.06, 2023),
  ('Kyoto', 35.0116, 135.7681, 4, 0.03, 2023),
  ('Séoul', 37.5665, 126.978, 3, 0.05, 2025),
  ('Sydney', -33.8688, 151.2093, 3, 0.06, 2025),
];

final _hasard = math.Random(7);

double _autour() =>
    (_hasard.nextDouble() + _hasard.nextDouble() + _hasard.nextDouble()) / 1.5 -
    1;

final _lieux = [
  for (final (ville, lat, lng, n, large, annee)
      in _peu
          ? _villes.where((v) => v.$1 == 'Liège' || v.$1 == 'Spa')
          : _villes)
    for (var i = 0; i < (_peu ? math.min(n, 4) : n); i++)
      () {
        final repas = 1 + (math.pow(_hasard.nextDouble(), 4) * 9).floor();
        return LieuCarte(
          restaurantId: '$ville-$i',
          nom: 'Table ${i + 1}',
          ville: ville,
          latitude: lat + _autour() * large,
          longitude: lng + _autour() * large * 1.5,
          categories: const ['Restaurant'],
          visites: repas,
          visiteParMoi: true,
          mesVisites: repas,
          ressentis: [Emotion.values[i % Emotion.values.length].emoji],
          datesRessentis: [DateTime(2025, 3, 10)],
          maPremiereVisite: DateTime(
            math.min(2026, annee + _hasard.nextInt(5)),
            1 + _hasard.nextInt(12),
          ),
          maDerniereVisite: DateTime(2026, 9, 1),
        );
      }(),
];

const _prenoms = [
  'emma', 'lucas.m', 'sofia', 'noah', 'ines_mange', 'arthur', 'chloe',
  'matteo', 'zoe', 'hugo.b', 'lina', 'tom', 'jeanne', 'un.pseudo.tres.long', //
  'camille', 'victor', 'sarah', 'nathan', 'louise', 'adam', 'juliette',
  'simon', 'alice', 'maxime', 'elena', 'theo', 'manon', 'gabriel', //
];
String _pseudo(int p) =>
    _prenoms[p % _prenoms.length] +
    (p < _prenoms.length ? '' : '${p ~/ _prenoms.length + 1}');

/// De vrais visages (des portraits faits pour les maquettes).
String _portrait(int p) =>
    'https://randomuser.me/api/portraits/'
    '${const {1, 3, 5, 7, 9, 11, 15, 17, 19, 21, 23, 25, 27}.contains(p % 28) ? 'men' : 'women'}'
    '/${(p * 7 + 3) % 99}.jpg';

/// Combien de personnes je suis.
const _suivis = int.fromEnvironment('SUIVIS', defaultValue: 14);

/// Qui va aux mêmes endroits que qui (-1 : moi), et combien de fois.
const _ensemble = [
  (-1, 0, 18), (-1, 1, 12), (-1, 2, 5), (-1, 6, 9), (0, 1, 10), //
  (2, 3, 12), (3, 4, 8), (5, 6, 7), (7, 8, 9), (8, 9, 4), (10, 11, 6),
];

final _liensDeTous = [
  ..._ensemble,
  for (var p = 12; p < _suivis; p++)
    if (p % 3 != 0) (p, p - 1 - (p * 5) % 4, 4 + (p * 7) % 9),
];

final _chezLesAutres = [
  for (final (a, b, n) in _liensDeTous)
    if (a < _suivis && b < _suivis)
      for (var i = 0; i < n; i++)
        LieuCarte(
          restaurantId: 'e$a-$b-$i',
          nom: 'Table $i',
          ville: 'Bruxelles',
          latitude: 50.8467 + _autour() * 0.05,
          longitude: 4.3525 + _autour() * 0.05,
          categories: const ['Restaurant'],
          amis: a < 0 ? 1 : 2,
          visites: 2,
          visiteParMoi: a < 0,
          idsVisages: [if (a >= 0) '$a', '$b'],
          visages: [
            if (a >= 0) (pseudo: _pseudo(a), photoUrl: null),
            (pseudo: _pseudo(b), photoUrl: null),
          ],
          amiPseudo: _pseudo(b),
        ),
  for (var p = 0; p < _suivis; p++)
    for (var v = 0; v < 3 + (p * 5) % 11; v++)
      for (var i = 0; i < 1 + (40 ~/ (1 + p)) ~/ (1 + v); i++)
        () {
          final (ville, lat, lng, _, large, _) =
              _villes[(p * 9 + v * (p.isEven ? 1 : 4)) % _villes.length];
          return LieuCarte(
            restaurantId: 'p$p-$v-$i',
            nom: 'Table $i',
            ville: ville,
            latitude: lat + _autour() * large,
            longitude: lng + _autour() * large,
            categories: const ['Restaurant'],
            amis: 1,
            visites: 1,
            idsVisages: ['$p'],
            visages: [(pseudo: _pseudo(p), photoUrl: null)],
            amiPseudo: _pseudo(p),
            ressentis: [Emotion.values[i % Emotion.values.length].emoji],
            datesRessentis: [DateTime(2025, 3, 10)],
          );
        }(),
];

class _FauxAbonnements extends AbonnementServiceSimule {
  const _FauxAbonnements();

  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async => (
    abonnes: const <ProfilPublic>[],
    abonnements: [
      for (var p = 0; p < _suivis; p++)
        ProfilPublic(
          id: '$p',
          pseudo: _pseudo(p),
          photoUrl: _portrait(p),
          statut: StatutAbonnement.abonne,
        ),
    ],
  );
}

class _FauxCarte implements CarteService {
  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) async => switch (mode) {
    ModeExplorer.envies => const [],
    ModeExplorer.cercle => [
      for (final l in _chezLesAutres)
        if (filtres.personnesIds.isEmpty ||
            l.idsVisages.any(filtres.personnesIds.contains))
          l,
    ],
    _ => _lieux,
  };

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async => {};

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
