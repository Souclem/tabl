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
  _testsDeLaBulle();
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

  testWidgets('le clavier qui monte : la zone de sécurité fond jusqu’à 0, la '
      'barre reste posée au-dessus du bas, sans saut', (tester) async {
    for (final tassement in [0.0, 1.0]) {
      await _poser(tester, tassement: tassement);
      await tester.pumpAndSettle();
      double? avant;
      for (var clavier = 0.0; clavier <= 40; clavier++) {
        // Comme iOS : le clavier mange la zone de sécurité (34 points).
        tester.view.viewInsets = FakeViewPadding(bottom: clavier);
        tester.view.padding = FakeViewPadding(
          bottom: clavier < 34 ? 34 - clavier : 0,
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'clavier $clavier');
        final marge = TablBarreNavigation.margeBas(
          tester.element(find.byType(TablBarreNavigation)),
        );
        expect(marge, greaterThanOrEqualTo(TablTokens.espaceM));
        if (avant != null) expect((marge - avant).abs(), lessThanOrEqualTo(1));
        avant = marge;
      }
      tester.view
        ..resetViewInsets()
        ..resetPadding();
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

/// Le milieu de l'onglet [nom] dans la barre.
Offset _onglet(WidgetTester tester, String nom) =>
    tester.getCenter(find.bySemanticsLabel(nom));

/// La bulle de verre qui suit le doigt posé sur la barre.
void _testsDeLaBulle() {
  testWidgets('le doigt resté posé fait apparaître la bulle ; elle suit le '
      'doigt et choisit l’onglet où on la lâche', (tester) async {
    final choisis = <TablOnglet>[];
    await _poser(tester, onSelection: choisis.add);
    expect(find.byType(RawMagnifier), findsNothing);

    final g = await tester.startGesture(_onglet(tester, 'Fil'));
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.byType(RawMagnifier), findsOneWidget);
    final depart = tester.getCenter(find.byType(RawMagnifier));
    expect((depart.dx - _onglet(tester, 'Fil').dx).abs(), lessThan(20));

    // D'un onglet à l'autre, le « + » survolé au passage.
    final profil = _onglet(tester, 'Profil');
    for (var i = 0; i < 10; i++) {
      await g.moveTo(Offset.lerp(depart, profil, (i + 1) / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(
      (tester.getCenter(find.byType(RawMagnifier)).dx - profil.dx).abs(),
      lessThan(20),
    );
    expect(choisis, isEmpty);

    await g.up();
    await tester.pumpAndSettle();
    expect(choisis, [TablOnglet.profil]);
    expect(find.byType(RawMagnifier), findsNothing);
  });

  testWidgets('glisser le long de la barre la fait apparaître tout de suite', (
    tester,
  ) async {
    final choisis = <TablOnglet>[];
    await _poser(tester, onSelection: choisis.add);
    final depart = _onglet(tester, 'Fil');
    final g = await tester.startGesture(depart);
    await g.moveBy(const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(RawMagnifier), findsOneWidget);
    await g.moveTo(_onglet(tester, 'Tables'));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(choisis, [TablOnglet.tables]);
  });

  testWidgets('une seule bulle : la pilule s’efface tant que celle de verre '
      'est là, puis renaît sous l’onglet lâché', (tester) async {
    var actif = TablOnglet.feed;
    tester.view.physicalSize = const Size(402, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: StatefulBuilder(
          builder: (context, redessiner) => Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: TablBarreNavigation(
                ongletActif: actif,
                onSelection: (o) => redessiner(() => actif = o),
                onPublier: () {},
              ),
            ),
          ),
        ),
      ),
    );
    final pilule = find.byWidgetPredicate(
      (w) => w is Opacity && w.child is CustomPaint,
    );
    double opacite() => tester.widget<Opacity>(pilule).opacity;
    expect(opacite(), 1);

    final g = await tester.startGesture(_onglet(tester, 'Fil'));
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.byType(RawMagnifier), findsOneWidget);
    expect(opacite(), 0);

    final profil = _onglet(tester, 'Profil');
    await g.moveTo(profil);
    await tester.pump(const Duration(milliseconds: 16));
    await g.up();
    await tester.pump();
    await tester.pump();
    // Déjà sous « Profil » : elle ne glisse pas depuis « Fil ».
    expect((tester.getCenter(pilule).dx - profil.dx).abs(), lessThan(40));
    await tester.pumpAndSettle();
    expect(actif, TablOnglet.profil);
    expect(opacite(), 1);
  });

  testWidgets('un toucher reste un toucher, et le « + » garde le sien, '
      'même appuyé longtemps', (tester) async {
    final choisis = <TablOnglet>[];
    var publie = 0;
    await _poser(tester, onSelection: choisis.add, onPublier: () => publie++);

    await tester.tap(find.bySemanticsLabel('Explorer'));
    await tester.pumpAndSettle();
    expect(choisis, [TablOnglet.carte]);
    expect(find.byType(RawMagnifier), findsNothing);

    final g = await tester.startGesture(_plus(tester));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(RawMagnifier), findsNothing);
    await g.up();
    await tester.pumpAndSettle();
    expect(publie, 1);
  });
}
