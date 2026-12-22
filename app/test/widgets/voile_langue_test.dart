import 'package:app/l10n/textes.dart';
import 'package:app/navigation/langue_de_l_app.dart';
import 'package:app/navigation/mon_profil.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Changer de langue dans les Réglages : un voile, « Bon appétit » dans la
// nouvelle langue, l'app qui repart dessous, sur le profil.

void main() {
  testWidgets('le voile monte, « Guten Appetit » s’écrit, la langue change '
      'dessous, puis il s’en va', (tester) async {
    final langue = LangueChoisie(const Locale('fr'));
    late BuildContext contexte;
    await tester.pumpWidget(
      TablVoileLangue(
        child: SelonLaLangue(
          reglage: langue,
          builder: (locale) => MaterialApp(
            locale: locale,
            supportedLocales: Traductions.supportedLocales,
            localizationsDelegates: Traductions.localizationsDelegates,
            theme: TablTheme.charte(),
            home: Builder(
              builder: (context) {
                contexte = context;
                return const Scaffold(body: SizedBox.expand());
              },
            ),
          ),
        ),
      ),
    );
    final c = TablCouleurs.of(contexte);
    final fin = TablLangue.choisir(
      contexte,
      const Locale('de'),
      voile: (fond: c.fond, style: c.titreEcran),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Guten Appetit'), findsOneWidget);
    // La langue change une fois le voile monté.
    expect(langue.value, const Locale('fr'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(langue.value, const Locale('de'));
    // La phrase reste un instant, puis le voile s'en va.
    // L'encre s'écrit, la phrase reste un instant, puis le voile part.
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await fin;
    expect(find.text('Guten Appetit'), findsNothing);
  });

  testWidgets('sans animations : la langue change d’un coup', (tester) async {
    final langue = LangueChoisie(null);
    late BuildContext contexte;
    await tester.pumpWidget(
      TablVoileLangue(
        child: SelonLaLangue(
          reglage: langue,
          builder: (locale) => MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  contexte = context;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      ),
    );
    await TablLangue.choisir(
      contexte,
      const Locale('it'),
      voile: (fond: const Color(0xFFFFFFFF), style: const TextStyle()),
    );
    expect(langue.value, const Locale('it'));
    expect(find.text('Buon appetito'), findsNothing);
  });

  test('après un changement de langue, l’app rouvre une fois sur le '
      'profil', () {
    final monProfil = MonProfil();
    expect(monProfil.aRouvrir(), isFalse);
    monProfil.rouvrirApresLangue();
    expect(monProfil.aRouvrir(), isTrue);
    expect(monProfil.aRouvrir(), isFalse);
  });
}
