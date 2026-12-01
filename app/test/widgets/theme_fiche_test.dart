import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _enveloppe(ThemeData theme, Widget enfant) => MaterialApp(
  theme: theme,
  home: Scaffold(body: SingleChildScrollView(child: enfant)),
);

void main() {
  for (final (nom, theme, couleurs) in [
    ('de la charte', TablTheme.charte(), TablCouleurs.charte),
    ('de la nuit', TablTheme.nuit(), TablCouleurs.nuit),
  ]) {
    testWidgets('la fiche d\'un restaurant prend les couleurs $nom', (
      tester,
    ) async {
      await tester.pumpWidget(
        _enveloppe(
          theme,
          Column(
            children: [
              TablMenuFiche(
                nom: 'Chez Léon',
                genre: 'Bistrot · Liège',
                panneau: TablPanneauNotes(
                  parties: [
                    const TablNoteMenu(
                      titre: 'Note 2026',
                      note: '4,6',
                      autre: 'Toutes années 4,3 · 20 avis',
                      categories: [
                        (libelle: 'Cuisine', note: '5,0'),
                        (libelle: 'Ambiance', note: '3,8'),
                        (libelle: 'Service', note: '4,5'),
                        (libelle: 'Lieu', note: '4,2'),
                        (libelle: 'Qualité-prix', note: '4,4'),
                      ],
                    ),
                    const TablVisitesMenu(
                      visites: [
                        (
                          pseudo: 'Léa',
                          photoUrl: null,
                          note: '4',
                          quand: 'juin',
                          derniere: false,
                        ),
                        (
                          pseudo: 'Tom',
                          photoUrl: null,
                          note: '5',
                          quand: 'il y a 9 j',
                          derniere: true,
                        ),
                      ],
                      tendance: 'En forme',
                    ),
                  ],
                ),
              ),
              const TablClassementFiche(
                rangs: [
                  (
                    id: 'lea',
                    rang: '1',
                    pseudo: 'Léa',
                    photoUrl: null,
                    detail: 'depuis 2024',
                    fois: 8,
                    moi: false,
                    premier: true,
                  ),
                  (
                    id: null,
                    rang: '2',
                    pseudo: 'Vous',
                    photoUrl: null,
                    detail: 'la dernière le 13 novembre',
                    fois: 3,
                    moi: true,
                    premier: false,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final titre = tester.widget<Text>(find.text('Chez Léon'));
      expect(titre.style?.color, couleurs.texte);
      final autre = tester.widget<Text>(
        find.text('Toutes années 4,3 · 20 avis'),
      );
      expect(autre.style?.color, couleurs.texteDetail);
      // Les cinq catégories tiennent sur la largeur, libellés entiers.
      for (final libelle in ['Cuisine', 'Qualité-prix']) {
        expect(find.text(libelle), findsOneWidget);
      }
      expect(find.text('BISTROT · LIÈGE'), findsOneWidget);
      expect(find.text('En forme'), findsOneWidget);
    });
  }
}
