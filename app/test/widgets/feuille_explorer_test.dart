import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// La carte d'un restaurant, de A à C : glissée vers le haut, sa fiche ;
/// vers le bas, elle se cache ; de côté, le suivant.
class _Carte extends StatefulWidget {
  const _Carte({required this.fiches, required this.basses});

  final List<String> fiches;
  final List<bool> basses;

  @override
  State<_Carte> createState() => _CarteState();
}

class _CarteState extends State<_Carte> {
  static const _tous = ['A', 'B', 'C'];
  String _enAvant = 'A';
  CranFeuille _cran = CranFeuille.entrouverte;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        Positioned.fill(
          child: TablFeuilleExplorer(
            cran: _cran,
            onCran: (cran) => setState(() => _cran = cran),
            onBasse: widget.basses.add,
            enAvant: SizedBox(height: 196, child: Text('En avant $_enAvant')),
            onSuivant: () => setState(
              () => _enAvant = _tous[(_tous.indexOf(_enAvant) + 1) % 3],
            ),
            onMonter: () => widget.fiches.add(_enAvant),
            margeBas: 90,
            auDessus: const SizedBox.square(
              dimension: 44,
              child: Text('Recentrer'),
            ),
          ),
        ),
        Positioned(
          top: 0,
          child: TextButton(
            onPressed: () => setState(() => _cran = CranFeuille.entrouverte),
            child: const Text('Montrer'),
          ),
        ),
      ],
    ),
  );
}

Future<({List<String> fiches, List<bool> basses})> _ouvrir(
  WidgetTester tester,
) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fiches = <String>[];
  final basses = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: TablTheme.charte(),
      home: _Carte(fiches: fiches, basses: basses),
    ),
  );
  await tester.pumpAndSettle();
  return (fiches: fiches, basses: basses);
}

void main() {
  testWidgets('glissée vers le haut, la carte ouvre la fiche et revient à '
      'sa place', (tester) async {
    final etat = await _ouvrir(tester);
    final place = tester.getTopLeft(find.text('En avant A'));

    await tester.drag(find.text('En avant A'), const Offset(0, -160));
    await tester.pumpAndSettle();

    expect(etat.fiches, ['A']);
    expect(tester.getTopLeft(find.text('En avant A')), place);
  });

  testWidgets('sa poignée touchée ouvre aussi la fiche', (tester) async {
    final etat = await _ouvrir(tester);
    await tester.tap(find.bySemanticsLabel('Voir ses avis'));
    expect(etat.fiches, ['A']);
  });

  testWidgets('un peu tirée vers le haut, elle revient sans rien ouvrir', (
    tester,
  ) async {
    final etat = await _ouvrir(tester);
    await tester.timedDrag(
      find.text('En avant A'),
      const Offset(0, -40),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(etat.fiches, isEmpty);
  });

  testWidgets('glissée vers le bas, elle se cache ; « Me recentrer » '
      'descend au-dessus de la barre', (tester) async {
    final etat = await _ouvrir(tester);
    final recentrer = tester.getTopLeft(find.text('Recentrer'));

    await tester.drag(find.text('En avant A'), const Offset(0, 160));
    await tester.pumpAndSettle();

    expect(etat.basses, [true]);
    expect(find.text('En avant A').hitTestable(), findsNothing);
    expect(
      tester.getTopLeft(find.text('Recentrer')).dy,
      greaterThan(recentrer.dy),
    );
    // Au-dessus de la barre de navigation (90), à côté du bouton « Liste ».
    expect(
      874 - tester.getBottomLeft(find.text('Recentrer')).dy,
      greaterThan(90),
    );

    await tester.tap(find.text('Montrer'));
    await tester.pumpAndSettle();
    expect(etat.basses, [true, false]);
    expect(find.text('En avant A').hitTestable(), findsOneWidget);
  });

  testWidgets('glissée de côté, le restaurant suivant', (tester) async {
    await _ouvrir(tester);
    await tester.drag(find.text('En avant A'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(find.text('En avant B'), findsOneWidget);
  });
}
