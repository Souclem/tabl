import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Tirer pour rafraîchir avec la lune (2026-12-17), à filmer sur Tabl
// Testeur (`xcrun simctl io … recordVideo`).

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('tirer pour rafraîchir', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TablTheme.charte(),
        home: Scaffold(
          body: TablRafraichir(
            decalage: 60,
            onRefresh: () => Future<void>.delayed(const Duration(seconds: 2)),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 60),
              children: [
                for (var i = 0; i < 12; i++)
                  ListTile(title: Text('Publication ${i + 1}')),
              ],
            ),
          ),
        ),
      ),
    );
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    // Tirer lentement, puis lâcher.
    final geste = await tester.startGesture(
      tester.getCenter(find.text('Publication 2')),
    );
    for (var i = 0; i < 30; i++) {
      await geste.moveBy(const Offset(0, 8));
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
    await geste.up();
    await Future<void>.delayed(const Duration(milliseconds: 3500));
  });
}
