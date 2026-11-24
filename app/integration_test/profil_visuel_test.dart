// Vérification visuelle du profil sur le simulateur : la photo et le prénom
// qui glissent jusqu'à la barre compacte, le flou des bandes épinglées.
// Services simulés : rien n'est lu ni écrit dans la vraie base.
//
//   flutter test integration_test/profil_visuel_test.dart \
//     -d <simulateur> --dart-define-from-file=.env
//
// Chaque « CAPTURE:nom » du journal marque le moment d'une capture d'écran.
import 'package:app/ecrans/ecran_profil.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/services/services_simules.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('profil : la photo glisse jusqu\'à la barre', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        debugShowCheckedModeBanner: false,
        home: EcranProfil(
          authService: _Auth(),
          abonnementService: _Abonnements(),
          souvenirService: _Souvenirs(),
          utilisateur: const Utilisateur(
            id: 'moi',
            email: 'moi@exemple.com',
            pseudo: 'clement',
          ),
          tableService: _Tables(),
          rechercheLieuService: _Recherche(),
          positionService: const PositionServiceSimule(),
          listeService: const ListeServiceSimule(),
        ),
      ),
    );
    await _attendre(tester, 3);
    _capture('1-deplie');

    // Remonter doucement, par petits pas, pour voir le trajet.
    final centre = tester.getCenter(find.byType(CustomScrollView));
    for (var i = 2; i <= 6; i++) {
      await _glisser(tester, centre, const Offset(0, -70));
      await _attendre(tester, 0.8);
      _capture('$i-remonte');
    }
    await _glisser(tester, centre, const Offset(0, -400));
    await _attendre(tester, 1);
    _capture('7-grille');
    // Et redescendre.
    await _glisser(tester, centre, const Offset(0, 900));
    await _attendre(tester, 1.5);
    _capture('8-redeplie');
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
  const n = 30;
  for (var i = 0; i < n; i++) {
    await g.moveBy(deplacement / n.toDouble());
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
}

SouvenirFeed _moment(int i, String restaurant, DateTime date) => SouvenirFeed(
  id: 'm$i',
  photoUrl: null,
  legende: 'Très bon.',
  restaurantNom: restaurant,
  ville: 'Liège',
  moment: 'soir',
  dateVisite: date,
  auteurPseudo: 'clement',
  nombreReactions: 0,
  jaiReagi: false,
  nombreCommentaires: 0,
  estAMoi: true,
);

final _moments = [
  for (var i = 0; i < 9; i++)
    _moment(
      i,
      ['Bibo', 'Tuttara', 'Le Comptoir'][i % 3],
      DateTime(2026, 10, 20 - i),
    ),
  for (var i = 9; i < 15; i++)
    _moment(i, ['Àlto', 'Bel Canto'][i % 2], DateTime(2026, 9, 25 - i)),
];

class _Souvenirs extends SouvenirServiceSimule {
  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async => _moments;

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async => [
    for (final s in _moments)
      VisiteProfil(
        restaurantId: 'r-${s.restaurantNom}',
        nom: s.restaurantNom,
        ville: s.ville,
        categories: const [],
        dateVisite: s.dateVisite,
        lieuPersonnel: false,
      ),
  ];
}

class _Abonnements extends AbonnementServiceSimule {
  @override
  Future<StyleCouverture> styleCouverture(String profilId) async =>
      StyleCouverture.parDefaut;
}

class _Tables implements TableService {
  @override
  Future<List<ResumeTable>> mesTables() async => [];

  @override
  Future<Map<String, Set<String>>> membresActifsParTable(
    List<String> tableIds,
  ) async => {};

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Recherche implements RechercheLieuService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Auth implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
