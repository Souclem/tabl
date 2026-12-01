// Vérification visuelle d'une publication du Feed sur le simulateur : les
// deux publications de demo_publications.dart (un moment simple, puis le
// pire cas), capturées.
//
//   (cd <dossier des photos> && python3 -m http.server 8799)
//   flutter test integration_test/publication_visuel_test.dart \
//     -d <simulateur> --dart-define-from-file=.env \
//     --dart-define=DOSSIER_CAPTURES=<dossier du Mac>
//
// Chaque « CAPTURE:chemin » du journal donne une image PNG de l'écran,
// écrite par l'app elle-même. Jamais sur le simulateur où l'on se sert de
// l'app : le test la réinstalle, sa session et ses brouillons partent.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'demo_publications.dart';

/// Où écrire les captures : un dossier du Mac (le simulateur y a accès),
/// sinon le dossier temporaire de l'app, effacé avec elle.
const _dossierDemande = String.fromEnvironment('DOSSIER_CAPTURES');
String get _dossier =>
    _dossierDemande.isEmpty ? Directory.systemTemp.path : _dossierDemande;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('publication : simple puis pire cas', (tester) async {
    final cle = GlobalKey();
    final defilement = ScrollController();
    await tester.pumpWidget(
      DemoPublications(cleCapture: cle, defilement: defilement),
    );

    Future<void> capturer(String nom) async {
      // Laisse arriver les photos et les polices.
      await tester.runAsync(() => Future.delayed(const Duration(seconds: 3)));
      await tester.pumpAndSettle();
      final limite =
          cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final chemin = await tester.runAsync(() async {
        final image = await limite.toImage(pixelRatio: 2);
        final octets = await image.toByteData(format: ui.ImageByteFormat.png);
        final fichier = File('$_dossier/$nom.png');
        await fichier.writeAsBytes(octets!.buffer.asUint8List());
        return fichier.path;
      });
      debugPrint('CAPTURE:$chemin');
    }

    await capturer('publication_haut');
    await tester.tap(find.byType(TablSceauRessenti).first);
    await capturer('publication_detail_note');
    await tester.tap(find.byType(TablSceauRessenti).first);
    defilement.jumpTo(560);
    await capturer('publication_pire_cas');
    defilement.jumpTo(defilement.position.maxScrollExtent);
    await capturer('publication_fin');
    expect(binding, isNotNull);
  });
}
