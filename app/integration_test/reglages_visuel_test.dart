import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/ecrans/feuille_reglages.dart';
import 'package:app/l10n/textes.dart';
import 'package:app/navigation/langue_de_l_app.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// La feuille Réglages refaite, sur un simulateur (Tabl Testeur) :
//   flutter test integration_test/reglages_visuel_test.dart -d <id> \
//     --dart-define=DOSSIER_CAPTURES=<dossier>
// `FILMER=true` : un changement de langue pour de vrai, à filmer à côté
// (`xcrun simctl io … recordVideo`).

const _dossier = String.fromEnvironment('DOSSIER_CAPTURES');
const _filmer = bool.fromEnvironment('FILMER');
final _cle = GlobalKey();
var _etape = 0;

Future<void> _capture(WidgetTester tester, String nom) async {
  await tester.pumpAndSettle();
  final boite =
      _cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boite.toImage(pixelRatio: 2);
  final octets = await image.toByteData(format: ui.ImageByteFormat.png);
  final chemin =
      '$_dossier/reglages_${(++_etape).toString().padLeft(2, '0')}_$nom.png';
  await File(chemin).writeAsBytes(octets!.buffer.asUint8List());
  debugPrint('CAPTURE:$chemin');
}

class _Profil extends StatelessWidget {
  const _Profil();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          clipBehavior: Clip.antiAlias,
          builder: (_) => FeuilleReglages(
            profilPrive: true,
            onProfilPrive: (_) {},
            deconnexionEnCours: false,
            onComptesBloques: () {},
            onAide: () {},
            onRevoirExplications: () {},
            onSeDeconnecter: () {},
            onSupprimerCompte: () {},
          ),
        ),
        child: Text(tr.reglages),
      ),
    ),
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('les Réglages refaits', (tester) async {
    final apparence = ValueNotifier(Apparence.clair);
    final langue = LangueChoisie(const Locale('fr'));
    await tester.pumpWidget(
      RepaintBoundary(
        key: _cle,
        child: TablVoileLangue(
          child: SelonLaLangue(
            reglage: langue,
            builder: (locale) => ValueListenableBuilder<Apparence>(
              valueListenable: apparence,
              builder: (context, choix, _) => MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: locale,
                supportedLocales: Traductions.supportedLocales,
                localizationsDelegates: Traductions.localizationsDelegates,
                theme: TablTheme.charte(),
                darkTheme: TablTheme.nuit(),
                themeMode: TablTheme.mode(choix),
                builder: (context, ecran) => TablApparence(
                  reglage: apparence,
                  child: TablBasculeApparence(child: ecran!),
                ),
                home: const _Profil(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();

    if (_filmer) {
      binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      await tester.tap(find.text('Langue'));
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      await tester.tap(find.text('Deutsch'));
      await Future<void>.delayed(const Duration(milliseconds: 3000));
      return;
    }

    await _capture(tester, 'feuille');
    await tester.tap(find.text('Langue'));
    await _capture(tester, 'langue_ouverte');
    apparence.value = Apparence.sombre;
    await _capture(tester, 'langue_ouverte_nuit');
    await tester.tap(find.text('Deutsch'));
    await tester.pump(const Duration(milliseconds: 600));
    final boite =
        _cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boite.toImage(pixelRatio: 2);
    final octets = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '$_dossier/reglages_${(++_etape).toString().padLeft(2, '0')}_voile.png',
    ).writeAsBytes(octets!.buffer.asUint8List());
    await tester.pump(const Duration(seconds: 2));
    await _capture(tester, 'apres');
  });
}
