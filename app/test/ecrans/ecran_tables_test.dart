import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_tables.dart';
import '../services/services_simules.dart';

class _FauxTableService extends TableServiceSimule {
  _FauxTableService({
    List<ResumeTable> tables = const [],
    List<ResumeTable> invitations = const [],
  }) : _tables = List.of(tables),
       _invitations = List.of(invitations);

  final List<ResumeTable> _tables;
  List<ResumeTable> _invitations;
  final List<String> invitationsAcceptees = [];
  final List<String> invitationsRefusees = [];

  @override
  Future<List<ResumeTable>> mesTables() async => List.of(_tables);

  @override
  Future<List<ResumeTable>> mesInvitations() async => List.of(_invitations);

  @override
  Future<void> accepterInvitation(String tableId) async {
    invitationsAcceptees.add(tableId);
    _invitations = _invitations.where((t) => t.id != tableId).toList();
  }

  @override
  Future<void> refuserInvitation(String tableId) async {
    invitationsRefusees.add(tableId);
    _invitations = _invitations.where((t) => t.id != tableId).toList();
  }
}

class _FauxAbonnementService extends AbonnementServiceSimule {
  @override
  Future<bool> monProfilEstPrive() async => true;
  @override
  Future<StatutAbonnement> suivre(String suiviId) async =>
      StatutAbonnement.demandeEnvoyee;
}

void main() {
  testWidgets('aucune table ni invitation : état vide avec CTA', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EcranTables(
          tableService: _FauxTableService(),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Créez votre première Table'), findsOneWidget);
    expect(find.text('Créer une Table'), findsOneWidget);
  });

  testWidgets('affiche les Tables avec leur état prioritaire', (tester) async {
    final service = _FauxTableService(
      tables: const [
        ResumeTable(
          id: 't1',
          nom: 'Marbella',
          emoji: '☀️',
          nombreMembres: 6,
          etatTexte: 'À vous de voter',
          actionRequise: true,
        ),
        ResumeTable(
          id: 't2',
          nom: 'Ski',
          nombreMembres: 3,
          etatTexte: 'Rien de nouveau',
          actionRequise: false,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: EcranTables(
          tableService: service,
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Marbella'), findsOneWidget);
    expect(find.text('À vous de voter'), findsOneWidget);
    expect(find.text('Ski'), findsOneWidget);
    expect(find.text('Rien de nouveau'), findsOneWidget);
  });

  testWidgets('affiche une invitation et permet de l\'accepter', (
    tester,
  ) async {
    final service = _FauxTableService(
      invitations: const [
        ResumeTable(
          id: 't3',
          nom: 'Famille',
          nombreMembres: 0,
          etatTexte: 'Invitation en attente',
          actionRequise: true,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: EcranTables(
          tableService: service,
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Famille'), findsOneWidget);
    expect(find.text('Accepter'), findsOneWidget);

    await tester.tap(find.text('Accepter'));
    await tester.pumpAndSettle();

    expect(service.invitationsAcceptees, ['t3']);
    expect(find.text('Famille'), findsNothing);
  });

  testWidgets('refuser une invitation la retire de la liste', (tester) async {
    final service = _FauxTableService(
      invitations: const [
        ResumeTable(
          id: 't4',
          nom: 'Les gars',
          nombreMembres: 0,
          etatTexte: 'Invitation en attente',
          actionRequise: true,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: EcranTables(
          tableService: service,
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Refuser'));
    await tester.pumpAndSettle();

    expect(service.invitationsRefusees, ['t4']);
    expect(find.text('Les gars'), findsNothing);
  });
}
