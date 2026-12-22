import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets/widgets.dart';

void main() {
  testWidgets('se dessine même sans thème ni sens d\'écriture au-dessus', (
    tester,
  ) async {
    await tester.pumpWidget(const TablErreurAffichage());
    expect(find.text('Impossible d’afficher ceci.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dans l\'app, aux couleurs de la charte', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.nuit(),
        home: const Scaffold(body: TablErreurAffichage()),
      ),
    );
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });
}
