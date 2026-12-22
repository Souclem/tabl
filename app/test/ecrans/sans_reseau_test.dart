import 'package:app/ecrans/sans_reseau.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../services/services_simules.dart';

void main() {
  late BuildContext ecran;

  Future<EtatReseau> demarrer(WidgetTester tester) async {
    final reseau = EtatReseau();
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(reseau: reseau),
        child: MaterialApp(
          theme: TablTheme.charte(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                ecran = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    return reseau;
  }

  testWidgets('tirer pour rafraîchir sans réseau : l’écran le dit', (
    tester,
  ) async {
    final reseau = await demarrer(tester);
    var relu = 0;
    final rafraichir = rafraichirEnLeDisant(ecran, () async {
      relu++;
      reseau.echec();
    });
    await rafraichir();
    await tester.pumpAndSettle();
    expect(relu, 1);
    expect(find.text('Aucune connexion internet'), findsOneWidget);
  });

  testWidgets('avec le réseau, rien à dire', (tester) async {
    await demarrer(tester);
    await rafraichirEnLeDisant(ecran, () async {})();
    await tester.pumpAndSettle();
    expect(find.text('Aucune connexion internet'), findsNothing);
  });
}
