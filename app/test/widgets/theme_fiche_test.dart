import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _enveloppe(ThemeData theme, Widget enfant) => MaterialApp(
  theme: theme,
  home: Scaffold(body: SingleChildScrollView(child: enfant)),
);

void main() {
  group('les badges, dans les coins du menu, ne cachent rien', () {
    Widget badge(String haut) => TablBadgeFiche(
      haut: haut,
      grand: '1',
      bas: 'VOS ABONNEMENTS',
      libelle: haut,
      onPresse: () {},
    );

    Future<void> menu(WidgetTester tester, {required String genre}) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _enveloppe(
          TablTheme.charte(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TablMenuFiche(
              nom: 'Le Comptoir des Récollets',
              genre: genre,
              badgeGauche: badge('MIEUX NOTÉ'),
              badgeDroite: badge('ON Y REVIENT'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    void horsDesBadges(WidgetTester tester, Finder texte) {
      final zone = tester.getRect(texte);
      for (final b in find.byType(TablBadgeFiche).evaluate()) {
        final r = tester.getRect(find.byWidget(b.widget));
        expect(zone.overlaps(r), isFalse, reason: '$texte sous un badge');
      }
    }

    testWidgets('une cuisine et une ville longues passent entre eux', (
      tester,
    ) async {
      await menu(tester, genre: 'Cuisine japonaise · Louvain-la-Neuve');
      horsDesBadges(tester, find.text('CUISINE JAPONAISE · LOUVAIN-LA-NEUVE'));
      horsDesBadges(tester, find.text('Le Comptoir des Récollets'));
    });

    testWidgets('sans cuisine ni ville, le nom passe dessous', (tester) async {
      await menu(tester, genre: '');
      horsDesBadges(tester, find.text('Le Comptoir des Récollets'));
    });
  });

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
                          quand: 'juin 26',
                        ),
                        (
                          pseudo: 'Tom',
                          photoUrl: null,
                          note: '5',
                          quand: 'nov. 26',
                        ),
                      ],
                      tendance: 'En forme',
                    ),
                  ],
                ),
              ),
              const TablClassementFiche(
                roi: (
                  pseudo: 'Léa',
                  photoUrl: null,
                  detail: 'depuis 2024',
                  fois: 8,
                ),
                rangs: [
                  (
                    id: 'lea',
                    pseudo: 'Léa',
                    photoUrl: null,
                    fois: 8,
                    moi: false,
                    premier: true,
                    place: '65e · Top 1 %',
                  ),
                  (
                    id: null,
                    pseudo: 'Vous',
                    photoUrl: null,
                    fois: 3,
                    moi: true,
                    premier: false,
                    place: '313e · Top 5 %',
                  ),
                ],
                maPlace: (
                  rang: '313e',
                  sur: 'sur 48 210 personnes',
                  top: 'Top 5 %',
                ),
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
