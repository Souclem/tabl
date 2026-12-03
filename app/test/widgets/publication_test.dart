import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets/widgets.dart';

const _choix = ['😋', '😍', '🔥'];

Widget _publication(
  ContextePublication contexte, {
  VoidCallback? onOptions,
  VoidCallback? onEnregistrer,
  VoidCallback? onVoirRecette,
  String? emoji,
  String? visite,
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
          sousTitre: 'Paris',
          choixReactions: _choix,
          onReagir: (_) {},
          onCommenter: () {},
          onOuvrirLieu: () {},
          onEnregistrer: onEnregistrer ?? () {},
          onOptions: onOptions,
          onVoirRecette: onVoirRecette,
          emojiEmotion: emoji,
          visite: visite,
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
    var enregistrements = 0;
    await tester.pumpWidget(
      _publication(
        ContextePublication.feed,
        onEnregistrer: () => enregistrements++,
      ),
    );

    expect(find.text('martin'), findsOneWidget);
    expect(find.text('20 août'), findsOneWidget);
    expect(find.byTooltip('Options'), findsNothing);
    await tester.ensureVisible(find.byTooltip('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Enregistrer'));
    expect(enregistrements, 1);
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

  testWidgets('Son profil : l\'auteur comme dans le Feed, pas '
      'd\'« Enregistrer », le menu d\'options', (tester) async {
    var options = 0;
    await tester.pumpWidget(
      _publication(ContextePublication.profilPerso, onOptions: () => options++),
    );

    expect(find.text('martin'), findsOneWidget);
    expect(find.text('20 août'), findsOneWidget);
    expect(find.byTooltip('Enregistrer'), findsNothing);
    expect(find.byTooltip('Commenter'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Options'));
    await tester.tap(find.byTooltip('Options'));
    expect(options, 1);
  });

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
                sousTitre: 'Paris',
                choixReactions: _choix,
                onReagir: (_) {},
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

  group('le ressenti', () {
    testWidgets('pas d\'emoji (très ancien moment) : rien en haut à droite', (
      tester,
    ) async {
      await tester.pumpWidget(_publication(ContextePublication.feed));
      expect(find.byType(TablSceauRessenti), findsNothing);
    });

    testWidgets('aucune étoile donnée : l\'emoji et la visite, sans signe '
        'ni détail', (tester) async {
      await tester.pumpWidget(
        _publication(ContextePublication.feed, emoji: '😍', visite: '1ʳᵉ fois'),
      );
      expect(find.bySemanticsLabel('Ressenti 😍, 1ʳᵉ fois'), findsOneWidget);
      // Plus de note étoilée.
      expect(find.byIcon(Icons.star_rounded), findsNothing);
      expect(find.byIcon(Icons.sort_rounded), findsNothing);
      await tester.tap(find.byType(TablSceauRessenti));
      await tester.pumpAndSettle();
      expect(find.byType(TablDetailNote), findsNothing);
    });

    testWidgets('le toucher montre les notes, le retoucher les cache', (
      tester,
    ) async {
      await tester.pumpWidget(
        _publication(
          ContextePublication.feed,
          emoji: '😍',
          visite: '2ᵉ fois',
          lignesNote: const [
            (libelle: 'La cuisine', etoiles: 5, note: '5'),
            (libelle: 'Service', etoiles: 3, note: '3'),
          ],
        ),
      );
      expect(find.text('😍'), findsOneWidget);
      expect(find.text('2ᵉ fois'), findsOneWidget);
      expect(find.byIcon(Icons.sort_rounded), findsOneWidget);

      double opaciteDetail() => tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.byType(TablDetailNote),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
      expect(opaciteDetail(), 0);

      await tester.tap(find.byType(TablSceauRessenti));
      await tester.pumpAndSettle();
      expect(opaciteDetail(), 1);
      expect(find.text('Notes de martin'), findsOneWidget);
      expect(find.text('La cuisine'), findsOneWidget);

      await tester.tap(find.byType(TablSceauRessenti));
      await tester.pumpAndSettle();
      expect(opaciteDetail(), 0);
    });

    testWidgets('hors restaurant : l\'emoji sans visite', (tester) async {
      await tester.pumpWidget(
        _publication(
          ContextePublication.feed,
          emoji: '🙂',
          lignesNote: const [(libelle: 'Ambiance', etoiles: 4, note: '4')],
        ),
      );
      expect(find.bySemanticsLabel('Ressenti 🙂'), findsOneWidget);
    });
  });

  group('les réactions', () {
    Widget publication({
      required ValueChanged<String> onReagir,
      String? maReaction,
    }) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(top: 300),
            child: TablPublication(
              contexte: ContextePublication.feed,
              auteurPseudo: 'martin',
              dateLisible: 'nov. 2026',
              photoUrl: null,
              restaurantNom: 'Kumo',
              sousTitre: 'Châtelain · Japonais',
              choixReactions: _choix,
              emojisReactions: const ['😋', '😍', '🔥'],
              resumeReactions: '12',
              maReaction: maReaction,
              onReagir: onReagir,
              onCommenter: () {},
              onOuvrirLieu: () {},
              onEnregistrer: () {},
            ),
          ),
        ),
      ),
    );

    testWidgets('les émojis les plus donnés et leur nombre ; le bouton '
        'ouvre le choix', (tester) async {
      final touches = <String>[];
      await tester.pumpWidget(publication(onReagir: touches.add));
      expect(find.text('12'), findsOneWidget);
      expect(find.text('🔥'), findsOneWidget);
      expect(find.bySemanticsLabel('Réagir avec 🔥'), findsNothing);

      await tester.ensureVisible(find.byType(TablReactionsPublication));
      await tester.tap(find.byType(TablReactionsPublication));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Réagir avec 🔥'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Réagir avec 🔥'));
      await tester.pumpAndSettle();
      expect(touches, ['🔥']);
      expect(find.bySemanticsLabel('Réagir avec 🔥'), findsNothing);
    });

    testWidgets('toucher à côté referme le choix sans réagir', (tester) async {
      final touches = <String>[];
      await tester.pumpWidget(
        publication(onReagir: touches.add, maReaction: '😍'),
      );
      await tester.ensureVisible(find.byType(TablReactionsPublication));
      expect(find.bySemanticsLabel('Votre réaction : 😍'), findsOneWidget);
      await tester.tap(find.byType(TablReactionsPublication));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Retirer 😍'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Retirer 😍'), findsNothing);
      expect(touches, isEmpty);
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
                sousTitre: 'Paris',
                choixReactions: _choix,
                onReagir: (_) {},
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
      // Comme la maquette : le dernier commentaire, puis le lien.
      expect(
        tester.getCenter(apercu).dy,
        lessThan(tester.getCenter(find.text('Voir les 6 commentaires')).dy),
      );

      await tester.ensureVisible(apercu);
      await tester.tap(apercu);
      await tester.tap(find.text('Voir les 6 commentaires'));
      expect(ouverts, 2);
    });
  });

  testWidgets('les personnes taguées : leur nombre en haut de la bulle', (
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
              dateLisible: 'nov. 2026',
              photoUrl: null,
              restaurantNom: 'Le Comptoir',
              sousTitre: 'Paris',
              choixReactions: _choix,
              presents: [
                for (final n in ['Léa', 'Hugo', 'Sarah', 'Tom', 'Inès'])
                  BullePersonne(pseudo: n),
              ],
              libellePresents: 'avec Léa, Hugo et 3 autres',
              onVoirPresents: () => ouvertes++,
              onReagir: (_) {},
              onCommenter: () {},
              onOuvrirLieu: () {},
              onEnregistrer: () {},
            ),
          ),
        ),
      ),
    );
    // Discrètes : pas de phrase dans la bulle, leur nombre.
    expect(find.text('avec Léa, Hugo et 3 autres'), findsNothing);
    expect(find.text('5'), findsOneWidget);
    expect(find.bySemanticsLabel('avec Léa, Hugo et 3 autres'), findsOneWidget);
    // À droite du nom du lieu, sur sa ligne.
    expect(
      tester.getCenter(find.text('5')).dx,
      greaterThan(tester.getCenter(find.text('Le Comptoir')).dx),
    );
    await tester.ensureVisible(find.text('5'));
    await tester.tap(find.text('5'));
    expect(ouvertes, 1);
  });

  testWidgets('les réactions dans leur ligne, les commentaires après la '
      'bulle ; sans rien, les icônes seules', (tester) async {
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
            sousTitre: 'Paris',
            choixReactions: _choix,
            resumeReactions: jaime,
            compteCommentaires: commentes,
            onReagir: (_) {},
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
    // Plus de phrase « Vous et 1 autre avez réagi ».
    expect(find.byType(TablLigneReactions), findsNothing);
    // Le nombre se touche avec la bulle : il ouvre les commentaires.
    await tester.ensureVisible(find.text('6'));
    await tester.tap(find.text('6'));
    expect(commentaires, 1);
    // Comme Facebook : les réactions dans leur ligne, au-dessus des gestes.
    expect(
      tester.getCenter(find.text('12')).dy,
      lessThan(tester.getCenter(find.text('6')).dy),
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
              sousTitre: 'Paris',
              choixReactions: _choix,
              legende: 'Onze petites assiettes.',
              onReagir: (_) {},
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

  testWidgets('le bouton : l\'icône « réagir », puis mon émoji seul, '
      'jamais mêlé à ceux des autres', (tester) async {
    Widget bouton(String? mien) => MaterialApp(
      theme: TablTheme.charte(),
      home: Scaffold(
        body: Center(
          child: TablReactionsPublication(
            maReaction: mien,
            choix: const ['😋', '😍', '🔥'],
            onChoisir: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpWidget(bouton(null));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.add_reaction_outlined), findsOneWidget);
    expect(find.bySemanticsLabel('Réagir'), findsOneWidget);

    await tester.pumpWidget(bouton('🔥'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.add_reaction_outlined), findsNothing);
    expect(find.text('🔥'), findsOneWidget);
    expect(find.text('😍'), findsNothing);
    expect(find.bySemanticsLabel('Votre réaction : 🔥'), findsOneWidget);
  });

  testWidgets('la ligne des réactions : les plus donnés, puis « Vous et 4 '
      'autres »', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: const Scaffold(
          body: Center(
            child: TablResumeReactions(
              emojis: ['🔥', '😍', '😂'],
              texte: 'Vous et 4 autres',
            ),
          ),
        ),
      ),
    );
    for (final e in ['🔥', '😍', '😂', 'Vous et 4 autres']) {
      expect(find.text(e), findsOneWidget);
    }
    // Le plus donné à gauche.
    expect(
      tester.getCenter(find.text('🔥')).dx,
      lessThan(tester.getCenter(find.text('😍')).dx),
    );
  });
}
