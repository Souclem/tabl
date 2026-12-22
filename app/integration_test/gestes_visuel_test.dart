import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Les petits gestes (2026-12-17), à filmer sur Tabl Testeur
// (`xcrun simctl io … recordVideo`) : la lune de chargement, le signet
// qui se remplit, l'épingle qui se plante.

class _Gestes extends StatefulWidget {
  const _Gestes();

  @override
  State<_Gestes> createState() => _GestesState();
}

class _GestesState extends State<_Gestes> {
  bool _actif = false;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TablChargementLune(taille: 48),
            const SizedBox(height: 40),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TablIconeAnimee(
                  vide: Icons.bookmark_border_rounded,
                  pleine: Icons.bookmark_rounded,
                  active: _actif,
                  taille: 44,
                  couleurVide: c.texte,
                  couleurPleine: c.accent,
                ),
                const SizedBox(width: 60),
                TablIconeAnimee(
                  vide: Icons.push_pin_outlined,
                  pleine: Icons.push_pin_rounded,
                  active: _actif,
                  taille: 44,
                  couleurVide: c.texte,
                  couleurPleine: c.accentTexte,
                  mouvement: MouvementIcone.planter,
                ),
              ],
            ),
            const SizedBox(height: 40),
            TextButton(
              onPressed: () => setState(() => _actif = !_actif),
              child: const Text('Basculer'),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('les petits gestes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TablTheme.charte(),
        home: const _Gestes(),
      ),
    );
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      await tester.tap(find.text('Basculer'));
    }
    await Future<void>.delayed(const Duration(milliseconds: 1500));
  });
}
