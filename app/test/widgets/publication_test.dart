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
  List<ApercuCommentaire> commentaires = const [],
  String? legende,
  VoidCallback? onCommenter,
  VoidCallback? onOuvrirLieu,
  VoidCallback? onVoirSurLaCarte,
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
          onVoirSurLaCarte: onVoirSurLaCarte,
          choixReactions: _choix,
          reactionParDefaut: '😍',
          legende: legende,
          onReagir: (_) {},
          onCommenter: onCommenter ?? () {},
          onOuvrirLieu: onOuvrirLieu ?? () {},
          onEnregistrer: onEnregistrer ?? () {},
          onOptions: onOptions,
          onVoirRecette: onVoirRecette,
          emojiEmotion: emoji,
          visite: visite,
          titreNotes: 'Notes de martin',
          lignesNote: lignesNote,
          commentaires: commentaires,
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

  testWidgets('une photo touchée s\'ouvre en grand, sur celle qu\'on '
      'regardait, avec les autres du moment', (tester) async {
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
                autresPhotosUrls: const ['https://exemple.com/2.jpg'],
                restaurantNom: 'Le Comptoir',
                ville: 'Paris',
                choixReactions: _choix,
                reactionParDefaut: '😍',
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
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1200);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // La photo est plus haute que l'écran du test : on la touche en haut,
    // sous la pilule de l'auteur.
    expect(find.bySemanticsLabel('Voir la photo en grand'), findsWidgets);
    await tester.tapAt(
      tester.getTopLeft(find.byType(PageView)) + const Offset(200, 260),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final visionneuse = tester.widget<TablVisionneuseZoom>(
      find.byType(TablVisionneuseZoom),
    );
    expect(visionneuse.nombre, 2);
    expect(visionneuse.depart, 1);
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
                ville: 'Paris',
                choixReactions: _choix,
                reactionParDefaut: '😍',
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

    // Le dégradé posé sur la photo ne doit pas retenir le doigt. Les
    // photos n'arrivent jamais ici : leur attente scintille sans fin, on
    // laisse le défilement se poser sans attendre qu'elle cesse.
    final photo = find.byType(PageView);
    Future<void> glisser() async {
      await tester.fling(photo, const Offset(-300, 0), 1200);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await glisser();
    expect(page(), 1);
    await glisser();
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
              ville: 'Châtelain',
              choixReactions: _choix,
              reactionParDefaut: '😍',
              emojisReactions: const ['😋', '😍', '🔥'],
              compteReactions: '12',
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

    testWidgets('le cœur et le nombre ; un toucher aime, l\'appui long '
        'ouvre le choix', (tester) async {
      final touches = <String>[];
      await tester.pumpWidget(publication(onReagir: touches.add));
      expect(find.text('12'), findsOneWidget);
      // Les émojis de tous ne se voient plus : VoiceOver les lit.
      expect(find.text('🔥'), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel("J'aime")).value,
        '😋 😍 🔥 12',
      );

      await tester.ensureVisible(find.byType(TablReactionsPublication));
      await tester.tap(find.byType(TablReactionsPublication));
      await tester.pumpAndSettle();
      expect(touches, ['😍']);
      expect(find.bySemanticsLabel('Réagir avec 🔥'), findsNothing);

      await tester.longPress(find.byType(TablReactionsPublication));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Réagir avec 🔥'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Réagir avec 🔥'));
      await tester.pumpAndSettle();
      expect(touches, ['😍', '🔥']);
      expect(find.bySemanticsLabel('Réagir avec 🔥'), findsNothing);
    });

    testWidgets('toucher à côté referme le choix sans réagir', (tester) async {
      final touches = <String>[];
      await tester.pumpWidget(
        publication(onReagir: touches.add, maReaction: '😍'),
      );
      await tester.ensureVisible(find.byType(TablReactionsPublication));
      expect(find.bySemanticsLabel('Votre réaction : 😍'), findsOneWidget);
      await tester.longPress(find.byType(TablReactionsPublication));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Retirer 😍'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Retirer 😍'), findsNothing);
      expect(touches, isEmpty);
    });
  });

  group('les commentaires', () {
    testWidgets('aucun : la bulle seule, pas de texte', (tester) async {
      await tester.pumpWidget(_publication(ContextePublication.feed));
      expect(find.byTooltip('Commenter'), findsOneWidget);
      expect(find.textContaining('commentaire'), findsNothing);
    });

    testWidgets('les derniers, en entier, sans têtes ni « voir » ; en '
        'toucher un les ouvre tous, son cœur s\'aime sur place', (
      tester,
    ) async {
      var ouverts = 0;
      var aimes = 0;
      var profils = 0;
      const long =
          'On cale une date en décembre ? Je réserve le comptoir, il '
          'paraît que la salle est bien moins drôle, et on finit par la '
          'crostata.';
      await tester.pumpWidget(
        _publication(
          ContextePublication.feed,
          onCommenter: () => ouverts++,
          commentaires: [
            (
              pseudo: 'Léa',
              texte: 'Trop bon',
              jaiAime: true,
              onAimer: () {},
              onTapAuteur: () => profils++,
            ),
            (
              pseudo: 'Tom',
              texte: long,
              jaiAime: false,
              onAimer: () => aimes++,
              onTapAuteur: null,
            ),
          ],
        ),
      );
      final dernier = find.textContaining(long, findRichText: true);
      expect(dernier, findsOneWidget);
      expect(
        find.textContaining('Trop bon', findRichText: true),
        findsOneWidget,
      );
      // Jamais coupé.
      expect(tester.widget<RichText>(dernier).maxLines, isNull);
      // Pas de têtes : seule celle de l'auteur, sur la photo.
      expect(find.byType(TablAvatar), findsOneWidget);
      expect(find.textContaining('Voir'), findsNothing);
      // Le plus ancien d'abord.
      expect(
        tester
            .getCenter(find.textContaining('Trop bon', findRichText: true))
            .dy,
        lessThan(tester.getCenter(dernier).dy),
      );

      await tester.ensureVisible(dernier);
      await tester.tap(dernier);
      expect(ouverts, 1);
      expect(
        find.bySemanticsLabel('Ne plus aimer le commentaire de Léa'),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel('Aimer le commentaire de Tom'));
      expect(aimes, 1);
      expect(ouverts, 1);
      // Son pseudo : son profil, pas les commentaires.
      await tester.tapOnText(find.textRange.ofSubstring('Léa'));
      expect(profils, 1);
      expect(ouverts, 1);
    });
  });

  testWidgets('le nom en capitales ouvre le lieu ; la ville, la carte', (
    tester,
  ) async {
    var lieu = 0;
    var carte = 0;
    await tester.pumpWidget(
      _publication(
        ContextePublication.feed,
        onOuvrirLieu: () => lieu++,
        onVoirSurLaCarte: () => carte++,
      ),
    );
    expect(find.text('LE COMPTOIR'), findsOneWidget);
    expect(find.bySemanticsLabel('Le Comptoir'), findsOneWidget);
    await tester.ensureVisible(find.text('Paris'));
    await tester.tap(find.text('LE COMPTOIR'));
    await tester.tap(find.text('Paris'));
    expect((lieu, carte), (1, 1));
    // Le signet en haut à droite, à la hauteur du nom.
    expect(
      tester.getCenter(find.byTooltip('Enregistrer')).dx,
      greaterThan(tester.getCenter(find.text('LE COMPTOIR')).dx),
    );
    expect(
      tester.getCenter(find.byTooltip('Enregistrer')).dy,
      lessThan(tester.getCenter(find.byTooltip('Commenter')).dy),
    );
  });

  testWidgets(
    'les personnes taguées : leurs têtes en bas à gauche de la photo, '
    'trois puis « +2 »',
    (tester) async {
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
                ville: 'Paris',
                choixReactions: _choix,
                reactionParDefaut: '😍',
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
      // Pas de phrase : trois têtes, puis « +2 ».
      expect(find.text('avec Léa, Hugo et 3 autres'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(TablBullesPersonnes),
          matching: find.byType(TablAvatar),
        ),
        findsNWidgets(3),
      );
      expect(find.text('+2'), findsOneWidget);
      final groupe = find.bySemanticsLabel('avec Léa, Hugo et 3 autres');
      expect(groupe, findsOneWidget);
      // En bas à gauche de la photo, juste au-dessus de l'étiquette.
      final publication = tester.getRect(find.byType(TablPublication));
      final nom = tester.getRect(find.text('LE COMPTOIR'));
      final tetes = tester.getRect(groupe);
      expect(tetes.left, lessThan(publication.left + 40));
      expect(tetes.bottom, lessThan(nom.top));
      expect(tetes.bottom, greaterThan(nom.top - 100));
      await tester.ensureVisible(find.text('+2'));
      await tester.pump();
      await tester.tap(find.text('+2'));
      expect(ouvertes, 1);
    },
  );

  testWidgets('le cœur et la bulle devant le mot (maquette I) ; sans mot, '
      'seuls à gauche ; sans rien, sans nombres', (tester) async {
    var commentaires = 0;
    Widget publication({String? jaime, String? commentes, String? mot}) =>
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
                legende: mot,
                choixReactions: _choix,
                reactionParDefaut: '😍',
                emojisReactions: jaime == null ? const [] : const ['🔥'],
                compteReactions: jaime,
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
    // Le nombre se touche avec la bulle : il ouvre les commentaires.
    await tester.ensureVisible(find.text('6'));
    await tester.tap(find.text('6'));
    expect(commentaires, 1);
    // Le cœur puis la bulle, sur une ligne, seuls à gauche.
    var douze = tester.getCenter(find.text('12'));
    var six = tester.getCenter(find.text('6'));
    expect(douze.dy, moreOrLessEquals(six.dy, epsilon: 2));
    expect(douze.dx, lessThan(six.dx));
    expect(six.dx, lessThan(tester.getCenter(find.byType(Scaffold)).dx));

    // Avec un mot : devant sa première ligne, sous le restaurant.
    await tester.pumpWidget(
      publication(jaime: '12', commentes: '6', mot: 'Une belle soirée.'),
    );
    final mot = find.textContaining('Une belle soirée.', findRichText: true);
    douze = tester.getCenter(find.text('12'));
    six = tester.getCenter(find.text('6'));
    expect(douze.dy, moreOrLessEquals(tester.getCenter(mot).dy, epsilon: 4));
    expect(douze.dx, lessThan(six.dx));
    expect(six.dx, lessThan(tester.getTopLeft(mot).dx));
    expect(tester.getCenter(find.text('LE COMPTOIR')).dy, lessThan(douze.dy));

    await tester.pumpWidget(publication());
    expect(find.text('12'), findsNothing);
    expect(find.text('0'), findsNothing);
    expect(find.bySemanticsLabel("J'aime"), findsOneWidget);
    expect(find.byTooltip('Commenter'), findsOneWidget);
  });

  testWidgets('le mot, comme le premier commentaire : le pseudo en gras '
      'devant, sans guillemets', (tester) async {
    await tester.pumpWidget(
      _publication(
        ContextePublication.feed,
        legende: 'Onze petites assiettes.',
      ),
    );
    expect(
      find.textContaining('martin Onze petites assiettes.', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('«', findRichText: true), findsNothing);
    expect(find.textContaining('plus', findRichText: true), findsNothing);
  });

  testWidgets('un long mot : coupé à deux lignes par « … plus », le toucher '
      'le montre en entier', (tester) async {
    const mot =
        'Les tagliatelle valaient le détour à elles seules. On a fini par '
        'la crostata, encore tiède, et on est restés jusqu’à la fermeture '
        'à parler de la prochaine fois.';
    await tester.pumpWidget(
      _publication(ContextePublication.feed, legende: mot),
    );
    final coupe = find.textContaining('…\u00A0plus', findRichText: true);
    expect(coupe, findsOneWidget);
    expect(find.textContaining('fermeture', findRichText: true), findsNothing);

    await tester.ensureVisible(coupe);
    await tester.tap(coupe);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('prochaine fois.', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('…\u00A0plus', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('le cœur (maquette F) : seul tant que personne n\'a réagi ; '
      'un toucher aime, l\'appui long ouvre le choix, et mon émoji prend '
      'sa place', (tester) async {
    final choisis = <String>[];
    Widget bouton(String? mien, {String? compte}) => MaterialApp(
      theme: TablTheme.charte(),
      home: Scaffold(
        body: Center(
          child: TablReactionsPublication(
            maReaction: mien,
            choix: const ['😋', '😍', '🔥'],
            parDefaut: '😍',
            emojis: compte == null ? const [] : const ['😍', '🔥'],
            compte: compte,
            onChoisir: choisis.add,
          ),
        ),
      ),
    );
    await tester.pumpWidget(bouton(null));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel("J'aime"), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    expect(find.text('😍'), findsNothing);

    // Un toucher : l'émoji par défaut, sans choix.
    await tester.tap(find.byType(TablReactionsPublication));
    await tester.pumpAndSettle();
    expect(choisis, ['😍']);
    expect(find.text('🔥'), findsNothing);

    // L'appui long : les trois.
    await tester.longPress(find.byType(TablReactionsPublication));
    await tester.pumpAndSettle();
    expect(find.text('🔥'), findsOneWidget);
    await tester.tap(find.text('🔥'));
    await tester.pumpAndSettle();
    expect(choisis, ['😍', '🔥']);

    // Réagi : mon émoji à la place du cœur, puis le nombre.
    await tester.pumpWidget(bouton('🔥', compte: '6'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Votre réaction : 🔥'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border_rounded), findsNothing);
    expect(find.text('🔥'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(
      tester.getCenter(find.text('🔥')).dx,
      lessThan(tester.getCenter(find.text('6')).dx),
    );

    // Retoucher le mien le rend à l'écran, qui le retire.
    await tester.tap(find.byType(TablReactionsPublication));
    await tester.pumpAndSettle();
    expect(choisis.last, '🔥');
  });

  testWidgets('une photo : son halo derrière elle, et en attendant qu\'elle '
      'arrive, le papier', (tester) async {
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
                restaurantNom: 'Le Comptoir',
                choixReactions: _choix,
                reactionParDefaut: '😍',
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
    // La photo, et sa copie toute petite pour le halo.
    final images = tester.widgetList<TablImageReseau>(
      find.byType(TablImageReseau),
    );
    expect(images, hasLength(2));
    expect(images.where((i) => i.largeurMax != null), hasLength(1));
    // La photo attend sur le papier ; le halo, sur rien.
    expect([
      for (final i in images) i.attente.runtimeType,
    ], unorderedEquals([TablAttentePhoto, SizedBox]));
  });
}
