import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/ecrans/ecran_connexion.dart';
import 'package:app/ecrans/ecran_onboarding.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/main.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/navigation/langue_de_l_app.dart';
import 'services/services_simules.dart';

class _FauxAuthService extends AuthServiceSimule {
  _FauxAuthService({this._utilisateurConnecte});

  final Utilisateur? _utilisateurConnecte;

  @override
  Future<Utilisateur?> utilisateurConnecte() async => _utilisateurConnecte;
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
  // La langue du téléphone, jusque dans ce que Flutter écrit lui-même ;
  // une langue que Tabl ne parle pas encore : l'anglais.
  for (final (telephone, langue, copier, bienvenue) in [
    (const Locale('fr', 'BE'), const Locale('fr'), 'Copier', 'Bienvenue'),
    (const Locale('en', 'US'), const Locale('en'), 'Copy', 'Welcome'),
    (const Locale('nl', 'BE'), const Locale('nl'), 'Kopiëren', 'Welkom'),
    (const Locale('de', 'DE'), const Locale('de'), 'Kopieren', 'Willkommen'),
    (const Locale('es', 'ES'), const Locale('es'), 'Copiar', '¡Hola!'),
    (const Locale('it', 'IT'), const Locale('it'), 'Copia', 'Ciao!'),
    (const Locale('pt', 'PT'), const Locale('pt'), 'Copiar', 'Olá!'),
    (const Locale('sv', 'SE'), const Locale('en'), 'Copy', 'Welcome'),
  ]) {
    testWidgets('un téléphone en $telephone : Tabl en $langue', (tester) async {
      tester.platformDispatcher.localesTestValue = [telephone];
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        TablApp(
          services: ServicesSimules(
            auth: _FauxAuthService(),
            abonnements: _FauxAbonnementService(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final contexte = tester.element(find.byType(EcranOnboarding));
      expect(Localizations.localeOf(contexte), langue);
      // Le menu de la sélection de texte, les boutons des feuilles…
      expect(MaterialLocalizations.of(contexte).copyButtonLabel, copier);
      // Et les textes de Tabl (lib/l10n).
      expect(find.text(bienvenue), findsOneWidget);
    });
  }

  testWidgets('le réglage Langue : toute l\'app repart dans la langue choisie, '
      'puis dans celle du téléphone', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final langue = LangueChoisie(null);
    await tester.pumpWidget(
      TablApp(
        services: ServicesSimules(
          auth: _FauxAuthService(),
          abonnements: _FauxAbonnementService(),
        ),
        langue: langue,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bienvenue'), findsOneWidget);
    final ecran = find.byType(EcranOnboarding);

    TablLangue.choisir(tester.element(ecran), const Locale('de'));
    await tester.pumpAndSettle();
    expect(langue.value, const Locale('de'));
    expect(find.text('Willkommen'), findsOneWidget);
    expect(find.text('Bienvenue'), findsNothing);
    expect(
      MaterialLocalizations.of(tester.element(ecran)).copyButtonLabel,
      'Kopieren',
    );

    // Le téléphone change : la langue choisie reste.
    tester.platformDispatcher.localesTestValue = const [Locale('nl', 'BE')];
    await tester.pumpAndSettle();
    expect(find.text('Willkommen'), findsOneWidget);

    TablLangue.choisir(tester.element(ecran), null);
    await tester.pumpAndSettle();
    expect(find.text('Welkom'), findsOneWidget);
  });

  testWidgets('la langue du téléphone change pendant que l\'app tourne : '
      'elle la suit', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      TablApp(
        services: ServicesSimules(
          auth: _FauxAuthService(),
          abonnements: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bienvenue'), findsOneWidget);

    tester.platformDispatcher.localesTestValue = const [Locale('es')];
    await tester.pumpAndSettle();
    expect(find.text('¡Hola!'), findsOneWidget);
    expect(find.text('Bienvenue'), findsNothing);
  });

  testWidgets('le réglage Apparence change toute l\'app, tout de suite', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final apparence = ValueNotifier(Apparence.clair);
    await tester.pumpWidget(
      TablApp(
        services: ServicesSimules(
          auth: _FauxAuthService(),
          abonnements: _FauxAbonnementService(),
        ),
        apparence: apparence,
      ),
    );
    await tester.pumpAndSettle();
    final ecran = find.byType(EcranOnboarding);
    expect(ecran, findsOneWidget);
    expect(TablCouleurs.of(tester.element(ecran)), TablCouleurs.charte);

    // Comme le réglage du profil : depuis un écran.
    TablApparence.choisir(tester.element(ecran), Apparence.sombre);
    await tester.pumpAndSettle();
    expect(TablCouleurs.of(tester.element(ecran)), TablCouleurs.nuit);

    TablApparence.choisir(tester.element(ecran), Apparence.clair);
    await tester.pumpAndSettle();
    expect(TablCouleurs.of(tester.element(ecran)), TablCouleurs.charte);
  });

  testWidgets('avec un autre premier écran (la démo remplie), le même '
      'réglage Apparence', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final apparence = ValueNotifier(Apparence.automatique);
    await tester.pumpWidget(
      TablApp(
        services: ServicesSimules(
          auth: _FauxAuthService(),
          abonnements: _FauxAbonnementService(),
        ),
        apparence: apparence,
        accueil: const Scaffold(body: Text('Démo')),
      ),
    );
    await tester.pumpAndSettle();
    final ecran = find.text('Démo');
    expect(ecran, findsOneWidget);
    expect(find.byType(EcranOnboarding), findsNothing);

    TablApparence.choisir(tester.element(ecran), Apparence.sombre);
    await tester.pumpAndSettle();
    expect(apparence.value, Apparence.sombre);
    expect(TablCouleurs.of(tester.element(ecran)), TablCouleurs.nuit);
  });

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
