import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_notifications.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

class _FauxNotificationsSysteme implements NotificationsSysteme {
  int activations = 0;
  final _touchees = StreamController<String>.broadcast();

  void toucher(String type) => _touchees.add(type);

  @override
  Future<void> activer() async => activations++;

  @override
  Stream<String> get touchees => _touchees.stream;
}

class _FauxNotificationService
    with NouveautesParLaListe
    implements NotificationService {
  @override
  Future<({List<NotificationTabl> notifications, DateTime? vuesLe})>
  mesNotifications() async => (
    notifications: [
      NotificationTabl(
        type: TypeNotification.demandeSuivi,
        acteur: (id: 'm', pseudo: 'martin', photoUrl: null),
        creeLe: DateTime.now(),
      ),
    ],
    vuesLe: null,
  );

  @override
  Future<void> marquerVues(DateTime moment) async {}
}

const _moi = Utilisateur(id: 'moi', email: 'moi@exemple.com', pseudo: 'moi');

/// L'écran principal, ses notifications du téléphone simulées par
/// [systeme].
Widget _app(
  _FauxNotificationsSysteme systeme, {
  Future<ResultatCloche?> Function(BuildContext)? ouvrirParcours,
}) => FournisseurServices(
  services: ServicesSimules(
    notifications: _FauxNotificationService(),
    notificationsSysteme: systeme,
  ),
  child: MaterialApp(
    home: EcranPrincipal(utilisateur: _moi, ouvrirParcours: ouvrirParcours),
  ),
);

void main() {
  testWidgets('les notifications du téléphone : activées une fois connecté, '
      'et une notification touchée ouvre la cloche', (tester) async {
    final systeme = _FauxNotificationsSysteme();
    await tester.pumpWidget(_app(systeme));
    await tester.pumpAndSettle();
    expect(systeme.activations, 1);
    expect(find.byType(EcranNotifications), findsNothing);

    systeme.toucher('demande_suivi');
    await tester.pumpAndSettle();
    expect(find.byType(EcranNotifications), findsOneWidget);
    expect(find.textContaining('souhaite vous suivre'), findsOneWidget);
  });

  testWidgets('un rappel de brouillon touché ouvre « + », pas la cloche', (
    tester,
  ) async {
    final systeme = _FauxNotificationsSysteme();
    var parcoursOuverts = 0;
    await tester.pumpWidget(
      _app(
        systeme,
        ouvrirParcours: (_) async {
          parcoursOuverts++;
          return null;
        },
      ),
    );
    await tester.pumpAndSettle();

    systeme.toucher(typeNotificationBrouillon);
    await tester.pumpAndSettle();
    expect(parcoursOuverts, 1);
    expect(find.byType(EcranNotifications), findsNothing);
  });
}
