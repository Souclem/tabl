import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('5 visages tiennent sur un petit écran et se touchent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? choisi;
    const emojis = ['😞', '😕', '🙂', '😍', '🤩'];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TablSelecteurEmotion(
            emojis: emojis,
            selection: '🙂',
            onSelection: (e) => choisi = e,
          ),
        ),
      ),
    );

    for (final e in emojis) {
      expect(find.text(e), findsOneWidget);
    }
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('😞'));
    expect(choisi, '😞');
    await tester.tap(find.text('🤩'));
    expect(choisi, '🤩');
  });

  testWidgets('en loupe : le visage sous le doigt grossit et dit son nom, '
      'relâcher le choisit', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final choisis = <String>[];
    const emojis = ['😞', '😕', '🙂', '😍', '🤩'];
    const noms = ['Déçu', 'Bof', 'Bien', 'J\'adore', 'Exceptionnel'];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TablSelecteurEmotion(
              emojis: emojis,
              libelles: noms,
              selection: null,
              enLoupe: true,
              onSelection: choisis.add,
            ),
          ),
        ),
      ),
    );
    // La taille d'un visage : son rond, qui s'anime jusqu'à elle.
    double taille(String e) => tester
        .getSize(
          find
              .ancestor(of: find.text(e), matching: find.byType(Container))
              .first,
        )
        .height;
    double opacite(String nom) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.text(nom),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    final repos = taille('🙂');
    expect(opacite('Bien'), 0);

    // Le doigt glisse de 😕 à la place de 🙂 au repos : la rangée se
    // reforme autour de lui, 🙂 vient sous le doigt.
    final auRepos = {for (final e in emojis) e: tester.getCenter(find.text(e))};
    final doigt = await tester.startGesture(auRepos['😕']!);
    await tester.pumpAndSettle();
    await doigt.moveTo(auRepos['🙂']!);
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('🙂')).dx, closeTo(auRepos['🙂']!.dx, 1));

    expect(taille('🙂'), greaterThan(repos * 1.5));
    expect(opacite('Bien'), 1);
    expect(opacite('Bof'), 0);
    // Rien n'est choisi tant que le doigt est posé.
    expect(choisis, isEmpty);
    expect(tester.takeException(), isNull);

    await doigt.up();
    await tester.pumpAndSettle();
    expect(choisis, ['🙂']);
    expect(taille('🙂'), closeTo(repos, 0.5));

    await tester.tap(find.text('🤩'));
    await tester.pumpAndSettle();
    expect(choisis, ['🙂', '🤩']);
  });
}
