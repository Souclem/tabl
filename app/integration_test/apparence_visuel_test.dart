import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// L'interrupteur Clair ⇄ Sombre et la bascule en cercle, image par image,
// sur un simulateur (Tabl Testeur) :
//   flutter test integration_test/apparence_visuel_test.dart -d <id> \
//     --dart-define=DOSSIER_CAPTURES=<dossier>

const _dossier = String.fromEnvironment('DOSSIER_CAPTURES');
final _cle = GlobalKey();
var _etape = 0;

Future<void> _capture(String nom) async {
  final boite =
      _cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boite.toImage(pixelRatio: 2);
  final octets = await image.toByteData(format: ui.ImageByteFormat.png);
  final chemin =
      '$_dossier/apparence_${(++_etape).toString().padLeft(2, '0')}_$nom.png';
  await File(chemin).writeAsBytes(octets!.buffer.asUint8List());
  debugPrint('CAPTURE:$chemin');
}

/// Des Réglages pour essayer : quelques lignes, et l'apparence comme dans
/// la feuille du profil.
class _Reglages extends StatelessWidget {
  const _Reglages();

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(TablTokens.margeFeuille),
              child: Text('Réglages', style: c.titreEcran),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.margeFeuille,
                vertical: TablTokens.espaceS,
              ),
              child: Row(
                children: [
                  Expanded(child: Text('Apparence', style: c.nom)),
                  TablInterrupteurApparence(
                    sombre: c.estSombre,
                    onChange: (nuit, centre) => TablApparence.choisir(
                      context,
                      nuit ? Apparence.sombre : Apparence.clair,
                      depuis: centre,
                      attente: TablInterrupteurApparenceStyle.attenteBascule,
                    ),
                  ),
                ],
              ),
            ),
            for (final (icone, libelle) in [
              (Icons.translate_rounded, 'Langue'),
              (Icons.block_rounded, 'Comptes bloqués'),
              (Icons.support_agent_rounded, 'Aide et contact'),
            ])
              TablLigneFeuille(icone: icone, libelle: libelle, onPresse: () {}),
          ],
        ),
      ),
    );
  }
}

/// `FILMER=true` : l'animation tourne pour de vrai (le simulateur est
/// filmé à côté, `xcrun simctl io … recordVideo`), sans captures.
const _filmer = bool.fromEnvironment('FILMER');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la nuit tombe, puis le jour revient', (tester) async {
    final reglage = ValueNotifier(Apparence.clair);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _cle,
        child: ValueListenableBuilder<Apparence>(
          valueListenable: reglage,
          builder: (context, choix, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: TablTheme.charte(),
            darkTheme: TablTheme.nuit(),
            themeMode: TablTheme.mode(choix),
            builder: (context, ecran) => TablApparence(
              reglage: reglage,
              child: TablBasculeApparence(child: ecran!),
            ),
            home: const _Reglages(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (_filmer) {
      binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
      for (var i = 0; i < 4; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        await tester.tap(find.byType(TablInterrupteurApparence));
      }
      await Future<void>.delayed(const Duration(milliseconds: 2000));
      return;
    }
    await _capture('jour');

    for (final (vers, nom) in [('nuit', 'vers_nuit'), ('jour', 'vers_jour')]) {
      await tester.tap(find.byType(TablInterrupteurApparence));
      for (final ms in [120, 240, 360, 480, 600, 720, 900, 1150]) {
        await tester.pump(const Duration(milliseconds: 120));
        await _capture('${nom}_$ms');
      }
      await tester.pumpAndSettle();
      await _capture(vers);
    }
  });
}
