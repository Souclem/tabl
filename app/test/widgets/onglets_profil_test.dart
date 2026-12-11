import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _onglets = [
  (icone: TablIconeOnglet.grille, libelle: 'Souvenirs'),
  (icone: TablIconeOnglet.mention, libelle: 'Tags'),
  (icone: TablIconeOnglet.couverts, libelle: 'Restaurants'),
  (icone: TablIconeOnglet.collections, libelle: 'Listes'),
];

Widget _bande(int index, ValueChanged<int> onChoisir) => MaterialApp(
  theme: TablTheme.charte(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: 400,
        child: TablOngletsIcones(
          onglets: _onglets,
          index: index,
          onChoisir: onChoisir,
        ),
      ),
    ),
  ),
);

void main() {
  /// Le milieu du trait sous l'onglet regardé, depuis le bord gauche de
  /// la bande.
  double trait(WidgetTester tester) =>
      tester
          .getRect(
            find.descendant(
              of: find.byType(AnimatedPositioned),
              matching: find.byType(DecoratedBox),
            ),
          )
          .center
          .dx -
      tester.getTopLeft(find.byType(TablOngletsIcones)).dx;

  testWidgets('un toucher choisit l\'onglet', (tester) async {
    final choisis = <int>[];
    await tester.pumpWidget(_bande(0, choisis.add));
    await tester.tap(find.byTooltip('Restaurants'));
    expect(choisis, [2]);
  });

  testWidgets('on glisse le doigt le long de la bande : le trait le suit, '
      'l\'onglet dessous est choisi au lâcher', (tester) async {
    final choisis = <int>[];
    await tester.pumpWidget(_bande(0, choisis.add));
    await tester.pumpAndSettle();
    expect(trait(tester), closeTo(50, 0.5));

    final doigt = await tester.startGesture(
      tester.getCenter(find.byTooltip('Souvenirs')),
    );
    await doigt.moveBy(const Offset(40, 0));
    await doigt.moveBy(const Offset(115, 0));
    await tester.pump();
    // Sous le doigt, sans délai ; rien n'est encore choisi.
    expect(trait(tester), closeTo(205, 0.5));
    expect(choisis, isEmpty);

    await doigt.moveBy(const Offset(60, 0));
    await doigt.up();
    await tester.pumpAndSettle();
    expect(choisis, [2]);
  });

  testWidgets('lâché sur l\'onglet déjà choisi : rien ne change', (
    tester,
  ) async {
    final choisis = <int>[];
    await tester.pumpWidget(_bande(1, choisis.add));
    final doigt = await tester.startGesture(
      tester.getCenter(find.byTooltip('Tags')),
    );
    await doigt.moveBy(const Offset(30, 0));
    await doigt.moveBy(const Offset(-20, 0));
    await doigt.up();
    await tester.pumpAndSettle();
    expect(choisis, isEmpty);
    expect(trait(tester), closeTo(150, 0.5));
  });
}
