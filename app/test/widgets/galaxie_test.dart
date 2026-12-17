import 'dart:typed_data';

import 'package:app/widgets/carte/cosmos.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

PlaneteVue _planete(String nom, [double x = 0]) => PlaneteVue(
  place: (x: x, y: x, z: 0),
  cle: 'id-$nom',
  nom: nom,
  photoUrl: null,
  etoiles: const [(latitude: 50, longitude: 5, tables: 3)],
  liens: const [],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await Cosmos.preparer();
    // Sans puce graphique, le gaz prendrait des minutes.
    Cosmos.galaxie = null;
  });

  late ControleurGalaxie controleur;
  late List<String> visitees;

  Future<void> poser(WidgetTester tester, List<String> noms) async {
    controleur = ControleurGalaxie();
    visitees = [];
    final camera = ValueNotifier<CameraCarte?>((
      latitude: 46,
      longitude: 8,
      zoom: 0.77,
      largeur: 390,
      hauteur: 844,
      margeHaut: 0,
      margeBas: 0,
      margeGauche: 0,
      margeDroite: 0,
      cap: 0,
    ));
    addTearDown(camera.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: TablGalaxie(
          controleur: controleur,
          moi: _planete('Moi'),
          autres: [
            for (final (i, n) in noms.indexed)
              _planete(n, i.isEven ? 120 : -120),
          ],
          filaments: const [
            (de: -1, vers: 0, force: 1.0),
          ].take(noms.length).toList(),
          terres: [
            Float64List.fromList([40, 0, 55, 0, 55, 20, 40, 20]),
          ],
          camera: camera,
          foyer: 'id-Moi',
          onPlanete: visitees.add,
        ),
      ),
    );
  }

  Future<void> passer(WidgetTester tester, {int images = 120}) async {
    for (var i = 0; i < images; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('on s’éloigne, on touche une planète : on y plonge', (
    tester,
  ) async {
    await poser(tester, ['emma', 'lucas']);
    expect(find.bySemanticsLabel('emma'), findsNothing);
    controleur.eloigner(0.6);
    await tester.pump();
    controleur.relacher();
    await passer(tester);
    expect(controleur.ouverte.value, isTrue);
    await tester.tap(find.bySemanticsLabel('emma'));
    await passer(tester);
    expect(visitees, ['id-emma']);
    // Arrivé : la galaxie est partie, la carte est là, les boutons aussi.
    expect(controleur.ouverte.value, isFalse);
    expect(find.bySemanticsLabel('emma'), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('à peine éloigné, on revient devant sa Terre', (tester) async {
    await poser(tester, ['emma']);
    controleur.eloigner(0.1);
    await tester.pump();
    controleur.relacher();
    await passer(tester);
    expect(find.bySemanticsLabel('emma'), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('ma planète me ramène', (tester) async {
    await poser(tester, ['emma']);
    controleur.eloigner(2);
    await passer(tester);
    await tester.tap(find.bySemanticsLabel('Moi'));
    await passer(tester);
    expect(find.bySemanticsLabel('Moi'), findsNothing);
    expect(visitees, ['id-Moi']);
  });

  testWidgets('sans personne, on ne s’éloigne pas', (tester) async {
    await poser(tester, []);
    controleur.eloigner(2);
    await passer(tester, images: 5);
    expect(find.bySemanticsLabel('Moi'), findsNothing);
  });
}
