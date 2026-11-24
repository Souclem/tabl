import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_attente_confirmation.dart';
import 'package:app/ecrans/ecran_inscription.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

class _FauxAuthService implements AuthService {
  _FauxAuthService(this.resultat);

  final ResultatInscription resultat;

  @override
  Future<Utilisateur> connexion({
    required String email,
    required String motDePasse,
  }) => throw const ErreurAuth("Confirme d'abord ton adresse e-mail.");

  @override
  Future<ResultatInscription> inscription({
    required String email,
    required String motDePasse,
    required String pseudo,
  }) async => resultat;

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
  Future<void> remplirEtSoumettre(WidgetTester tester) async {
    final champs = find.byType(TextField);
    await tester.enterText(champs.at(0), 'camille');
    await tester.enterText(champs.at(1), 'camille@exemple.com');
    await tester.enterText(champs.at(2), 'motdepasse123');
    await tester.enterText(champs.at(3), 'motdepasse123');
    await tester.pump();
    await tester.ensureVisible(find.text('Créer mon compte'));
    await tester.tap(find.text('Créer mon compte'));
    await tester.pump();
    // `pump` à durée fixe plutôt que `pumpAndSettle` : la destination
    // (EcranAttenteConfirmation) a un minuteur périodique, une animation
    // qui ne s'arrête jamais et ferait échouer `pumpAndSettle`.
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets(
    'InscriptionEnAttenteConfirmation amène sur EcranAttenteConfirmation',
    (tester) async {
      final authService = _FauxAuthService(
        const InscriptionEnAttenteConfirmation(),
      );

      await tester.pumpWidget(
        FournisseurServices(
          services: ServicesSimules(
            auth: authService,
            abonnements: _FauxAbonnementService(),
          ),
          child: MaterialApp(home: const EcranInscription()),
        ),
      );

      await remplirEtSoumettre(tester);

      expect(find.byType(EcranAttenteConfirmation), findsOneWidget);
    },
  );

  testWidgets('InscriptionReussie amène directement sur EcranPrincipal', (
    tester,
  ) async {
    final authService = _FauxAuthService(
      const InscriptionReussie(
        Utilisateur(id: '1', email: 'camille@exemple.com', pseudo: 'camille'),
      ),
    );

    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(
          auth: authService,
          abonnements: _FauxAbonnementService(),
        ),
        child: MaterialApp(home: const EcranInscription()),
      ),
    );

    await remplirEtSoumettre(tester);

    expect(find.byType(EcranPrincipal), findsOneWidget);
  });
}
