import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// La barre au bas d'un écran de [largeur] points.
Future<void> _poser(
  WidgetTester tester, {
  TablOnglet actif = TablOnglet.feed,
  double tassement = 0,
  double largeur = 402,
  double texte = 1,
  ValueChanged<TablOnglet>? onSelection,
  VoidCallback? onPublier,
}) async {
  tester.view.physicalSize = Size(largeur, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: TablTheme.charte(),
      builder: (context, enfant) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(texte)),
        child: enfant!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: TablBarreNavigation(
            ongletActif: actif,
            onSelection: onSelection ?? (_) {},
            onPublier: onPublier ?? () {},
            tassement: tassement,
          ),
        ),
      ),
    ),
  );
}

Offset _plus(WidgetTester tester) =>
    tester.getCenter(find.bySemanticsLabel('Publier un moment'));

void main() {
  testWidgets('le « + » ne bouge jamais : au milieu de l’écran, quel que '
      'soit l’onglet, et pendant qu’on en change', (tester) async {
    await _poser(tester);
    final milieu = _plus(tester);
    expect(milieu.dx, 201);
    for (final onglet in TablOnglet.values) {
      await _poser(tester, actif: onglet);
      for (var i = 0; i < 8; i++) {
        expect(_plus(tester), milieu, reason: '$onglet, image $i');
        await tester.pump(const Duration(milliseconds: 60));
      }
    }
  });

  testWidgets('tassée, elle se resserre autour de lui', (tester) async {
    await _poser(tester);
    expect(find.text('Fil'), findsOneWidget);
    await _poser(tester, tassement: 1);
    await tester.pumpAndSettle();
    expect(_plus(tester).dx, 201);
    // Le nom de l'onglet s'efface.
    expect(find.text('Fil'), findsNothing);
  });

  testWidgets('dans l’ordre : Fil, Tables, +, Explorer, Profil', (
    tester,
  ) async {
    await _poser(tester, actif: TablOnglet.carte);
    final xs = [
      for (final l in [
        'Fil',
        'Tables',
        'Publier un moment',
        'Explorer',
        'Profil',
      ])
        tester.getCenter(find.bySemanticsLabel(l)).dx,
    ];
    expect(xs, [...xs]..sort());
  });

  testWidgets('chaque onglet et le « + » répondent', (tester) async {
    final choisis = <TablOnglet>[];
    var publier = 0;
    await _poser(tester, onSelection: choisis.add, onPublier: () => publier++);
    for (final l in ['Fil', 'Tables', 'Explorer', 'Profil']) {
      await tester.tap(find.bySemanticsLabel(l));
    }
    await tester.tap(find.bySemanticsLabel('Publier un moment'));
    await tester.pumpAndSettle();
    expect(choisis, [
      TablOnglet.feed,
      TablOnglet.tables,
      TablOnglet.carte,
      TablOnglet.profil,
    ]);
    expect(publier, 1);
  });

  testWidgets('chaque icône au milieu de sa place, avec son nom si l’onglet '
      'est choisi', (tester) async {
    await _poser(tester, actif: TablOnglet.carte);
    for (final l in ['Fil', 'Tables', 'Explorer', 'Profil']) {
      final onglet = find.bySemanticsLabel(l);
      final rangee = find.descendant(of: onglet, matching: find.byType(Row));
      expect(
        tester.getCenter(rangee).dx,
        closeTo(tester.getCenter(onglet).dx, 0.6),
        reason: l,
      );
      // Elle ne prend que sa place : sinon, son contenu part à gauche.
      expect(
        tester.getSize(rangee).width,
        lessThan(tester.getSize(onglet).width),
      );
    }
  });

  testWidgets('petit téléphone, grands textes : rien ne déborde', (
    tester,
  ) async {
    for (final onglet in TablOnglet.values) {
      await _poser(tester, actif: onglet, largeur: 320, texte: 2);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_plus(tester).dx, 160);
    }
  });
}
