import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Une liste ouverte de cinq adresses, de A à E ; toucher une tuile la fait
/// passer en avant, les autres gardent leur ordre.
class _Liste extends StatefulWidget {
  const _Liste();

  @override
  State<_Liste> createState() => _ListeState();
}

class _ListeState extends State<_Liste> {
  static const _toutes = ['A', 'B', 'C', 'D', 'E'];
  String _enAvant = 'A';

  @override
  Widget build(BuildContext context) {
    final autres = [
      for (final l in _toutes)
        if (l != _enAvant) l,
    ];
    return Scaffold(
      body: TablFeuilleExplorer(
        cran: CranFeuille.ouverte,
        onCran: (_) {},
        enAvant: SizedBox(height: 196, child: Text('En avant $_enAvant')),
        cleEnAvant: _enAvant,
        onSuivant: () => setState(
          () => _enAvant = _toutes[(_toutes.indexOf(_enAvant) + 1) % 5],
        ),
        nombreTuiles: autres.length,
        cleTuile: (i) => autres[i],
        tuile: (i) => AspectRatio(
          aspectRatio: 1,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _enAvant = autres[i]),
            child: Text('Tuile ${autres[i]}'),
          ),
        ),
        margeHaut: 100,
        margeBas: 90,
      ),
    );
  }
}

Future<void> _ouvrir(WidgetTester tester, {bool sansAnimation = false}) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: TablTheme.charte(),
      builder: (context, enfant) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: sansAnimation),
        child: enfant!,
      ),
      home: const _Liste(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('une tuile touchée vole jusqu’à la place du haut, les autres '
      'glissent à leur case', (tester) async {
    await _ouvrir(tester);
    final caseB = tester.getTopLeft(find.text('Tuile B'));
    final caseD = tester.getTopLeft(find.text('Tuile D'));

    await tester.tap(find.text('Tuile D'));
    await tester.pump();
    // Aussitôt : elle est encore où on l'a touchée, l'ancienne s'efface.
    expect(tester.getTopLeft(find.text('Tuile D')).dy, closeTo(caseD.dy, 1));
    expect(find.text('En avant A'), findsOneWidget);
    // B laisse sa case à A, qui apparaît : elle n'a pas encore bougé.
    expect(tester.getTopLeft(find.text('Tuile B')), caseB);

    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.getTopLeft(find.text('Tuile D')).dy, lessThan(caseD.dy - 20));
    expect(tester.getTopLeft(find.text('Tuile B')).dx, greaterThan(caseB.dx));

    await tester.pumpAndSettle();
    expect(find.text('En avant D'), findsOneWidget);
    expect(find.text('En avant A'), findsNothing);
    expect(find.text('Tuile D'), findsNothing);
    expect(tester.getTopLeft(find.text('Tuile A')), caseB);
  });

  testWidgets('moins d’animations : tout est en place aussitôt', (
    tester,
  ) async {
    await _ouvrir(tester, sansAnimation: true);
    final caseB = tester.getTopLeft(find.text('Tuile B'));
    await tester.tap(find.text('Tuile D'));
    await tester.pump();
    expect(find.text('En avant D'), findsOneWidget);
    expect(find.text('Tuile D'), findsNothing);
    expect(tester.getTopLeft(find.text('Tuile A')), caseB);
  });

  testWidgets('un glissé de côté garde son mouvement : rien ne vole', (
    tester,
  ) async {
    await _ouvrir(tester);
    await tester.drag(find.text('En avant A'), const Offset(-200, 0));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('En avant B'), findsOneWidget);
    expect(find.text('Tuile B'), findsNothing);
    expect(find.text('En avant A'), findsNothing);
    await tester.pumpAndSettle();
  });
}
