import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_notifications.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

class _FauxNotificationsSysteme implements NotificationsSysteme {
  int activations = 0;
  final _touchees = StreamController<NotificationTouchee>.broadcast();

  void toucher(String type, {String? brouillonId}) =>
      _touchees.add((type: type, brouillonId: brouillonId));

  @override
  Future<void> activer() async => activations++;

  @override
  Stream<NotificationTouchee> get touchees => _touchees.stream;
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
  Future<ResultatCloche?> Function(BuildContext, Brouillon?)? ouvrirParcours,
  EnvoiPublications? envois,
}) => FournisseurServices(
  services: ServicesSimules(
    notifications: _FauxNotificationService(),
    notificationsSysteme: systeme,
    envois: envois,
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
    final reprises = <Brouillon?>[];
    await tester.pumpWidget(
      _app(
        systeme,
        ouvrirParcours: (_, reprise) async {
          reprises.add(reprise);
          return null;
        },
      ),
    );
    await tester.pumpAndSettle();

    // Un rappel d'avant l'identifiant du brouillon : « + », comme avant.
    systeme.toucher(typeNotificationBrouillon);
    await tester.pumpAndSettle();
    expect(reprises, [null]);
    expect(find.byType(EcranNotifications), findsNothing);
  });

  testWidgets('le rappel d\'un brouillon rouvre ce brouillon', (tester) async {
    final racine = Directory.systemTemp.createTempSync('rappel_brouillon');
    addTearDown(() => racine.deleteSync(recursive: true));
    final brouillons = BrouillonsLocaux(racine);
    final brouillon = (await tester.runAsync(
      () => brouillons.ajouterPhoto(
        octets: Uint8List.fromList([1, 2, 3]),
        priseLe: DateTime(2026, 11, 25, 12),
      ),
    ))!;
    final systeme = _FauxNotificationsSysteme();
    final reprises = <String?>[];
    await tester.pumpWidget(
      _app(
        systeme,
        envois: EnvoiPublicationsSimule(brouillons),
        ouvrirParcours: (_, reprise) async {
          reprises.add(reprise?.id);
          return null;
        },
      ),
    );
    await tester.pumpAndSettle();

    systeme.toucher(typeNotificationBrouillon, brouillonId: brouillon.id);
    // Le brouillon se lit sur le disque : du vrai temps.
    for (var i = 0; i < 40 && reprises.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(reprises, [brouillon.id]);

    // Déjà publié ou supprimé : « + », comme d'habitude.
    systeme.toucher(typeNotificationBrouillon, brouillonId: 'parti');
    for (var i = 0; i < 40 && reprises.length < 2; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(reprises, [brouillon.id, null]);
  });
}
