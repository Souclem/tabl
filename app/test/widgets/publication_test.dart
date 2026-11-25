import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets/widgets.dart';

Widget _publication(
  ContextePublication contexte, {
  VoidCallback? onOptions,
  VoidCallback? onEnregistrer,
  VoidCallback? onVoirRecette,
  String? note,
  String? couronne,
  List<LigneNoteAffichee> lignesNote = const [],
  ApercuCommentaire? commentaire,
  String? libelleCommentaires,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: TablPublication(
          contexte: contexte,
          auteurPseudo: 'martin',
          dateLisible: '20 août',
          photoUrl: null,
          restaurantNom: 'Le Comptoir',
          ville: 'Paris',
          jaiReagi: false,
          onReagir: () {},
          onCommenter: () {},
          onOuvrirLieu: () {},
          onEnregistrer: onEnregistrer ?? () {},
          onOptions: onOptions,
          onVoirRecette: onVoirRecette,
          note: note,
          couronne: couronne,
          titreNotes: 'Notes de martin',
          lignesNote: lignesNote,
          commentaire: commentaire,
          libelleCommentaires: libelleCommentaires,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Feed : auteur et "Enregistrer" visibles, pas de menu', (
    tester,
  ) async {
    await tester.pumpWidget(_publication(ContextePublication.feed));

    expect(find.text('martin'), findsOneWidget);
    expect(find.text('20 août'), findsOneWidget);
    expect(find.byTooltip('Enregistrer'), findsOneWidget);
    expect(find.byTooltip('Options'), findsNothing);
  });

  testWidgets('la pastille « Recette » seulement quand il y en a une', (
    tester,
  ) async {
    await tester.pumpWidget(_publication(ContextePublication.feed));
    expect(find.text('Recette'), findsNothing);

    var ouverte = 0;
    await tester.pumpWidget(
      _publication(ContextePublication.feed, onVoirRecette: () => ouverte++),
    );
    await tester.ensureVisible(find.bySemanticsLabel('Voir la recette'));
    await tester.tap(find.bySemanticsLabel('Voir la recette'));
    expect(ouverte, 1);
  });

  testWidgets('la recette s\'ouvre avec son lieu et son texte', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => TablRecette.ouvrir(
              context,
              lieu: 'Chez Léa',
              texte: 'Pâte, tomates, basilic.',
            ),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('La recette'), findsOneWidget);
    expect(find.text('Chez Léa'), findsOneWidget);
    expect(find.text('Pâte, tomates, basilic.'), findsOneWidget);
  });

  testWidgets('Feed, son propre moment : le menu d\'options aussi', (
    tester,
  ) async {
    var options = 0;
    await tester.pumpWidget(
      _publication(ContextePublication.feed, onOptions: () => options++),
    );

    expect(find.text('martin'), findsOneWidget);
    await tester.tap(find.byTooltip('Options'));
    expect(options, 1);
  });

  testWidgets('Profil perso : ni auteur ni "Enregistrer", menu d\'options', (
    tester,
  ) async {
    var options = 0;
    await tester.pumpWidget(
      _publication(ContextePublication.profilPerso, onOptions: () => options++),
    );

    expect(find.text('martin'), findsNothing);
    expect(find.text('20 août'), findsOneWidget);
    expect(find.byTooltip('Enregistrer'), findsNothing);
    expect(find.byTooltip('Commenter'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Options'));
    await tester.tap(find.byTooltip('Options'));
    expect(options, 1);
  });

  testWidgets(
    'Profil de quelqu\'un d\'autre : "Enregistrer" sans auteur ni menu',
    (tester) async {
      var enregistrements = 0;
      await tester.pumpWidget(
        _publication(
          ContextePublication.profilAutre,
          onEnregistrer: () => enregistrements++,
        ),
      );

      expect(find.text('martin'), findsNothing);
      expect(find.byTooltip('Options'), findsNothing);

      await tester.ensureVisible(find.byTooltip('Enregistrer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Enregistrer'));
      expect(enregistrements, 1);
    },
  );

  testWidgets('Les photos d\'un moment défilent du doigt, dans le Feed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              TablPublication(
                contexte: ContextePublication.feed,
                auteurPseudo: 'martin',
                dateLisible: '20 août',
                photoUrl: 'https://exemple.com/1.jpg',
                autresPhotosUrls: const [
                  'https://exemple.com/2.jpg',
                  'https://exemple.com/3.jpg',
                ],
                restaurantNom: 'Le Comptoir',
                ville: 'Paris',
                jaiReagi: false,
                onReagir: () {},
                onCommenter: () {},
                onOuvrirLieu: () {},
                onEnregistrer: () {},
              ),
            ],
          ),
        ),
      ),
    );
    int page() => tester
        .widget<TablIndicateurPage>(find.byType(TablIndicateurPage))
        .index;
    expect(page(), 0);
    // Les points disent qu'il y en a plusieurs ; plus de compteur « 1/3 ».
    expect(find.text('1/3'), findsNothing);

    // Le dégradé posé sur la photo ne doit pas retenir le doigt.
    final photo = find.byType(PageView);
    await tester.fling(photo, const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(page(), 1);

    await tester.fling(photo, const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(page(), 2);
  });

  group('la note', () {
    testWidgets('pas d\'emoji (très ancien moment) : pas de sceau', (
      tester,
    ) async {
      await tester.pumpWidget(_publication(ContextePublication.feed));
      expect(find.byType(TablSceauNote), findsNothing);
    });

    testWidgets('aucune étoile donnée : la note de l\'emoji, sans flèche '
        'ni détail', (tester) async {
      await tester.pumpWidget(
        _publication(
          ContextePublication.feed,
          note: '4',
          couronne: 'Découverte',
        ),
      );
      expect(find.text('4'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
      await tester.tap(find.byType(TablSceauNote));
      await tester.pumpAndSettle();
      expect(find.byType(TablDetailNote), findsNothing);
    });

    testWidgets('la note et sa couronne ; le toucher montre le détail', (
      tester,
    ) async {
      await tester.pumpWidget(
        _publication(
          ContextePublication.feed,
          note: '4',
          couronne: 'Découverte',
          lignesNote: const [
            (libelle: 'La cuisine', etoiles: 5, note: '5'),
            (libelle: 'Service', etoiles: 3, note: '3'),
          ],
        ),
      );
      expect(find.bySemanticsLabel('Note 4, Découverte'), findsOneWidget);
      // La couronne au-dessus, hors de la pilule : le sceau garde la
      // hauteur de la pilule de l'auteur.
      expect(find.text('DÉCOUVERTE'), findsOneWidget);
      expect(
        tester.getSize(find.byType(TablSceauNote)).height,
        TablSceauNote.hauteur,
      );
      expect(
        tester.getTopLeft(find.text('DÉCOUVERTE')).dy,
        lessThan(tester.getTopLeft(find.byType(TablSceauNote)).dy),
      );

      double opaciteDetail() => tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.byType(TablDetailNote),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
      expect(opaciteDetail(), 0);

      await tester.tap(find.byType(TablSceauNote));
      await tester.pumpAndSettle();
      expect(opaciteDetail(), 1);
      expect(find.text('Notes de martin'), findsOneWidget);
      expect(find.text('La cuisine'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      // Le toucher encore le referme.
      await tester.tap(find.byType(TablSceauNote));
      await tester.pumpAndSettle();
      expect(opaciteDetail(), 0);
    });

    testWidgets('hors restaurant : la note seule, sans couronne', (
      tester,
    ) async {
      await tester.pumpWidget(
        _publication(
          ContextePublication.feed,
          note: '4',
          lignesNote: const [(libelle: 'Ambiance', etoiles: 4, note: '4')],
        ),
      );
      expect(find.bySemanticsLabel('Note 4'), findsOneWidget);
      expect(find.text('DÉCOUVERTE'), findsNothing);
    });
  });

  group('les commentaires', () {
    testWidgets('aucun : rien sous les gestes', (tester) async {
      await tester.pumpWidget(_publication(ContextePublication.feed));
      expect(find.textContaining('commentaire'), findsNothing);
    });

    testWidgets('le dernier est montré ; le toucher les ouvre tous', (
      tester,
    ) async {
      var ouverts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TablPublication(
                contexte: ContextePublication.feed,
                auteurPseudo: 'martin',
                dateLisible: '20 août',
                photoUrl: null,
                restaurantNom: 'Le Comptoir',
                ville: 'Paris',
                jaiReagi: false,
                onReagir: () {},
                onCommenter: () => ouverts++,
                onOuvrirLieu: () {},
                onEnregistrer: () {},
                libelleCommentaires: 'Voir les 6 commentaires',
                commentaire: (
                  pseudo: 'Tom',
                  photoUrl: null,
                  texte: 'On cale une date en décembre ?',
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Voir les 6 commentaires'), findsOneWidget);
      final apercu = find.textContaining(
        'On cale une date',
        findRichText: true,
      );
      expect(apercu, findsOneWidget);

      await tester.ensureVisible(apercu);
      await tester.tap(apercu);
      await tester.tap(find.text('Voir les 6 commentaires'));
      expect(ouverts, 2);
    });
  });

  testWidgets('les personnes taguées : leurs têtes en bas de la photo', (
    tester,
  ) async {
    var ouvertes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TablPublication(
              contexte: ContextePublication.feed,
              auteurPseudo: 'martin',
              dateLisible: 'novembre',
              photoUrl: null,
              restaurantNom: 'Le Comptoir',
              ville: 'Paris',
              jaiReagi: false,
              presents: [
                for (final n in ['Léa', 'Hugo', 'Sarah', 'Tom', 'Inès'])
                  BullePersonne(pseudo: n),
              ],
              libellePresents: 'avec Léa, Hugo et 3 autres',
              onVoirPresents: () => ouvertes++,
              onReagir: () {},
              onCommenter: () {},
              onOuvrirLieu: () {},
              onEnregistrer: () {},
            ),
          ),
        ),
      ),
    );
    // Discrètes : pas de phrase dans la bulle, les têtes et « +2 ».
    expect(find.text('avec Léa, Hugo et 3 autres'), findsNothing);
    expect(find.text('+2'), findsOneWidget);
    expect(find.bySemanticsLabel('avec Léa, Hugo et 3 autres'), findsOneWidget);
    await tester.ensureVisible(find.text('+2'));
    await tester.tap(find.text('+2'));
    expect(ouvertes, 1);
  });

  testWidgets('les nombres de j\'aime et de commentaires suivent leurs '
      'icônes ; sans nombre, l\'icône seule', (tester) async {
    var commentaires = 0;
    Widget publication({String? jaime, String? commentes}) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TablPublication(
            contexte: ContextePublication.feed,
            auteurPseudo: 'martin',
            dateLisible: 'novembre',
            photoUrl: null,
            restaurantNom: 'Le Comptoir',
            ville: 'Paris',
            jaiReagi: false,
            compteJaime: jaime,
            compteCommentaires: commentes,
            onReagir: () {},
            onCommenter: () => commentaires++,
            onOuvrirLieu: () {},
            onEnregistrer: () {},
          ),
        ),
      ),
    );

    await tester.pumpWidget(publication(jaime: '12', commentes: '6'));
    expect(find.text('12'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    // Plus de phrase « Vous et 1 autre avez aimé ».
    expect(find.byType(TablLigneReactions), findsNothing);
    // Le nombre se touche avec la bulle : il ouvre les commentaires.
    await tester.ensureVisible(find.text('6'));
    await tester.tap(find.text('6'));
    expect(commentaires, 1);
    expect(
      tester.getCenter(find.text('12')).dx,
      lessThan(tester.getCenter(find.text('6')).dx),
    );

    await tester.pumpWidget(publication());
    expect(find.text('12'), findsNothing);
    expect(find.text('0'), findsNothing);
    expect(find.byTooltip('Commenter'), findsOneWidget);
  });

  testWidgets('le mot est seul : ni pseudo devant, ni guillemets', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TablPublication(
              contexte: ContextePublication.feed,
              auteurPseudo: 'martin',
              dateLisible: 'novembre',
              photoUrl: null,
              restaurantNom: 'Le Comptoir',
              ville: 'Paris',
              legende: 'Onze petites assiettes.',
              jaiReagi: false,
              onReagir: () {},
              onCommenter: () {},
              onOuvrirLieu: () {},
              onEnregistrer: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Onze petites assiettes.'), findsOneWidget);
    expect(find.textContaining('martin  '), findsNothing);
    expect(find.textContaining('«'), findsNothing);
  });
}
