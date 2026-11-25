import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_creer_table.dart';
import '../services/services_simules.dart';

class _FauxTableService extends TableServiceSimule {
  final List<({String nom, String? emoji, List<String> membres})> appelsCreer =
      [];

  @override
  Future<GroupeTable> creer({
    required String nom,
    String? emoji,
    List<String> membresInvitesIds = const [],
  }) async {
    appelsCreer.add((nom: nom, emoji: emoji, membres: membresInvitesIds));
    return GroupeTable(
      id: 't-nouvelle',
      nom: nom,
      creeParMoi: true,
      jeSuisAdmin: true,
      membres: const [],
    );
  }
}

class _FauxAbonnementService extends AbonnementServiceSimule {
  @override
  Future<bool> monProfilEstPrive() async => true;

  _FauxAbonnementService({this.amis = const []});

  final List<ProfilPublic> amis;
  @override
  Future<StatutAbonnement> suivre(String suiviId) async =>
      StatutAbonnement.demandeEnvoyee;
  @override
  Future<List<ProfilPublic>> mesRelations() async => amis;
}

/// Pousse EcranCreerTable sur une pile de navigation réelle (pour que
/// `Navigator.pop(true)` ait un écran en dessous, comme en vrai — poussé
/// depuis EcranTables).
Future<void> _ouvrir(
  WidgetTester tester,
  TableService tableService,
  AbonnementService abonnementService,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) => EcranCreerTable(
                  tableService: tableService,
                  abonnementService: abonnementService,
                ),
              ),
            ),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('le bouton Créer reste inactif tant qu\'aucun nom n\'est saisi', (
    tester,
  ) async {
    await _ouvrir(tester, _FauxTableService(), _FauxAbonnementService());

    final bouton = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(bouton.onPressed, isNull);
  });

  testWidgets('créer une Table avec un membre sélectionné appelle le service', (
    tester,
  ) async {
    final service = _FauxTableService();
    final abonnements = _FauxAbonnementService(
      amis: const [
        ProfilPublic(id: 'a1', pseudo: 'emma', statut: StatutAbonnement.abonne),
      ],
    );

    await _ouvrir(tester, service, abonnements);

    await tester.enterText(find.byType(TextField).first, 'Marbella');
    await tester.pump();

    await tester.tap(find.text('emma'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Créer'));
    await tester.pumpAndSettle();

    expect(service.appelsCreer, hasLength(1));
    expect(service.appelsCreer.single.nom, 'Marbella');
    expect(service.appelsCreer.single.emoji, isNull);
    expect(service.appelsCreer.single.membres, ['a1']);
  });
}
