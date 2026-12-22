import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Les couleurs lues par la [_Sonde] posée dans [arbre].
Future<TablCouleurs> _couleurs(WidgetTester tester, Widget arbre) async {
  _Sonde.lues = null;
  await tester.pumpWidget(MaterialApp(theme: TablTheme.charte(), home: arbre));
  await tester.pumpAndSettle();
  return _Sonde.lues!;
}

/// Lit les couleurs Tabl de l'endroit où elle est posée.
class _Sonde extends StatelessWidget {
  const _Sonde();

  static TablCouleurs? lues;

  @override
  Widget build(BuildContext context) {
    lues = TablCouleurs.of(context);
    return const SizedBox();
  }
}

/// Le contraste WCAG entre deux couleurs opaques.
double _contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (claire, foncee) = la > lb ? (la, lb) : (lb, la);
  return (claire + 0.05) / (foncee + 0.05);
}

void main() {
  test('le réglage Apparence choisit le jour, la nuit, ou le téléphone', () {
    expect(TablTheme.mode(Apparence.automatique), ThemeMode.system);
    expect(TablTheme.mode(Apparence.clair), ThemeMode.light);
    expect(TablTheme.mode(Apparence.sombre), ThemeMode.dark);
  });

  testWidgets('en sombre, toute l\'app prend les couleurs de la nuit', (
    tester,
  ) async {
    _Sonde.lues = null;
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        darkTheme: TablTheme.nuit(),
        themeMode: TablTheme.mode(Apparence.sombre),
        home: const _Sonde(),
      ),
    );
    expect(_Sonde.lues, TablCouleurs.nuit);
    // La même teinte que le jour : seule la matière change.
    expect(TablCouleurs.nuit.teinte, TablCouleurs.charte.teinte);
  });

  testWidgets('les couleurs sont celles de la charte ; la nuit sous un '
      'TablNuit', (tester) async {
    expect(await _couleurs(tester, const _Sonde()), TablCouleurs.charte);
    expect(
      await _couleurs(tester, const TablNuit(child: _Sonde())),
      TablCouleurs.nuit,
    );
    expect(
      await _couleurs(tester, const TablNuit(active: false, child: _Sonde())),
      TablCouleurs.charte,
    );
  });

  testWidgets('sans thème Tabl, on obtient la charte', (tester) async {
    late TablCouleurs couleurs;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            couleurs = TablCouleurs.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(couleurs, TablCouleurs.charte);
  });

  test('le papier a un fond clair et un texte foncé ; la nuit, l\'inverse', () {
    const papier = TablCouleurs(TablMatiere.papier, TablTeinte.braise);
    expect(papier.fond.computeLuminance(), greaterThan(0.5));
    expect(papier.texte.computeLuminance(), lessThan(0.1));
    expect(TablCouleurs.nuit.fond.computeLuminance(), lessThan(0.1));
    expect(TablCouleurs.nuit.texte.computeLuminance(), greaterThan(0.5));
  });

  // Changer la charte (TablCharte) ne doit jamais rendre un texte illisible :
  // chaque accent, sur chaque fond, garde un contraste suffisant.
  for (final (nomMatiere, matiere) in [
    ('nuit', TablMatiere.nuit),
    ('papier', TablMatiere.papier),
  ]) {
    for (final (nomTeinte, teinte) in [
      ('braise', TablTeinte.braise),
      ('sauge', TablTeinte.sauge),
      ('bleu', TablTeinte.bleu),
      ('mono', TablTeinte.mono),
    ]) {
      test('$nomMatiere · $nomTeinte : textes et boutons lisibles', () {
        final c = TablCouleurs(matiere, teinte);
        const minimum = 4.5;
        expect(_contraste(c.texte, c.fond), greaterThan(minimum));
        expect(_contraste(c.texteDetail, c.fond), greaterThan(minimum));
        expect(_contraste(c.accentTexte, c.fond), greaterThan(minimum));
        expect(_contraste(c.surAccent, c.accent), greaterThan(minimum));
        expect(_contraste(c.surTexte, c.texte), greaterThan(minimum));
      });
    }
  }
}
