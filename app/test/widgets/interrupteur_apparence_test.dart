import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

// L'interrupteur Clair ⇄ Sombre des Réglages, et le thème qui se répand
// en cercle depuis lui.

Widget _seul({
  required bool sombre,
  required void Function(bool, Offset) onChange,
}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: TablInterrupteurApparence(sombre: sombre, onChange: onChange),
    ),
  ),
);

void main() {
  testWidgets('le toucher passe à la nuit, en disant d’où ; le glisser vers '
      'la gauche revient au jour', (tester) async {
    final changes = <(bool, Offset)>[];
    await tester.pumpWidget(
      _seul(sombre: false, onChange: (s, c) => changes.add((s, c))),
    );
    final cadre = tester.getRect(find.byType(TablInterrupteurApparence));
    await tester.tap(find.byType(TablInterrupteurApparence));
    await tester.pumpAndSettle();
    expect(changes.single.$1, isTrue);
    expect(changes.single.$2, cadre.center);
    // Toucher encore : il ne redemande pas la nuit.
    await tester.fling(
      find.byType(TablInterrupteurApparence),
      const Offset(-80, 0),
      800,
    );
    await tester.pumpAndSettle();
    expect([for (final c in changes) c.$1], [true, false]);
  });

  testWidgets('VoiceOver : « Apparence », son état', (tester) async {
    final semantique = tester.ensureSemantics();
    await tester.pumpWidget(_seul(sombre: true, onChange: (_, _) {}));
    expect(
      tester.getSemantics(find.byType(TablInterrupteurApparence)),
      matchesSemantics(
        label: 'Apparence',
        value: 'Sombre',
        isButton: true,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
      ),
    );
    semantique.dispose();
  });

  testWidgets('le thème change depuis l’interrupteur : l’écran d’avant en '
      'image, puis un cercle qui gagne tout l’écran', (tester) async {
    final reglage = ValueNotifier(Apparence.clair);
    late BuildContext contexte;
    await tester.pumpWidget(
      ValueListenableBuilder<Apparence>(
        valueListenable: reglage,
        builder: (context, choix, _) => MaterialApp(
          theme: TablTheme.charte(),
          darkTheme: TablTheme.nuit(),
          themeMode: TablTheme.mode(choix),
          builder: (context, ecran) => TablApparence(
            reglage: reglage,
            child: TablBasculeApparence(child: ecran!),
          ),
          home: Builder(
            builder: (context) {
              contexte = context;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      ),
    );
    // L'image de l'écran se prend pour de vrai (hors du temps du test) ;
    // le cercle avance ensuite image par image.
    late Future<void> fin;
    await tester.runAsync(() async {
      fin = TablApparence.choisir(
        contexte,
        Apparence.sombre,
        depuis: const Offset(200, 300),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    expect(reglage.value, Apparence.sombre);
    await tester.pump();
    // L'écran d'avant, troué du cercle, par-dessus le nouveau thème.
    expect(find.byKey(TablBasculeApparence.voile), findsOneWidget);
    await tester.pumpAndSettle();
    // La fin de la bascule vit hors du temps du test.
    await tester.runAsync(() => fin);
    await tester.pump();
    expect(TablCouleurs.of(contexte).estSombre, isTrue);
    expect(find.byKey(TablBasculeApparence.voile), findsNothing);
  });

  testWidgets('sans animations (réglage du téléphone) : le thème change '
      'd’un coup', (tester) async {
    final reglage = ValueNotifier(Apparence.clair);
    late BuildContext contexte;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          builder: (context, ecran) => TablApparence(
            reglage: reglage,
            child: TablBasculeApparence(child: ecran!),
          ),
          home: Builder(
            builder: (context) {
              contexte = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    await TablApparence.choisir(
      contexte,
      Apparence.sombre,
      depuis: Offset.zero,
      attente: const Duration(seconds: 1),
    );
    expect(reglage.value, Apparence.sombre);
  });
}
