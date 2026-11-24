import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_connexion.dart';
import 'package:app/ecrans/ecran_onboarding.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/main.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'services/services_simules.dart';

class _FauxAuthService implements AuthService {
  _FauxAuthService({this._utilisateurConnecte});

  final Utilisateur? _utilisateurConnecte;

  @override
  Future<Utilisateur> connexion({
    required String email,
    required String motDePasse,
  }) => throw UnimplementedError();

  @override
  Future<ResultatInscription> inscription({
    required String email,
    required String motDePasse,
    required String pseudo,
  }) => throw UnimplementedError();

  @override
  Future<Utilisateur?> utilisateurConnecte() async => _utilisateurConnecte;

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

/// Faux [AbonnementService] : aucune méthode n'est appelée dans ces
/// tests, les écrans se contentent de le recevoir en paramètre.
class _FauxAbonnementService extends AbonnementServiceSimule {
  @override
  Future<bool> monProfilEstPrive() async => true;
}

class _FauxEtatOnboarding implements EtatOnboarding {
  _FauxEtatOnboarding({required bool dejaVu}) : _vu = dejaVu;

  bool _vu;

  @override
  Future<bool> aDejaVuOnboarding() async => _vu;

  @override
  Future<void> marquerOnboardingVu() async => _vu = true;
}

void main() {
  testWidgets(
    'EcranDemarrage affiche EcranOnboarding quand le parcours n\'a jamais été vu',
    (tester) async {
      await tester.pumpWidget(
        FournisseurServices(
          services: ServicesSimules(
            auth: _FauxAuthService(),
            abonnements: _FauxAbonnementService(),
          ),
          child: MaterialApp(
            home: EcranDemarrage(
              etatOnboarding: _FauxEtatOnboarding(dejaVu: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EcranOnboarding), findsOneWidget);
      expect(find.byType(EcranConnexion), findsNothing);
    },
  );

  testWidgets(
    'EcranDemarrage affiche EcranConnexion quand le parcours a déjà été vu',
    (tester) async {
      await tester.pumpWidget(
        FournisseurServices(
          services: ServicesSimules(
            auth: _FauxAuthService(),
            abonnements: _FauxAbonnementService(),
          ),
          child: MaterialApp(
            home: EcranDemarrage(
              etatOnboarding: _FauxEtatOnboarding(dejaVu: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EcranConnexion), findsOneWidget);
      expect(find.byType(EcranOnboarding), findsNothing);
    },
  );

  testWidgets(
    'EcranDemarrage affiche EcranPrincipal quand une session valide existe '
    'déjà',
    (tester) async {
      const utilisateur = Utilisateur(
        id: '1',
        email: 'camille@exemple.com',
        pseudo: 'camille',
      );

      await tester.pumpWidget(
        FournisseurServices(
          services: ServicesSimules(
            auth: _FauxAuthService(utilisateurConnecte: utilisateur),
            abonnements: _FauxAbonnementService(),
          ),
          child: MaterialApp(
            home: EcranDemarrage(
              etatOnboarding: _FauxEtatOnboarding(dejaVu: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EcranPrincipal), findsOneWidget);
      expect(find.byType(EcranConnexion), findsNothing);
    },
  );
}
