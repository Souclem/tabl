import 'package:app/theme/tabl_theme.dart';
import 'package:app/widgets/zoom_photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _cle = ValueKey('photo');

Widget _app(Widget enfant) => MaterialApp(
  theme: TablTheme.charte(),
  home: Scaffold(body: enfant),
);

Widget _photo() => const ColoredBox(
  key: _cle,
  color: Color(0xFF884422),
  child: SizedBox(width: 200, height: 250),
);

void main() {
  testWidgets('à deux doigts, la photo se lève au-dessus de l’écran, '
      'grandit avec eux, puis revient à sa place', (tester) async {
    await tester.pumpWidget(
      _app(Center(child: TablZoomPhoto(child: _photo()))),
    );
    final centre = tester.getCenter(find.byKey(_cle));
    final a = await tester.startGesture(centre - const Offset(20, 0));
    final b = await tester.startGesture(centre + const Offset(20, 0));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await a.moveBy(const Offset(-12, 0));
      await b.moveBy(const Offset(12, 0));
      await tester.pump();
    }

    // Levée : la même photo, dans le calque au-dessus de tout, agrandie.
    expect(find.byKey(_cle), findsNWidgets(2));
    final levee = tester.getRect(find.byKey(_cle).last);
    expect(levee.width, greaterThan(200 * 2));

    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(find.byKey(_cle), findsOneWidget);
    expect(tester.getSize(find.byKey(_cle)), const Size(200, 250));
  });

  testWidgets('un seul doigt ne zoome pas : un carrousel glisse, un toucher '
      'reste un toucher', (tester) async {
    var touchee = 0;
    var page = 0;
    await tester.pumpWidget(
      _app(
        GestureDetector(
          onTap: () => touchee++,
          child: SizedBox(
            height: 300,
            child: PageView(
              onPageChanged: (p) => page = p,
              children: [
                TablZoomPhoto(child: _photo()),
                TablZoomPhoto(child: _photo()),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(_cle).first);
    await tester.pump();
    expect(touchee, 1);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(page, 1);
    expect(find.byKey(_cle), findsOneWidget);
  });

  testWidgets('la photo de profil touchée s’ouvre en grand, et se referme '
      'd’un toucher ; sans photo, rien ne s’ouvre', (tester) async {
    await tester.pumpWidget(
      _app(
        const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TablAvatarAgrandissable(
                pseudo: 'nina',
                photoUrl: 'https://exemple.com/nina.jpg',
                rayon: 40,
              ),
              TablAvatarAgrandissable(
                pseudo: 'paul',
                photoUrl: null,
                rayon: 40,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Voir la photo de profil'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Voir la photo de profil'));
    await tester.pumpAndSettle();
    final grand = find.bySemanticsLabel('Fermer la photo');
    expect(grand, findsOneWidget);
    expect(
      tester.getSize(find.byType(CircleAvatar).last).width,
      greaterThan(300),
    );

    await tester.tap(grand);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Fermer la photo'), findsNothing);
  });
}
