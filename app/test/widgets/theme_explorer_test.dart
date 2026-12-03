import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _enveloppe(ThemeData theme, Widget enfant) => MaterialApp(
  theme: theme,
  home: Scaffold(body: Center(child: enfant)),
);

Color? _couleurDuTexte(WidgetTester tester, String texte) =>
    tester.widget<Text>(find.text(texte)).style?.color;

void main() {
  for (final (nom, theme, couleurs) in [
    ('clair', TablTheme.charte(), TablCouleurs.charte),
    ('sombre', TablTheme.nuit(), TablCouleurs.nuit),
  ]) {
    testWidgets('l\'adresse en avant suit l\'apparence $nom', (tester) async {
      await tester.pumpWidget(
        _enveloppe(
          theme,
          TablCarteEnAvant(
            nom: 'Chez Léon',
            detail: 'Italien · 1,2 km',
            qui: '3 proches',
            note: '4,6',
            titreNote: 'Note 2026',
            envie: false,
            onProposer: () {},
            onEnvie: () {},
            onOuvrir: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      // De jour, les couleurs de sa maquette ; la nuit, celles de la charte.
      final (encre, discret) = couleurs.estSombre
          ? (couleurs.texte, couleurs.texteDetail)
          : (const Color(0xFF15120F), const Color(0xFF6E675D));
      for (final texte in ['Chez Léon', '4,6', '3 proches']) {
        expect(_couleurDuTexte(tester, texte), encre);
      }
      for (final texte in ['Italien · 1,2 km', '/5', 'Note 2026']) {
        expect(_couleurDuTexte(tester, texte), discret);
      }
    });

    testWidgets('la feuille et le menu de tri suivent l\'apparence $nom', (
      tester,
    ) async {
      await tester.pumpWidget(
        _enveloppe(
          theme,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 400,
                child: TablFeuilleCarnet(
                  lignes: const [],
                  libelleVoir: 'Voir 12 adresses',
                  compte: '12 adresses',
                  onVoir: () {},
                  onFermer: () {},
                ),
              ),
              TablMenuTri(
                options: const [
                  (libelle: 'Récents', description: 'Les plus récents'),
                ],
                choisi: 0,
                onChoisir: (_) {},
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(_couleurDuTexte(tester, 'Filtres'), couleurs.texte);
      expect(_couleurDuTexte(tester, '12 adresses'), couleurs.texteDetail);
    });
  }
}
