import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/ecrans/feuille_choix_notifications.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../services/services_simules.dart';

class _ChoixQuiEchoue extends ChoixNotificationsSimule {
  @override
  Future<void> couper(Set<FamilleNotification> familles) async =>
      throw Exception('réseau');
}

void main() {
  Future<void> ouvrir(WidgetTester tester, ChoixNotifications choix) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FeuilleChoixNotifications(choix: choix)),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool recue(WidgetTester tester, String libelle) => tester
      .widget<TablInterrupteur>(
        find.byWidgetPredicate(
          (w) => w is TablInterrupteur && w.libelle == libelle,
        ),
      )
      .valeur;

  testWidgets('chaque famille, reçue sauf celles déjà coupées', (tester) async {
    await ouvrir(tester, ChoixNotificationsSimule({FamilleNotification.jaime}));
    expect(find.text('Abonnés'), findsOneWidget);
    expect(find.text('Sorties'), findsOneWidget);
    expect(recue(tester, "J'aime"), isFalse);
    expect(recue(tester, 'Commentaires'), isTrue);
  });

  testWidgets('couper une famille l’enregistre au compte', (tester) async {
    final choix = ChoixNotificationsSimule();
    await ouvrir(tester, choix);
    await tester.tap(find.text('Commentaires'));
    await tester.pumpAndSettle();
    expect(recue(tester, 'Commentaires'), isFalse);
    expect(await choix.coupees(), {FamilleNotification.commentaires});
  });

  testWidgets("si l'enregistrement échoue, l'interrupteur revient", (
    tester,
  ) async {
    await ouvrir(tester, _ChoixQuiEchoue());
    await tester.tap(find.text('Avis'));
    await tester.pumpAndSettle();
    expect(recue(tester, 'Avis'), isTrue);
    await tester.pump(const Duration(seconds: 5));
  });
}
