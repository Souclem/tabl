import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _poser(
  WidgetTester tester,
  Widget tuile, {
  double largeur = 167,
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: largeur, child: tuile),
      ),
    ),
  ),
);

void main() {
  testWidgets('un carré : le nom, la cuisine, qui, la note, et un seul '
      'bouton', (tester) async {
    var choisie = 0;
    var envie = 0;
    await _poser(
      tester,
      TablTuileLieu(
        nom: 'Atelier Lune',
        detail: 'Japonais · 50 m',
        qui: '5 proches',
        visages: const [(pseudo: 'Sami', photoUrl: null)],
        note: '4,0',
        onPresse: () => choisie++,
        onEnvie: () => envie++,
      ),
    );

    expect(tester.getSize(find.byType(TablTuileLieu)), const Size(167, 167));
    for (final texte in [
      'Atelier Lune',
      'Japonais · 50 m',
      '5 proches',
      '4,0',
      '/5',
    ]) {
      expect(find.text(texte), findsOneWidget);
    }
    expect(find.byType(TablIconeApercu), findsOneWidget);

    await tester.tap(find.text('Atelier Lune'));
    await tester.tap(find.bySemanticsLabel('Garder pour plus tard'));
    expect((choisie, envie), (1, 1));
  });

  testWidgets('reste un carré sur un petit téléphone, un long nom, de grands '
      'textes', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 132,
                child: TablTuileLieu(
                  nom: 'La Très Longue Table des Grands Récollets',
                  detail: 'Réseau étendu · 12,5 km',
                  qui: '24 personnes',
                  visages: const [
                    (pseudo: 'A', photoUrl: null),
                    (pseudo: 'B', photoUrl: null),
                    (pseudo: 'C', photoUrl: null),
                  ],
                  note: '4,0',
                  etendu: true,
                  onPresse: () {},
                  onEnvie: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(TablTuileLieu)), const Size(132, 132));
  });
}
