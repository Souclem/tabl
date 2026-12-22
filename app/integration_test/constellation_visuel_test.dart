// Vérification visuelle de la Constellation sur la vraie carte : entrer et
// sortir au même endroit, le plan de la ville sous le ciel de près.
// Services simulés : rien n'est lu ni écrit dans la vraie base.
//
//   flutter test integration_test/constellation_visuel_test.dart \
//     -d <simulateur> --dart-define-from-file=.env
//
// Chaque « CAPTURE:nom » du journal marque le moment d'une capture d'écran.
import 'package:app/ecrans/ecran_carte.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('constellation : même endroit, carte visible de près', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        debugShowCheckedModeBanner: false,
        home: EcranCarte(
          carteService: _FauxCarte(),
          positionService: _FaussePosition(),
          estOnglet: false,
        ),
      ),
    );
    await _attendre(tester, 8);
    _capture('1-explorer-rue');

    await tester.tap(find.bySemanticsLabel('Constellation'));
    await _attendre(tester, 1.5);
    _capture('2-ciel-entree');
    await _attendre(tester, 3);
    _capture('3-ciel-entree-installe');

    // Glisser : la carte suit le ciel.
    final centre = tester.getCenter(find.byType(TablCielConstellation));
    await _glisser(tester, centre, const Offset(-160, 90));
    _capture('4-ciel-pendant-glisse');
    await _attendre(tester, 2);
    _capture('5-ciel-apres-glisse');

    // De loin : le ciel.
    await _pincer(tester, centre, rapprocher: true, pas: 40);
    await _pincer(tester, centre, rapprocher: true, pas: 40);
    await _attendre(tester, 2.5);
    _capture('6-ciel-de-loin');

    // Et de nouveau de près.
    await _pincer(tester, centre, rapprocher: false, pas: 40);
    await _pincer(tester, centre, rapprocher: false, pas: 40);
    await _attendre(tester, 2.5);
    _capture('7-ciel-de-pres');

    await tester.tap(find.byType(TablBoutonConstellation).last);
    await _attendre(tester, 2.5);
    _capture('8-sortie');
    await _attendre(tester, 1);
  });
}

void _capture(String nom) => debugPrint('CAPTURE:$nom');

Future<void> _attendre(WidgetTester tester, double secondes) async {
  final fin = DateTime.now().add(
    Duration(milliseconds: (secondes * 1000).round()),
  );
  while (DateTime.now().isBefore(fin)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _glisser(
  WidgetTester tester,
  Offset de,
  Offset deplacement,
) async {
  final g = await tester.startGesture(de);
  const n = 40;
  for (var i = 0; i < n; i++) {
    await g.moveBy(deplacement / n.toDouble());
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
}

/// Deux doigts : [rapprocher] dézoome, les écarter zoome.
Future<void> _pincer(
  WidgetTester tester,
  Offset centre, {
  required bool rapprocher,
  int pas = 30,
}) async {
  final ecart = rapprocher ? 140.0 : 30.0;
  final a = await tester.startGesture(centre - Offset(ecart, 0), pointer: 11);
  final b = await tester.startGesture(centre + Offset(ecart, 0), pointer: 12);
  final d = (rapprocher ? -110.0 : 110.0) / pas;
  for (var i = 0; i < pas; i++) {
    await a.moveBy(Offset(-d, 0));
    await b.moveBy(Offset(d, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await a.up();
  await b.up();
  await tester.pump(const Duration(milliseconds: 300));
}

class _FaussePosition implements PositionService {
  @override
  Future<Coordonnees?> positionActuelle() async =>
      (latitude: 50.6412, longitude: 5.5718);
}

LieuCarte _lieu(
  String nom,
  String ville,
  double lat,
  double lon,
  int repas,
  int depuis,
) => LieuCarte(
  restaurantId: nom,
  nom: nom,
  ville: ville,
  latitude: lat,
  longitude: lon,
  categories: const ['Restaurant'],
  amis: 1,
  visites: repas,
  amiPseudo: 'Emma',
  derniereVisite: DateTime(2026, 9, 1),
  visiteParMoi: true,
  mesVisites: repas,
  maPremiereVisite: DateTime(depuis, 3, 1),
  maDerniereVisite: DateTime(2026, 9, 1),
);

final _lieux = [
  _lieu('Le Comptoir', 'Liège', 50.6420, 5.5735, 6, 2023),
  _lieu('Bibo', 'Liège', 50.6395, 5.5690, 4, 2023),
  _lieu('Tuttara', 'Liège', 50.6448, 5.5762, 3, 2024),
  _lieu('Àlto', 'Liège', 50.6371, 5.5752, 2, 2024),
  _lieu('Café Lequet', 'Liège', 50.6386, 5.5791, 5, 2023),
  _lieu('Chez Massimo', 'Liège', 50.6431, 5.5665, 2, 2025),
  _lieu('La Maison du Peket', 'Liège', 50.6456, 5.5744, 1, 2025),
  _lieu('Le Carré', 'Liège', 50.6409, 5.5703, 3, 2025),
  _lieu('Friterie Pierre', 'Liège', 50.6352, 5.5712, 2, 2026),
  _lieu('Bel Canto', 'Bruxelles', 50.8467, 4.3525, 3, 2024),
  _lieu('Noordzee', 'Bruxelles', 50.8489, 4.3477, 2, 2025),
  _lieu('Le Petit Bouillon', 'Paris', 48.8722, 2.3430, 2, 2024),
  _lieu('Osteria Bella', 'Milan', 45.4642, 9.1900, 2, 2025),
  _lieu('Àrda', 'Namur', 50.4669, 4.8675, 1, 2026),
];

class _FauxCarte implements CarteService {
  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) async => _lieux;

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async => {};

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
