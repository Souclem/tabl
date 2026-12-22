import 'package:app/widgets/onglets_glissants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Quatre pages, comme la barre : la page posée change avec [onGlisse],
/// comme dans l'écran principal.
class _Banc extends StatefulWidget {
  const _Banc({
    this.depart = 1,
    required this.touchees,
    this.sansGlissement = const {},
  });

  final int depart;
  final List<String> touchees;
  final Set<int> sansGlissement;

  @override
  State<_Banc> createState() => _BancState();
}

class _BancState extends State<_Banc> {
  late int index = widget.depart;
  final glissees = <int>[];
  final approches = <int>[];

  /// Une page choisie dans la barre.
  void choisir(int i) => setState(() => index = i);

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: TablOngletsGlissants(
      index: index,
      onApproche: approches.add,
      sansGlissement: widget.sansGlissement,
      onGlisse: (i) => setState(() {
        glissees.add(i);
        index = i;
      }),
      pages: [
        for (final nom in ['Fil', 'Tables', 'Explorer', 'Profil'])
          _Page(nom: nom, touchees: widget.touchees),
      ],
    ),
  );
}

class _Page extends StatefulWidget {
  const _Page({required this.nom, required this.touchees});

  final String nom;
  final List<String> touchees;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  int compte = 0;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFFFFFFF),
    child: Stack(
      children: [
        Center(child: Text('${widget.nom} $compte')),
        // Un bouton collé au bord gauche, sous la zone du glissement.
        Positioned(
          left: 0,
          top: 100,
          child: GestureDetector(
            onTap: () {
              widget.touchees.add(widget.nom);
              setState(() => compte++);
            },
            child: SizedBox(
              width: 60,
              height: 60,
              child: Text('bouton ${widget.nom}'),
            ),
          ),
        ),
      ],
    ),
  );
}

_BancState _banc(WidgetTester tester) => tester.state(find.byType(_Banc));

Future<void> _glisser(WidgetTester tester, Offset depart, double dx) async {
  final g = await tester.startGesture(depart);
  for (var i = 0; i < 10; i++) {
    await g.moveBy(Offset(dx / 10, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('depuis le bord gauche, on glisse jusqu’à la page d’avant ; '
      'depuis le bord droit, jusqu’à celle d’après', (tester) async {
    await tester.pumpWidget(const _Banc(touchees: []));
    final ecran = tester.getSize(find.byType(TablOngletsGlissants));
    expect(find.text('Tables 0'), findsOneWidget);
    expect(find.text('Fil 0'), findsNothing);

    await _glisser(tester, Offset(4, ecran.height / 2), 400);
    expect(_banc(tester).glissees, [0]);
    // La voisine a été annoncée dès le début du glissement.
    expect(_banc(tester).approches, [0]);
    expect(find.text('Fil 0'), findsOneWidget);
    expect(find.text('Tables 0'), findsNothing);
    expect(tester.getTopLeft(find.byType(_Page).first).dx, 0);

    await _glisser(tester, Offset(ecran.width - 4, ecran.height / 2), -400);
    await _glisser(tester, Offset(ecran.width - 4, ecran.height / 2), -400);
    expect(_banc(tester).glissees, [0, 1, 2]);
    expect(find.text('Explorer 0'), findsOneWidget);
  });

  testWidgets('une page sans glissement (la carte) garde ses bords : le '
      'doigt qui y glisse ne la quitte pas, la barre si', (tester) async {
    final touchees = <String>[];
    await tester.pumpWidget(
      _Banc(depart: 2, touchees: touchees, sansGlissement: const {2}),
    );
    final ecran = tester.getSize(find.byType(TablOngletsGlissants));

    await _glisser(tester, Offset(4, ecran.height / 2), 400);
    await _glisser(tester, Offset(ecran.width - 4, ecran.height / 2), -400);
    expect(_banc(tester).glissees, isEmpty);
    expect(find.text('Explorer 0'), findsOneWidget);
    // Le bord est à elle : un toucher y arrive.
    await tester.tap(find.text('bouton Explorer'));
    expect(touchees, ['Explorer']);

    // Choisie dans la barre, une autre page a ses bords.
    _banc(tester).choisir(1);
    await tester.pumpAndSettle();
    await _glisser(tester, Offset(4, ecran.height / 2), 400);
    expect(_banc(tester).glissees, [0]);
  });

  testWidgets('pendant le glissement, la page suit le doigt et la voisine '
      'arrive à côté', (tester) async {
    await tester.pumpWidget(const _Banc(touchees: []));
    final ecran = tester.getSize(find.byType(TablOngletsGlissants));
    final g = await tester.startGesture(Offset(ecran.width - 4, 300));
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Le seuil du geste passé, la page a suivi le reste du chemin.
    Offset page(String texte) => tester.getTopLeft(
      find.ancestor(of: find.text(texte), matching: find.byType(_Page)),
    );
    final tables = page('Tables 0');
    final explorer = page('Explorer 0');
    expect(tables.dx, lessThan(-60));
    expect(explorer.dx, tables.dx + ecran.width);
    await g.up();
    await tester.pumpAndSettle();
  });

  testWidgets('pas assez loin : la page revient ; avant la première, elle '
      'résiste et revient', (tester) async {
    await tester.pumpWidget(const _Banc(depart: 0, touchees: []));
    final ecran = tester.getSize(find.byType(TablOngletsGlissants));

    await _glisser(tester, Offset(ecran.width - 4, 300), -60);
    expect(_banc(tester).glissees, isEmpty);
    expect(find.text('Tables 0'), findsNothing);

    await _glisser(tester, Offset(4, 300), 300);
    expect(_banc(tester).glissees, isEmpty);
    expect(tester.getTopLeft(find.byType(_Page).first).dx, 0);
  });

  testWidgets('un toucher près du bord reste un toucher, et une page '
      'quittée garde son état', (tester) async {
    final touchees = <String>[];
    await tester.pumpWidget(_Banc(touchees: touchees));
    final ecran = tester.getSize(find.byType(TablOngletsGlissants));

    await tester.tapAt(const Offset(6, 130));
    await tester.pump();
    expect(touchees, ['Tables']);
    expect(find.text('Tables 1'), findsOneWidget);

    await _glisser(tester, Offset(ecran.width - 4, 300), -400);
    await _glisser(tester, Offset(4, 300), 400);
    expect(find.text('Tables 1'), findsOneWidget);
  });

  testWidgets('une page choisie dans la barre se pose, sans glisser', (
    tester,
  ) async {
    await tester.pumpWidget(const _Banc(touchees: []));
    _banc(tester).choisir(3);
    await tester.pump();
    expect(find.text('Profil 0'), findsOneWidget);
    expect(find.text('Tables 0'), findsNothing);
  });
}
