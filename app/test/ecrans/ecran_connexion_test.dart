import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_accueil.dart';
import 'package:app/ecrans/ecran_connexion.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

class _FauxAuthService implements AuthService {
  int appelsApple = 0;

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
  Future<Utilisateur?> utilisateurConnecte() => throw UnimplementedError();

  @override
  Future<ResultatConnexionOAuth?> connexionApple() async {
    appelsApple++;
    // Comme une connexion annulée : l'écran ne fait rien de plus.
    return null;
  }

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
  testWidgets('racine (aucune route en dessous) : le bouton retour amène sur '
      "l'accueil au lieu de vider le Navigator", (tester) async {
    final authService = _FauxAuthService();

    // EcranConnexion posé directement comme unique route — exactement
    // ce que fait EcranDemarrage pour un utilisateur qui revient
    // (onboarding déjà vu, voir main.dart).
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(
          auth: authService,
          abonnements: _FauxAbonnementService(),
        ),
        child: MaterialApp(home: const EcranConnexion()),
      ),
    );

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    // `pump` à durée fixe : EcranAccueil a un fond qui respire en
    // boucle, une animation qui ne s'arrête jamais et ferait échouer
    // `pumpAndSettle`.
    await tester.pump(const Duration(milliseconds: 1200));

    // Le Navigator n'est pas vidé : on atterrit sur l'accueil.
    expect(find.byType(EcranAccueil), findsOneWidget);
  });

  group('Continuer avec Apple', () {
    Future<_FauxAuthService> ouvrir(WidgetTester tester) async {
      final authService = _FauxAuthService();
      await tester.pumpWidget(
        FournisseurServices(
          services: ServicesSimules(
            auth: authService,
            abonnements: _FauxAbonnementService(),
          ),
          child: MaterialApp(home: const EcranConnexion()),
        ),
      );
      return authService;
    }

    testWidgets('sur iPhone, le bouton lance la connexion Apple', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final authService = await ouvrir(tester);

      await tester.tap(find.text('Continuer avec Apple'));
      await tester.pump();

      expect(authService.appelsApple, 1);
      expect(find.text('Bientôt disponible.'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets("sur Android, il n'est pas proposé", (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await ouvrir(tester);

      expect(find.text('Continuer avec Apple'), findsNothing);
      expect(find.text('Continuer avec Google'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
