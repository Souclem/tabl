import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/ecrans/ecran_connexion.dart';
import 'package:app/ecrans/ecran_inscription.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/services/services_simules.dart';

// Connexion, « Mot de passe oublié ? » et la case de l'âge, sur un
// simulateur (Tabl Testeur ; un iPad pour la version iPad) :
//   flutter test integration_test/comptes_visuel_test.dart -d <id> \
//     --dart-define=DOSSIER_CAPTURES=<dossier>
// Rien ne part vers Supabase : les comptes sont simulés.

const _dossier = String.fromEnvironment('DOSSIER_CAPTURES');
final _cle = GlobalKey();
var _etape = 0;

Future<void> _capture(WidgetTester tester, String nom) async {
  await tester.pump(const Duration(milliseconds: 600));
  final boite =
      _cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boite.toImage(pixelRatio: 2);
  final octets = await image.toByteData(format: ui.ImageByteFormat.png);
  final chemin =
      '$_dossier/comptes_${(++_etape).toString().padLeft(2, '0')}_$nom.png';
  await File(chemin).writeAsBytes(octets!.buffer.asUint8List());
  debugPrint('CAPTURE:$chemin');
}

class _Auth extends AuthServiceSimule {
  @override
  Future<void> envoyerCodeMotDePasse(String email) async {}
}

Widget _app(Widget ecran) => RepaintBoundary(
  key: _cle,
  child: FournisseurServices(
    services: ServicesSimules(auth: _Auth()),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TablTheme.charte(),
      home: ecran,
    ),
  ),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('connexion et mot de passe oublié', (tester) async {
    await tester.pumpWidget(_app(const EcranConnexion()));
    await _capture(tester, 'connexion');

    await tester.enterText(find.byType(TextField).first, 'lea@exemple.be');
    await tester.tap(find.text('Mot de passe oublié ?'));
    await tester.pumpAndSettle();
    await _capture(tester, 'oublie_adresse');

    await tester.tap(find.text('Recevoir un code'));
    await tester.pumpAndSettle();
    await _capture(tester, 'oublie_code');
  });

  testWidgets("inscription et case de l'âge", (tester) async {
    await tester.pumpWidget(_app(EcranInscription()));
    await tester.ensureVisible(find.text('Créer mon compte'));
    await tester.tap(find.text('Créer mon compte'));
    await tester.pump();
    await tester.ensureVisible(find.text("J'ai 16 ans ou plus"));
    await _capture(tester, 'inscription_erreurs');

    await tester.tap(find.text("J'ai 16 ans ou plus"));
    await _capture(tester, 'inscription_age_coche');
  });
}
