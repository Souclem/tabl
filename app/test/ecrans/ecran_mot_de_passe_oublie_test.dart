import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'package:app/ecrans/ecran_connexion.dart';
import 'package:app/ecrans/ecran_mot_de_passe_oublie.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

class _FauxAuth extends AuthServiceSimule {
  final envois = <String>[];
  ({String email, String code, String motDePasse})? changement;
  ErreurAuth? refus;

  @override
  Future<void> envoyerCodeMotDePasse(String email) async => envois.add(email);

  @override
  Future<Utilisateur> changerMotDePasseAvecCode({
    required String email,
    required String code,
    required String nouveauMotDePasse,
  }) async {
    changement = (email: email, code: code, motDePasse: nouveauMotDePasse);
    if (refus case final e?) throw e;
    return Utilisateur(id: 'moi', email: email, pseudo: 'moi');
  }
}

void main() {
  Future<_FauxAuth> ouvrir(WidgetTester tester) async {
    final auth = _FauxAuth();
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(auth: auth),
        child: MaterialApp(home: const EcranConnexion()),
      ),
    );
    return auth;
  }

  Future<void> versLeCode(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).first, 'lea@exemple.be');
    await tester.tap(find.text('Mot de passe oublié ?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recevoir un code'));
    await tester.pumpAndSettle();
  }

  testWidgets("l'adresse tapée à la connexion suit, et le code part", (
    tester,
  ) async {
    final auth = await ouvrir(tester);
    await versLeCode(tester);

    expect(find.byType(EcranMotDePasseOublie), findsOneWidget);
    expect(auth.envois, ['lea@exemple.be']);
    expect(
      find.text(
        "Si un compte existe avec lea@exemple.be, un code vient d'y être "
        'envoyé.',
      ),
      findsOneWidget,
    );
  });

  testWidgets("un code mal formé ne part pas", (tester) async {
    final auth = await ouvrir(tester);
    await versLeCode(tester);

    await tester.enterText(find.byType(TextField).at(0), '12ab');
    await tester.enterText(find.byType(TextField).at(1), 'nouveau-secret');
    await tester.tap(find.text('Changer le mot de passe'));
    await tester.pump();

    expect(auth.changement, isNull);
    expect(find.textContaining("Ce code n'a pas"), findsOneWidget);
  });

  testWidgets('un code refusé le dit et laisse réessayer', (tester) async {
    final auth = await ouvrir(tester)
      ..refus = const ErreurAuth('Ce code est faux ou a expiré.');
    await versLeCode(tester);

    await tester.enterText(find.byType(TextField).at(0), '123 456');
    await tester.enterText(find.byType(TextField).at(1), 'nouveau-secret');
    await tester.tap(find.text('Changer le mot de passe'));
    await tester.pump();

    expect(auth.changement, (
      email: 'lea@exemple.be',
      code: '123456',
      motDePasse: 'nouveau-secret',
    ));
    expect(find.text('Ce code est faux ou a expiré.'), findsOneWidget);
    expect(find.byType(EcranMotDePasseOublie), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets("« Changer d'adresse e-mail » revient à l'adresse", (
    tester,
  ) async {
    await ouvrir(tester);
    await versLeCode(tester);

    await tester.ensureVisible(find.text("Changer d'adresse e-mail"));
    await tester.tap(find.text("Changer d'adresse e-mail"));
    await tester.pumpAndSettle();

    expect(find.text('Recevoir un code'), findsOneWidget);
  });
}
