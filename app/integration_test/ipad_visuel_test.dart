import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'demo_remplie.dart' as demo;

// L'app remplie de la démo (rien ne part vers Supabase), onglet par onglet,
// pour juger la mise en page d'un grand écran (iPad) ou d'un téléphone :
//   (cd scripts/.cache_photos && python3 -m http.server 8799)
//   flutter test integration_test/ipad_visuel_test.dart -d <simulateur> \
//     --dart-define-from-file=.env | while read l; do case "$l" in
//     *CAPTURE:*) xcrun simctl io <simulateur> screenshot "<dossier>/${l##*CAPTURE:}.png";;
//   esac; done
// À chaque « CAPTURE:nom », le Mac prend l'écran (la carte Mapbox comprise).
// Jamais sur le simulateur où l'on se sert de l'app : le test la réinstalle.

Future<void> _capture(WidgetTester tester, String nom) async {
  await tester.pump(const Duration(seconds: 2));
  debugPrint('CAPTURE:$nom');
  // Le temps que le Mac prenne l'écran.
  await Future<void>.delayed(const Duration(seconds: 2));
}

Future<void> _onglet(WidgetTester tester, String nom) async {
  await tester.tap(find.bySemanticsLabel(nom).first);
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('chaque onglet', (tester) async {
    final semantique = SemanticsBinding.instance.ensureSemantics();
    demo.main();
    await tester.pump(const Duration(seconds: 6));
    await _capture(tester, 'ipad_1_fil');

    await _onglet(tester, 'Explorer');
    await tester.pump(const Duration(seconds: 4));
    await _capture(tester, 'ipad_2_explorer');

    await _onglet(tester, 'Profil');
    await _capture(tester, 'ipad_3_profil');
    await tester.tap(find.bySemanticsLabel(RegExp('^Listes')).first);
    await tester.pump(const Duration(seconds: 2));
    await _capture(tester, 'ipad_3b_listes');

    await _onglet(tester, 'Fil');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await _capture(tester, 'ipad_4_fil_plus_bas');
    semantique.dispose();
  });
}
