import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets/widgets.dart';

void main() {
  Future<TextEditingController> ecrire(
    WidgetTester tester,
    Widget Function(TextEditingController) champ,
    String texte,
  ) async {
    final controleur = TextEditingController();
    addTearDown(controleur.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.nuit(),
        home: Scaffold(body: champ(controleur)),
      ),
    );
    await tester.enterText(find.byType(TextField), texte);
    return controleur;
  }

  testWidgets('un champ borné arrête la saisie à sa limite', (tester) async {
    final controleur = await ecrire(
      tester,
      (c) => TablChampTexte(libelle: 'Nom', controleur: c, longueurMax: 5),
      'Le Comptoir',
    );
    expect(controleur.text, 'Le Co');
  });

  testWidgets('sans limite, tout passe', (tester) async {
    final controleur = await ecrire(
      tester,
      (c) => TablChampTexte(libelle: 'Nom', controleur: c, longueurMax: null),
      'Le Comptoir',
    );
    expect(controleur.text, 'Le Comptoir');
  });

  testWidgets('le champ d\'une feuille de création aussi', (tester) async {
    final controleur = await ecrire(
      tester,
      (c) => TablRechercheCreation(
        controleur: c,
        indication: 'Nom du restaurant',
        onChanged: (_) {},
        longueurMax: 3,
      ),
      'Bibo',
    );
    expect(controleur.text, 'Bib');
  });

  testWidgets('un emoji compte pour un, même composé', (tester) async {
    final controleur = await ecrire(
      tester,
      (c) => TablChampTexte(libelle: 'Emoji', controleur: c, longueurMax: 1),
      '👨‍👩‍👧‍👦☀️',
    );
    expect(controleur.text, '👨‍👩‍👧‍👦');
  });
}
