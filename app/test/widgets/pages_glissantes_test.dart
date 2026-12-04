import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _carte(String nom, double hauteur, {VoidCallback? onFermer}) => SizedBox(
  height: hauteur,
  child: Column(
    children: [
      Text(nom),
      if (onFermer != null)
        TextButton(onPressed: onFermer, child: const Text('Fermer')),
    ],
  ),
);

Future<void> _poser(WidgetTester tester, List<Widget> pages) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: TablTheme.charte(),
      home: Scaffold(
        body: ListView(
          children: [
            TablPagesGlissantes(pages: pages),
            const Text('Après'),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

double _hauteur(WidgetTester tester) =>
    tester.getSize(find.byType(TablPagesGlissantes)).height;

void main() {
  testWidgets('une seule carte : elle, sans points', (tester) async {
    await _poser(tester, [_carte('A', 120)]);
    expect(find.text('A'), findsOneWidget);
    expect(find.byType(TablIndicateurPage), findsNothing);
    expect(_hauteur(tester), 120);
  });

  testWidgets('on glisse dans les deux sens, sans fin ; chaque carte garde '
      'sa hauteur', (tester) async {
    await _poser(tester, [
      _carte('A', 100),
      _carte('B', 220),
      _carte('C', 160),
    ]);
    expect(find.text('A'), findsOneWidget);
    expect(_hauteur(tester), 100);
    expect(
      tester.widget<TablIndicateurPage>(find.byType(TablIndicateurPage)),
      isA<TablIndicateurPage>()
          .having((p) => p.total, 'total', 3)
          .having((p) => p.index, 'index', 0),
    );

    // Vers la gauche : la suivante, à sa hauteur.
    await tester.fling(find.text('A'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('B'), findsOneWidget);
    expect(_hauteur(tester), 220);

    // Vers la droite, deux fois : la première, puis la dernière.
    await tester.fling(find.text('B'), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    await tester.fling(find.text('A'), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('C'), findsOneWidget);
    expect(_hauteur(tester), 160);
    expect(
      tester.widget<TablIndicateurPage>(find.byType(TablIndicateurPage)).index,
      2,
    );
    // La suite de la liste suit la hauteur.
    expect(find.text('Après'), findsOneWidget);
  });

  testWidgets('les gestes d\'une carte marchent toujours', (tester) async {
    var fermee = 0;
    await _poser(tester, [
      _carte('A', 100, onFermer: () => fermee++),
      _carte('B', 100),
    ]);
    await tester.tap(find.text('Fermer'));
    expect(fermee, 1);
  });
}
