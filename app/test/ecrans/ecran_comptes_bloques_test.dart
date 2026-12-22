import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_image_mock/network_image_mock.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/ecran_comptes_bloques.dart';
import '../services/services_simules.dart';

class _Abonnements extends AbonnementServiceSimule {
  _Abonnements(this.bloques, {this.panne = false});

  final List<ProfilPublic> bloques;
  bool panne;
  final debloques = <String>[];

  @override
  Future<List<ProfilPublic>> comptesBloques() async {
    if (panne) throw StateError('hors ligne');
    return [
      for (final p in bloques)
        if (!debloques.contains(p.id)) p,
    ];
  }

  @override
  Future<void> debloquer(String profilId) async => debloques.add(profilId);
}

const _emma = ProfilPublic(
  id: 'emma-id',
  pseudo: 'emma',
  statut: StatutAbonnement.aucun,
);
const _lucas = ProfilPublic(
  id: 'lucas-id',
  pseudo: 'lucas',
  statut: StatutAbonnement.aucun,
);

Future<void> _ouvrir(WidgetTester tester, _Abonnements abonnements) async {
  await mockNetworkImagesFor(() async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.nuit(),
        home: EcranComptesBloques(
          abonnementService: abonnements,
          souvenirService: const SouvenirServiceSimule(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  });
}

void main() {
  testWidgets('mes comptes bloqués, et « Débloquer » après confirmation', (
    tester,
  ) async {
    final abonnements = _Abonnements([_emma, _lucas]);
    await _ouvrir(tester, abonnements);
    expect(find.text('emma'), findsOneWidget);
    expect(find.text('lucas'), findsOneWidget);

    await tester.tap(find.widgetWithText(TablPetitBouton, 'Débloquer').first);
    await tester.pumpAndSettle();
    expect(find.text('Débloquer emma ?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(TablDialogue),
        matching: find.text('Débloquer'),
      ),
    );
    await tester.pumpAndSettle();

    expect(abonnements.debloques, ['emma-id']);
    expect(find.text('emma'), findsNothing);
    expect(find.text('lucas'), findsOneWidget);
  });

  testWidgets('aucun compte bloqué : dit simplement', (tester) async {
    await _ouvrir(tester, _Abonnements(const []));
    expect(find.text('Aucun compte bloqué'), findsOneWidget);
  });

  testWidgets('hors ligne : « Réessayer » relit la liste', (tester) async {
    final abonnements = _Abonnements([_emma], panne: true);
    await _ouvrir(tester, abonnements);
    expect(find.text('Liste indisponible'), findsOneWidget);
    abonnements.panne = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('emma'), findsOneWidget);
  });
}
