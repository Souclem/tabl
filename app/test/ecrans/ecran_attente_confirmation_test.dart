import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_attente_confirmation.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

/// Faux [AuthService] : `connexion` refuse les N premiers appels (e-mail
/// pas encore confirmé), puis réussit — simule la confirmation qui arrive
/// pendant l'attente.
class _FauxAuthService implements AuthService {
  _FauxAuthService({required this.echecsAvantSucces});

  final int echecsAvantSucces;
  int _appels = 0;

  @override
  Future<Utilisateur> connexion({
    required String email,
    required String motDePasse,
  }) async {
    _appels++;
    if (_appels <= echecsAvantSucces) {
      throw const ErreurAuth("Confirme d'abord ton adresse e-mail.");
    }
    return const Utilisateur(
      id: '1',
      email: 'camille@exemple.com',
      pseudo: 'camille',
    );
  }

  @override
  Future<ResultatInscription> inscription({
    required String email,
    required String motDePasse,
    required String pseudo,
  }) => throw UnimplementedError();

  @override
  Future<Utilisateur?> utilisateurConnecte() => throw UnimplementedError();

  @override
  Future<ResultatConnexionOAuth?> connexionApple() =>
      throw UnimplementedError();

  @override
  Future<ResultatConnexionOAuth?> connexionGoogle() =>
      throw UnimplementedError();

  @override
  Future<Utilisateur> completerProfil({
    required String id,
    required String email,
    required String pseudo,
  }) => throw UnimplementedError();

  @override
  Future<void> deconnexion() => throw UnimplementedError();

  @override
  Future<void> supprimerCompte() => throw UnimplementedError();
}

class _FauxAbonnementService extends AbonnementServiceSimule {
  @override
  Future<bool> monProfilEstPrive() async => true;
}

void main() {
  testWidgets(
    'passe automatiquement sur EcranPrincipal dès que la connexion réussit',
    (tester) async {
      final authService = _FauxAuthService(echecsAvantSucces: 2);

      await tester.pumpWidget(
        FournisseurServices(
          services: ServicesSimules(
            auth: authService,
            abonnements: _FauxAbonnementService(),
          ),
          child: MaterialApp(
            home: EcranAttenteConfirmation(
              email: 'camille@exemple.com',
              motDePasse: 'motdepasse123',
            ),
          ),
        ),
      );

      expect(find.text('Vérifie ta boîte mail'), findsOneWidget);
      expect(find.byType(EcranPrincipal), findsNothing);

      // Deux tics du minuteur (15 s chacun) : toujours pas confirmé.
      await tester.pump(const Duration(seconds: 15));
      await tester.pump(const Duration(seconds: 15));
      expect(find.byType(EcranPrincipal), findsNothing);

      // Troisième tic : la fausse connexion réussit.
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();

      expect(find.byType(EcranPrincipal), findsOneWidget);
    },
  );

  testWidgets('le bouton "Vérifier maintenant" déclenche une vérification '
      'immédiate', (tester) async {
    final authService = _FauxAuthService(echecsAvantSucces: 1);

    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(
          auth: authService,
          abonnements: _FauxAbonnementService(),
        ),
        child: MaterialApp(
          home: EcranAttenteConfirmation(
            email: 'camille@exemple.com',
            motDePasse: 'motdepasse123',
          ),
        ),
      ),
    );

    // Premier appel (échec) déclenché manuellement, sans attendre le
    // minuteur.
    await tester.tap(find.text('Déjà confirmé ? Vérifier maintenant'));
    await tester.pump();
    expect(find.byType(EcranPrincipal), findsNothing);

    // Deuxième appel manuel : réussit.
    await tester.tap(find.text('Déjà confirmé ? Vérifier maintenant'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(EcranPrincipal), findsOneWidget);
  });

  testWidgets("vérifie au retour dans l'app, sans attendre le minuteur", (
    tester,
  ) async {
    final authService = _FauxAuthService(echecsAvantSucces: 0);

    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(
          auth: authService,
          abonnements: _FauxAbonnementService(),
        ),
        child: MaterialApp(
          home: EcranAttenteConfirmation(
            email: 'camille@exemple.com',
            motDePasse: 'motdepasse123',
          ),
        ),
      ),
    );
    expect(find.byType(EcranPrincipal), findsNothing);

    // Parti dans sa boîte mail, puis revenu.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byType(EcranPrincipal), findsOneWidget);
  });
}
