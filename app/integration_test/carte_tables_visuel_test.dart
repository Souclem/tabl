// Vérification visuelle de la carte des tables sur la vraie carte : les
// étiquettes de près, les bulles, les villes, la lumière du monde, la vue
// Moi, et chaque fond de carte.
// Services simulés : rien n'est lu ni écrit dans la vraie base.
//
//   flutter test integration_test/carte_tables_visuel_test.dart \
//     -d <simulateur> --dart-define-from-file=.env
//     [--dart-define=SOMBRE=true] [--dart-define=SEULEMENT=niveaux]
//
// Chaque « CAPTURE:nom » du journal marque le moment d'une capture d'écran.
import 'dart:math' as math;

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

const _sombre = bool.fromEnvironment('SOMBRE');

/// `niveaux`, `styles`, `mouvement` ou `bord` (à filmer) ; vide : les
/// deux premiers.
const _seulement = String.fromEnvironment('SEULEMENT');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('carte des tables : de la rue au monde', (tester) async {
    MapboxOptions.setAccessToken(ConfigMapbox.token);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        theme: _sombre ? TablTheme.nuit() : TablTheme.charte(),
        debugShowCheckedModeBanner: false,
        // En français, comme l'app : les noms de la carte suivent.
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: EcranCarte(carteService: _FauxCarte(), estOnglet: false),
      ),
    );
    await _attendre(tester, 9);
    final carte = tester
        .widget<TablCarteMapbox>(find.byType(TablCarteMapbox))
        .controleur!;

    // La capture se prend d'ailleurs, un peu après le message : on ne
    // bouge plus pendant ce temps.
    Future<void> capturer(String nom) async {
      debugPrint('CAPTURE:$nom');
      await _attendre(tester, 3);
    }

    Future<void> aller(String nom, double lat, double lng, double zoom) async {
      await carte.centrerSur(lat, lng, zoom: zoom);
      await _attendre(tester, 3.5);
      await capturer(nom);
    }

    // La liste repliée : la carte telle quelle.
    Future<void> replier() async {
      final taille = tester.view.physicalSize / tester.view.devicePixelRatio;
      final poignee = Offset(taille.width / 2, taille.height * 0.742);
      await tester.dragFrom(poignee, const Offset(0, 320));
      await _attendre(tester, 1.5);
    }

    final nouvelle = _lieux.firstWhere((l) => l.nom == 'Tuttara');
    if (_seulement.isEmpty || _seulement == 'niveaux') {
      await replier();
      // Les niveaux de la maquette, de la rue au monde (zoom de Mapbox).
      await aller('01-nouvelle', nouvelle.latitude, nouvelle.longitude, 16.2);
      await aller('02-rue', 50.6412, 5.5718, 14.7);
      await aller('03-quartier', 50.6412, 5.5718, 13.4);
      await aller('04-ville', 50.6412, 5.4, 10.4);
      await aller('05-region', 50.6, 4.9, 8);
      await aller('06-pays', 48.5, 4.5, 5);
      await aller('06b-pays-large', 50.5, 5, 4.2);
      await aller('06c-communes', 50.6, 5.3, 8.6);
      await aller('06d-bruxelles', 50.84, 4.35, 9.8);
      await aller('06f-seuls', 50.45, 5.3, 8.2);
      // Touché de loin : son nom, et sa tuile dans la liste.
      tester
          .widget<TablCarteMapbox>(find.byType(TablCarteMapbox))
          .onTapLieu(_lieux.firstWhere((l) => l.ville == 'Durbuy').cle);
      await _attendre(tester, 3);
      await capturer('06h-seul-touche');
      await replier();
      await aller('06g-seuls-pays', 50.5, 4.9, 6.6);
      await aller('06e-grece', 38.5, 23.5, 5);
      await aller('07-europe', 44, 10, 2.9);
      await aller('08-monde', 40, 10, 1.6);

      // Ma vue : mes étoiles.
      await tester.tap(find.bySemanticsLabel(ModeExplorer.mesAdresses.libelle));
      await _attendre(tester, 4);
      await aller('09-moi-monde', 40, 10, 1.6);
      await aller('10-moi-europe', 46, 4, 3);
      await aller('11-moi-pays', 48.5, 4.5, 4.2);
      await aller('11b-moi-belgique', 50.6, 5, 6.2);
      await aller('12-moi-rue', 50.6412, 5.5718, 14.2);
      await tester.tap(find.bySemanticsLabel(ModeExplorer.cercle.libelle));
      await _attendre(tester, 3);
    }

    if (_seulement == 'mouvement') {
      // À filmer : les repères arrivent et s'en vont au bord de l'écran,
      // puis quand une bulle s'ouvre.
      await replier();
      await carte.centrerSur(50.6412, 5.5718, zoom: 14.2);
      await _attendre(tester, 3);
      debugPrint('CAPTURE:film');
      await _attendre(tester, 2);
      await carte.centrerSur(50.6412, 5.5870, zoom: 14.2);
      await _attendre(tester, 2.5);
      await carte.centrerSur(50.6490, 5.5718, zoom: 14.2);
      await _attendre(tester, 2.5);
      await carte.centrerSur(50.6412, 5.5718, zoom: 12.4);
      await _attendre(tester, 2.5);
      await carte.centrerSur(50.6412, 5.5718, zoom: 14.6);
      await _attendre(tester, 2.5);
      debugPrint('FILM:fin');
      await _attendre(tester, 2);
    }

    if (_seulement == 'bord') {
      // À filmer : comme au doigt, lentement, des étiquettes passent le bord
      // gauche, hésitent dessus et reviennent.
      await replier();
      carte.placer(50.6412, 5.5718, 14.2);
      await _attendre(tester, 3);
      debugPrint('CAPTURE:film');
      await _attendre(tester, 1.5);
      const degresParPoint = 360 / (512 * 18820);
      var points = 0.0;
      for (final (vers, duree) in const [
        (110.0, 2.2),
        (60.0, 1.0),
        (110.0, 1.0),
        (0.0, 1.6),
      ]) {
        final depart = points;
        final debut = DateTime.now();
        while (points != vers) {
          final t =
              DateTime.now().difference(debut).inMilliseconds / (duree * 1000);
          points = t >= 1 ? vers : depart + (vers - depart) * t;
          carte.placer(50.6412, 5.5718 + points * degresParPoint, 14.2);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await _attendre(tester, 0.5);
      }
      debugPrint('FILM:fin');
      await _attendre(tester, 2);
    }

    if (_seulement.isEmpty || _seulement == 'styles') {
      // Chaque fond de carte, dans la rue puis de loin.
      for (final style in StyleCarte.values.skip(1)) {
        await tester.tap(find.byIcon(Icons.palette_outlined));
        await _attendre(tester, 3);
        await aller('20-${style.name}-rue', 50.6412, 5.5718, 14.2);
        await aller('21-${style.name}-europe', 46, 6, 3);
      }
      await tester.tap(find.byIcon(Icons.palette_outlined));
      await _attendre(tester, 1);
    }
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

/// Un proche que je suivais déjà vient d'y manger pour la première fois ;
/// les autres étaient là avant.
const _nouvelles = {'Tuttara', 'Le Carré', 'Osteria Bella', 'Noordzee'};

final _hasard = math.Random(7);
final _emojis = [for (final e in Emotion.values) e.emoji];

LieuCarte _lieu(
  String nom,
  String ville,
  double lat,
  double lon, {
  String? quartier,
  bool moi = false,
  bool envie = false,
  int amis = 2,
  int etendus = 0,
  int recents = 0,
}) {
  final n = 1 + _hasard.nextInt(4);
  final jour = DateTime.now();
  return LieuCarte(
    restaurantId: '$ville-$nom',
    nom: nom,
    ville: ville,
    quartier: quartier,
    latitude: lat,
    longitude: lon,
    categories: const ['Restaurant'],
    amis: amis,
    etendus: etendus,
    visites: n + recents,
    amiPseudo: 'Emma',
    derniereVisite: DateTime(2026, 9, 1),
    arriveeLe: _nouvelles.contains(nom)
        ? jour.subtract(const Duration(days: 3))
        : null,
    visiteParMoi: moi,
    estEnvie: envie,
    ressentis: amis == 0
        ? const []
        : [
            for (var i = 0; i < n + recents; i++)
              _emojis[(_hasard.nextInt(3) + (i.isEven ? 0 : 1)) %
                  _emojis.length],
          ],
    datesRessentis: amis == 0
        ? const []
        : [
            for (var i = 0; i < n + recents; i++)
              i < recents
                  ? jour.subtract(Duration(days: 2 + i))
                  : DateTime(2025, 1 + i, 10),
          ],
    mesVisites: moi ? 2 : 0,
    maPremiereVisite: moi ? DateTime(2023 + _hasard.nextInt(3), 3, 1) : null,
    maDerniereVisite: moi ? DateTime(2026, 9, 1) : null,
  );
}

final _noms = [
  'Le Comptoir', 'Bibo', 'Tuttara', 'Àlto', 'Café Lequet', 'Chez Massimo', //
  'La Maison du Peket', 'Le Carré', 'Friterie Pierre', 'Amour Maracuja',
  'Le Petit Bouchon', 'Gaudère', 'La Table de Lola', 'Chez Bob',
  'Ma Ferme en Ville', 'Le Bouquin', 'Nonna', 'La Cuisine des Anges',
  'Sushi Shop', 'Le Pot au Lait', 'Vieux Liège', 'La Bergerie', 'Mamy Louise',
  'Le Lion Rouge', 'Bistrot du Marché', 'Café Randaxhe', 'Pizzeria Rossi',
  'Le Thème', 'Tapas Ramblas', 'Kebab Oriental', 'La Caserne', 'Gourmet Thai',
  'Café du Pont', 'Les Tonnelles', 'Le Moulin', 'Brasserie Sauvenière',
  'Chez Pierrot', 'Le Zinc', 'Atelier 22', 'La Petite Maison',
];

final _lieux = [
  for (final (i, nom) in _noms.indexed)
    _lieu(
      nom,
      'Liège',
      50.6412 + (_hasard.nextDouble() - 0.5) * 0.028,
      5.5718 + (_hasard.nextDouble() - 0.5) * 0.04,
      quartier: const [
        'Carré',
        'Outremeuse',
        'Cathédrale',
        'Guillemins',
      ][i % 4],
      moi: i % 5 == 0,
      envie: i % 7 == 3,
      recents: i % 11 == 4 ? 6 : 0,
    ),
  _lieu('Le Coin Caché', 'Liège', 50.6440, 5.5650, amis: 0, etendus: 4),
  _lieu('Chez Mimi', 'Liège', 50.6380, 5.5800, amis: 0, etendus: 2),
  for (final (i, nom) in [
    'Bel Canto', 'Noordzee', 'Nona', 'Fin de Siècle', 'Le Wine Bar', //
    'Knees to Chin', 'Humphrey', 'Café Belga', 'Tero', 'Hortense',
  ].indexed)
    _lieu(
      nom,
      'Bruxelles',
      50.8467 + (_hasard.nextDouble() - 0.5) * 0.05,
      4.3525 + (_hasard.nextDouble() - 0.5) * 0.07,
      moi: i % 3 == 0,
    ),
  // Les communes serrées autour des grandes villes : de loin, elles se
  // rangent dans leur voisine, jamais à côté de leur place.
  for (final (ville, lat, lng, n) in const [
    ('Seraing', 50.598, 5.510, 4),
    ('Chaudfontaine', 50.583, 5.634, 2),
    ('Trooz', 50.573, 5.690, 1),
    ('Beyne-Heusay', 50.623, 5.655, 1),
    ('Saint-Nicolas', 50.628, 5.534, 1),
    ('Anderlecht', 50.822, 4.299, 5),
    ('Ganshoren', 50.871, 4.317, 1),
    ('Uccle', 50.800, 4.350, 3),
    ('Woluwe-Saint-Lambert', 50.845, 4.429, 3),
    ('Verviers', 50.591, 5.862, 2),
  ])
    for (var i = 0; i < n; i++)
      _lieu('Table $i', ville, lat + i * 0.003, lng, moi: true),
  // Un seul restaurant : sa note tout de suite, jamais une bulle « 1 ».
  for (final (i, (ville, lat, lng)) in const [
    ('Durbuy', 50.353, 5.456),
    ('Dinant', 50.261, 4.912),
    ('Spa', 50.492, 5.864),
    ('Hasselt', 50.930, 5.338),
    ('Huy', 50.519, 5.239),
    ('Louvain', 50.879, 4.701),
    ('Bastogne', 50.003, 5.715),
    ('Tournai', 50.606, 3.389),
    ('Stavelot', 50.394, 5.931),
  ].indexed)
    _lieu('À $ville', ville, lat, lng, moi: i % 3 == 0, envie: i == 4),
  for (final nom in ['Àrda', 'La Petite Fugue', 'Le Temps des Cerises'])
    _lieu(nom, 'Namur', 50.4669 + _hasard.nextDouble() * 0.01, 4.8675),
  for (final (i, nom) in [
    'Le Petit Bouillon', 'Septime', 'Clamato', 'Chez Janou', 'Frenchie', //
    'Le Baratin',
  ].indexed)
    _lieu(
      nom,
      'Paris',
      48.8622 + (_hasard.nextDouble() - 0.5) * 0.06,
      2.3430 + (_hasard.nextDouble() - 0.5) * 0.09,
      moi: i == 0,
    ),
  for (final nom in ['Osteria Bella', 'Trattoria Milanese', 'Da Giacomo'])
    _lieu(
      nom,
      'Milan',
      45.4642 + _hasard.nextDouble() * 0.02,
      9.19 + _hasard.nextDouble() * 0.02,
      moi: nom == 'Da Giacomo',
    ),
  for (final nom in ['Taberna da Rua', 'Cervejaria Ramiro'])
    _lieu(
      nom,
      'Lisbonne',
      38.7223 + _hasard.nextDouble() * 0.01,
      -9.1393,
      moi: true,
    ),
  for (final nom in ['Katz\'s', 'Via Carota'])
    _lieu(nom, 'New York', 40.72 + _hasard.nextDouble() * 0.02, -73.99),
  _lieu('Ichiran', 'Tokyo', 35.6895, 139.6917, moi: true),
  // Des pays que Mapbox dessine plusieurs fois (frontières disputées).
  _lieu('Pounta', 'Folegandros', 36.628, 24.920),
  _lieu('Nichteri', 'Kamari', 36.376, 25.485),
  _lieu('Nomad', 'Marrakech', 31.6295, -7.9811),
];

class _FauxCarte implements CarteService {
  final modes = <ModeExplorer>[];

  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) async {
    modes.add(mode);
    return switch (mode) {
      ModeExplorer.envies => [
        for (final l in _lieux)
          if (l.estEnvie) l,
      ],
      ModeExplorer.mesAdresses || ModeExplorer.maCarte => [
        for (final l in _lieux)
          if (l.visiteParMoi) l,
      ],
      ModeExplorer.cercle => _lieux,
    };
  }

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async => {};

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
