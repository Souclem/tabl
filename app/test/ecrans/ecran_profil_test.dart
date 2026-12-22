import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_image_mock/network_image_mock.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/ecran_accueil.dart';
import 'package:app/ecrans/ecran_aide.dart';
import 'package:app/ecrans/ecran_comptes_bloques.dart';
import 'package:app/ecrans/ecran_import_souvenirs.dart';
import 'package:app/ecrans/ecran_profil.dart';
import 'package:app/l10n/textes.dart';
import 'package:app/navigation/langue_de_l_app.dart';
import '../services/services_simules.dart';

/// Ce que le Profil lit et écrit, retenu pour les vérifications ; le
/// reste vient de la base simulée.
class _FauxSouvenirService extends SouvenirServiceSimule {
  _FauxSouvenirService(this.mesSouvenirs);

  final List<SouvenirFeed> mesSouvenirs;
  final List<String> auteursDemandes = [];

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async {
    auteursDemandes.add(auteurId);
    return mesSouvenirs;
  }

  /// Tous ses repas, pour la couverture et les Restaurants : ceux des
  /// moments, par défaut.
  List<VisiteProfil>? visites;

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async =>
      visites ??
      [
        for (final s in mesSouvenirs)
          VisiteProfil(
            restaurantId: 'r-${s.restaurantNom}',
            nom: s.restaurantNom,
            ville: s.ville,
            categories: const [],
            dateVisite: s.dateVisite,
            lieuPersonnel: false,
          ),
      ];

  final List<String> supprimes = [];

  @override
  Future<void> supprimer(String souvenirId) async {
    supprimes.add(souvenirId);
    mesSouvenirs.removeWhere((s) => s.id == souvenirId);
  }

  /// Les commentaires de chaque moment, par identifiant de moment.
  final Map<String, List<Commentaire>> commentairesParMoment = {};

  @override
  Future<List<Commentaire>> commentaires(String souvenirId) async =>
      List.of(commentairesParMoment[souvenirId] ?? const <Commentaire>[]);

  @override
  Future<void> commenter(
    String souvenirId,
    String texte, {
    String? parentId,
  }) async {
    commentairesParMoment
        .putIfAbsent(souvenirId, () => [])
        .add(
          Commentaire(
            id: 'c-$texte',
            texte: texte,
            creeLe: DateTime.now(),
            auteurPseudo: 'moi',
            estLeMien: true,
          ),
        );
  }

  @override
  Future<void> supprimerCommentaire(String commentaireId) async {
    for (final liste in commentairesParMoment.values) {
      liste.removeWhere((c) => c.id == commentaireId);
    }
  }
}

class _FauxAbonnementService extends AbonnementServiceSimule {
  final List<bool> reglagesPrive = [];

  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async => (
    abonnes: [
      for (var i = 0; i < 12; i++)
        ProfilPublic(id: 'a$i', pseudo: 'a$i', statut: StatutAbonnement.aucun),
    ],
    abonnements: [
      for (var i = 0; i < 7; i++)
        ProfilPublic(id: 's$i', pseudo: 's$i', statut: StatutAbonnement.abonne),
    ],
  );

  @override
  Future<CompteursProfil> compteurs(String profilId) async =>
      (moments: 3, abonnes: 12, abonnements: 7);

  @override
  Future<bool> monProfilEstPrive() async => true;

  StyleCouverture style = StyleCouverture.parDefaut;
  final List<StyleCouverture> stylesChoisis = [];

  @override
  Future<StyleCouverture> styleCouverture(String profilId) async => style;

  @override
  Future<void> definirStyleCouverture(StyleCouverture choisi) async =>
      stylesChoisis.add(choisi);

  @override
  Future<void> definirProfilPrive(bool prive) async => reglagesPrive.add(prive);

  @override
  Future<Set<String>> mesAbonnesIds() async => {'sarah-id'};

  @override
  Future<List<ProfilPublic>> mesRelations() async => const [
    ProfilPublic(
      id: 'sarah-id',
      pseudo: 'sarah',
      statut: StatutAbonnement.abonne,
    ),
  ];
}

/// Les listes créées, retenues ; aucune au départ.
class _FauxListeService extends ListeServiceSimule {
  final List<ListeRestaurants> creees = [];

  @override
  Future<List<ListeRestaurants>> listesDe(String auteurId) async =>
      List.of(creees);

  @override
  Future<ListeRestaurants> creer({
    required String nom,
    String? description,
    required bool publique,
    required List<RestaurantDeListe> restaurants,
  }) async {
    final liste = await super.creer(
      nom: nom,
      description: description,
      publique: publique,
      restaurants: restaurants,
    );
    creees.add(liste);
    return liste;
  }

  @override
  Future<void> modifier(ListeRestaurants liste) async {
    final i = creees.indexWhere((l) => l.id == liste.id);
    if (i >= 0) creees[i] = liste;
  }
}

class _FauxTableService extends TableServiceSimule {
  @override
  Future<Map<String, Set<String>>> membresActifsParTable(
    List<String> tableIds,
  ) async => {};
}

class _FauxAuthService extends AuthServiceSimule {
  _FauxAuthService({this.suppressionEchoue = false});

  final bool suppressionEchoue;
  int suppressions = 0;

  @override
  Future<void> supprimerCompte() async {
    suppressions++;
    if (suppressionEchoue) throw Exception('réseau');
  }
}

const _moi = Utilisateur(id: 'moi', email: 'clem@tabl.app', pseudo: 'clem');

SouvenirFeed _monSouvenir(
  String id,
  String restaurant, {
  DateTime? date,
  Emotion? emotion,
  List<String> autresPhotos = const [],
}) {
  return SouvenirFeed(
    id: id,
    photoUrl: null,
    autresPhotosUrls: autresPhotos,
    legende: 'Très bon.',
    restaurantNom: restaurant,
    ville: 'Bruxelles',
    moment: 'soir',
    dateVisite: date ?? DateTime(2026, 10, 3),
    auteurPseudo: 'clem',
    nombreReactions: 0,
    nombreCommentaires: 0,
    estAMoi: true,
    emotion: emotion,
  );
}

Future<_FauxSouvenirService> _ouvrirProfil(
  WidgetTester tester,
  List<SouvenirFeed> souvenirs, {
  _FauxAbonnementService? abonnementService,
  RetourService? retourService,
  _FauxAuthService? authService,
  ValueNotifier<Apparence>? apparence,
  LangueChoisie? langue,
  ListeService? listeService,
  List<VisiteProfil>? visites,
  VoidCallback? onMaCarte,
}) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final service = _FauxSouvenirService(souvenirs)..visites = visites;
  await mockNetworkImagesFor(() async {
    await tester.pumpWidget(
      TablLangue(
        reglage: langue ?? LangueChoisie(null),
        child: TablApparence(
          reglage: apparence ?? ValueNotifier(Apparence.automatique),
          child: MaterialApp(
            theme: TablTheme.nuit(),
            home: EcranProfil(
              authService: authService ?? _FauxAuthService(),
              abonnementService: abonnementService ?? _FauxAbonnementService(),
              souvenirService: service,
              utilisateur: _moi,
              tableService: _FauxTableService(),
              retourService: retourService,
              rechercheLieuService: const RechercheLieuServiceSimule(),
              positionService: const PositionServiceSimule(),
              listeService: listeService ?? _FauxListeService(),
              onMaCarte: onMaCarte,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  });
  return service;
}

/// Ouvre un onglet du profil.
Future<void> _allerA(WidgetTester tester, String onglet) async {
  await tester.ensureVisible(find.byTooltip(onglet));
  await tester.tap(find.byTooltip(onglet));
  await tester.pumpAndSettle();
}

/// Une tuile des Souvenirs, par ce qu'en lit un lecteur d'écran.
Finder _tuile(String restaurant) =>
    find.bySemanticsLabel(RegExp('^$restaurant, '));

/// Ouvre un moment des Souvenirs en touchant sa photo.
/// La publication d'un moment, dans la page ouverte depuis la grille.
Finder _publicationDe(String restaurant) => find.ancestor(
  of: find.text(restaurant.toUpperCase()),
  matching: find.byType(TablPublication),
);

/// Ce que contient la publication de [restaurant].
Finder _dans(String restaurant, Finder f) =>
    find.descendant(of: _publicationDe(restaurant), matching: f);

Future<void> _ouvrirTuile(WidgetTester tester, String restaurant) async {
  await mockNetworkImagesFor(() async {
    await tester.ensureVisible(_tuile(restaurant));
    await tester.tap(_tuile(restaurant));
    await tester.pumpAndSettle();
  });
}

/// Le « ⋯ » de la couverture, puis une de ses lignes.
Future<void> _menu(WidgetTester tester, String ligne) async {
  await tester.tap(find.byTooltip('Plus'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ligne));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('en-tête : la couverture et ses chiffres, abonnés · '
      'abonnements, restaurants · expériences', (tester) async {
    final service = await _ouvrirProfil(tester, [
      _monSouvenir('1', 'Bibo'),
      _monSouvenir('2', 'Bibo', date: DateTime(2026, 9, 2)),
      _monSouvenir('3', 'Le Comptoir'),
    ]);

    expect(service.auteursDemandes, ['moi']);
    // La couverture : le Top 3 des restaurants, en affiche.
    expect(find.text('TOP 3 RESTAURANTS'), findsOneWidget);
    expect(find.text('BIBO'), findsOneWidget);
    expect(find.text('LE COMPTOIR'), findsOneWidget);
    expect(find.text('12 abonnés', findRichText: true), findsOneWidget);
    expect(find.text('7 abonnements', findRichText: true), findsOneWidget);
    expect(find.text('restaurants'), findsOneWidget);
    expect(find.text('expériences'), findsOneWidget);
    // Plus d'adresse e-mail, ni de ville, ni de bio.
    expect(find.text('clem@tabl.app'), findsNothing);
  });

  testWidgets('la couverture glisse de page en page', (tester) async {
    await _ouvrirProfil(tester, [_monSouvenir('1', 'Bibo')]);

    await tester.drag(find.text('TOP 3 RESTAURANTS'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('TOP 3 VILLES'), findsOneWidget);
    expect(find.text('BRUXELLES'), findsOneWidget);
  });

  testWidgets('« ⋯ » → « Personnaliser ma couverture » : le style choisi '
      's\'enregistre', (tester) async {
    final abonnements = _FauxAbonnementService();
    await _ouvrirProfil(tester, [
      _monSouvenir('1', 'Bibo'),
    ], abonnementService: abonnements);

    await _menu(tester, 'Personnaliser ma couverture');
    expect(find.text('Ma couverture'), findsOneWidget);
    await tester.tap(find.text('Noire, craie jaune'));
    await tester.pumpAndSettle();
    // Le choix s'applique tout de suite ; la feuille reste ouverte.
    expect(find.text('Active'), findsOneWidget);
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    expect(abonnements.stylesChoisis, [StyleCouverture.ardoiseNoire]);
    // L'ardoise écrit les noms à la craie, sans capitales.
    expect(find.text('Bibo'), findsWidgets);
    expect(find.text('BIBO'), findsNothing);
  });

  testWidgets('« Ma carte » ouvre la Constellation', (tester) async {
    var ouvertures = 0;
    await _ouvrirProfil(tester, [], onMaCarte: () => ouvertures++);

    await tester.tap(find.byTooltip('Ma carte'));
    expect(ouvertures, 1);
  });

  testWidgets('aucun restaurant : les places du Top 3 attendent, et '
      'l\'invitation ouvre l\'import de ses repas d\'avant ; le menu reste '
      'derrière « Ajouter un souvenir »', (tester) async {
    await _ouvrirProfil(tester, []);

    await tester.tap(find.text('+ Ajouter ma première adresse'));
    await tester.pumpAndSettle();
    expect(find.byType(EcranImportSouvenirs), findsOneWidget);
    Navigator.of(tester.element(find.byType(EcranImportSouvenirs))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Ajouter un souvenir'));
    await tester.pumpAndSettle();
    expect(find.text('Comment retrouver vos souvenirs ?'), findsOneWidget);
  });

  testWidgets('une tuile à plusieurs photos porte son signe ; plus de '
      'cœur', (tester) async {
    await _ouvrirProfil(tester, [
      _monSouvenir('1', 'Bibo', autresPhotos: ['a', 'b']),
      _monSouvenir('2', 'Le Comptoir', emotion: Emotion.inoubliable),
    ]);

    expect(find.byType(TablSignePlusieursPhotos), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(TablAlbumMoments),
        matching: find.byIcon(Icons.favorite_rounded),
      ),
      findsNothing,
    );
  });

  testWidgets('les photos de l’album sont des rectangles debout, comme '
      'dans le Fil, trois par rangée', (tester) async {
    await _ouvrirProfil(tester, [
      _monSouvenir('1', 'Bibo'),
      _monSouvenir('2', 'Le Comptoir'),
    ]);

    final bibo = tester.getRect(_tuile('Bibo'));
    final comptoir = tester.getRect(_tuile('Le Comptoir'));
    expect(
      bibo.height / bibo.width,
      moreOrLessEquals(TablPublication.proportionPhoto, epsilon: 0.01),
    );
    expect(comptoir.top, bibo.top);
    // Le profil vit dans sa colonne (TablColonne) : la vue des tests est
    // plus large qu'un téléphone.
    final ecran = math.min(
      tester.view.physicalSize.width / tester.view.devicePixelRatio,
      TablTokens.largeurColonne,
    );
    expect(bibo.width, moreOrLessEquals((ecran - 4) / 3, epsilon: 0.5));
  });

  testWidgets('Souvenirs : toutes les photos dans un seul album, sans '
      'coupure entre les mois ; toucher une photo ouvre ses moments comme '
      'dans le Feed, sur celle-là, les plus récents au-dessus', (tester) async {
    final semantique = tester.ensureSemantics();
    await _ouvrirProfil(tester, [
      _monSouvenir('1', 'Bibo'),
      _monSouvenir('2', 'Le Comptoir', date: DateTime(2026, 9, 12)),
    ]);

    expect(find.byType(TablAlbumMoments), findsOneWidget);
    expect(find.text('Octobre'), findsNothing);
    expect(_tuile('Bibo'), findsOneWidget);
    expect(_tuile('Le Comptoir'), findsOneWidget);

    await _ouvrirTuile(tester, 'Le Comptoir');
    expect(find.byType(TablAlbumMoments), findsNothing);
    final comptoir = _publicationDe('Le Comptoir');
    expect(comptoir, findsOneWidget);
    // Elle ouvre la page, en haut ; Bibo, plus récent, est au-dessus.
    expect(tester.getTopLeft(comptoir).dy, lessThan(150));
    expect(
      find.descendant(
        of: comptoir,
        matching: find.textContaining('Très bon.', findRichText: true),
      ),
      findsOneWidget,
    );
    // Son propre moment : pas d'« Enregistrer », mais le menu « ⋯ ».
    expect(
      find.descendant(of: comptoir, matching: find.byTooltip('Enregistrer')),
      findsNothing,
    );
    expect(
      find.descendant(of: comptoir, matching: find.byTooltip('Options')),
      findsOneWidget,
    );

    await mockNetworkImagesFor(() async {
      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, 700),
      );
      await tester.pumpAndSettle();
    });
    expect(
      tester.getTopLeft(_publicationDe('Bibo')).dy,
      lessThan(tester.getTopLeft(_publicationDe('Le Comptoir')).dy),
    );
    semantique.dispose();
  });

  testWidgets('la date de l’album ne reste pas sur un onglet sans album', (
    tester,
  ) async {
    await _ouvrirProfil(tester, [
      for (var i = 0; i < 40; i++)
        _monSouvenir('$i', 'Resto $i', date: DateTime(2026, 11 - i ~/ 4, 2)),
    ]);
    String? periode() =>
        tester.widget<TablVoilePeriode>(find.byType(TablVoilePeriode)).periode;

    await mockNetworkImagesFor(() async {
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -1600),
      );
      await tester.pumpAndSettle();
    });
    expect(periode(), isNotNull);

    await mockNetworkImagesFor(() => _allerA(tester, 'Tags'));
    expect(periode(), isNull);
  });

  testWidgets('les moments ouverts : on revient au profil en glissant vers '
      'la droite, de n\'importe où, ou par la flèche', (tester) async {
    final semantique = tester.ensureSemantics();
    await _ouvrirProfil(tester, [_monSouvenir('1', 'Bibo')]);

    await _ouvrirTuile(tester, 'Bibo');
    expect(_publicationDe('Bibo'), findsOneWidget);
    // Un petit bout de chemin, lâché lentement : la page reste.
    await tester.timedDragFrom(
      const Offset(200, 500),
      const Offset(60, 0),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(_publicationDe('Bibo'), findsOneWidget);

    // Un coup de doigt vif, du milieu de l'écran (pas seulement du bord).
    await mockNetworkImagesFor(() async {
      await tester.flingFrom(
        const Offset(400, 500),
        const Offset(250, 0),
        1500,
      );
      await tester.pumpAndSettle();
    });
    expect(_publicationDe('Bibo'), findsNothing);
    expect(find.byType(TablAlbumMoments), findsOneWidget);

    // Lentement, mais au-delà de la moitié de l'écran.
    await _ouvrirTuile(tester, 'Bibo');
    await mockNetworkImagesFor(() async {
      await tester.timedDragFrom(
        const Offset(300, 500),
        const Offset(600, 0),
        const Duration(milliseconds: 1500),
      );
      await tester.pumpAndSettle();
    });
    expect(_publicationDe('Bibo'), findsNothing);

    await _ouvrirTuile(tester, 'Bibo');
    await mockNetworkImagesFor(() async {
      await tester.tap(find.byType(TablBoutonRetour));
      await tester.pumpAndSettle();
    });
    expect(_publicationDe('Bibo'), findsNothing);
    semantique.dispose();
  });

  testWidgets('"⋯" d\'un moment → "Supprimer", après confirmation '
      'seulement', (tester) async {
    final semantique = tester.ensureSemantics();
    final service = await _ouvrirProfil(tester, [
      _monSouvenir('1', 'Bibo'),
      _monSouvenir('2', 'Le Comptoir'),
    ]);
    await _ouvrirTuile(tester, 'Le Comptoir');

    await mockNetworkImagesFor(() async {
      await tester.tap(_dans('Le Comptoir', find.byTooltip('Options')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer ce moment ?'), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(service.supprimes, isEmpty);

      await tester.tap(_dans('Le Comptoir', find.byTooltip('Options')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer').last);
      await tester.pumpAndSettle();
    });

    expect(service.supprimes, ['2']);
    // Les moments ouverts se sont refermés, la grille ne le montre plus.
    expect(find.byTooltip('Options'), findsNothing);
    expect(find.text('Moment supprimé.'), findsOneWidget);
    expect(_tuile('Le Comptoir'), findsNothing);
    expect(_tuile('Bibo'), findsOneWidget);
    semantique.dispose();
  });

  testWidgets('Restaurants : cherchés, triés, et une ligne s\'ouvre', (
    tester,
  ) async {
    await _ouvrirProfil(
      tester,
      [_monSouvenir('1', 'Bibo')],
      visites: [
        for (final (nom, ville, jour) in [
          ('Bibo', 'Liège', 3),
          ('Bibo', 'Liège', 9),
          ('Àlto', 'Namur', 20),
        ])
          VisiteProfil(
            restaurantId: 'r-$nom',
            nom: nom,
            ville: ville,
            categories: const [],
            dateVisite: DateTime(2026, 10, jour),
            lieuPersonnel: false,
          ),
      ],
    );
    await _allerA(tester, 'Restaurants');

    expect(find.text('Tous les restaurants'), findsOneWidget);
    expect(find.text('Liège · 2 visites'), findsOneWidget);
    expect(find.text('Namur · 1 visite'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'alto');
    await tester.pumpAndSettle();
    expect(find.text('Liège · 2 visites'), findsNothing);
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun restaurant ne correspond.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liège · 2 visites'));
    await tester.pumpAndSettle();
    expect(find.text('Dernière visite le 9 octobre'), findsOneWidget);
    expect(find.text('Voir le restaurant'), findsOneWidget);
  });

  testWidgets('Listes : créer une liste (son nom, privée par défaut), elle '
      's’ouvre vide, et ses restaurants s’ajoutent par « + » ; les listes par '
      'ville', (tester) async {
    final listes = _FauxListeService();
    await _ouvrirProfil(tester, [
      _monSouvenir('1', 'Bibo'),
      _monSouvenir('2', 'Le Comptoir'),
    ], listeService: listes);
    await _allerA(tester, 'Listes');

    expect(find.text('Mes listes'), findsOneWidget);
    // Que des villes : le titre du bloc, sans interrupteur.
    expect(find.text('Par ville'), findsOneWidget);
    expect(find.text('Bruxelles'), findsOneWidget);

    await tester.ensureVisible(find.text('Nouvelle liste'));
    await tester.tap(find.text('Nouvelle liste'));
    await tester.pumpAndSettle();
    // Qui la voit : deux pastilles, « Privée » choisie.
    expect(find.text('Privée'), findsOneWidget);
    expect(find.text('Publique'), findsOneWidget);
    expect(find.byType(TablPuceFiltre), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).last, 'Mes préférés');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();

    var creee = listes.creees.single;
    expect(creee.nom, 'Mes préférés');
    expect(creee.publique, isFalse);
    expect(creee.restaurants, isEmpty);
    // La liste s'ouvre, vide : privée, un cadenas (sans texte écrit).
    expect(find.bySemanticsLabel('Privée'), findsOneWidget);

    // « + » : ses restaurants, dans l'ordre où on les coche.
    await tester.tap(find.byTooltip('Ajouter des restaurants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Le Comptoir'));
    await tester.tap(find.text('Bibo'));
    await tester.pump();
    await tester.tap(find.text('Ajouter · 2'));
    await tester.pumpAndSettle();
    creee = listes.creees.single;
    expect(creee.restaurants.map((r) => r.nom), ['Le Comptoir', 'Bibo']);
    expect(find.text('2 adresses'), findsOneWidget);
    await tester.tap(find.byTooltip('Plus'));
    await tester.pumpAndSettle();
    expect(find.text('Renommer'), findsOneWidget);
    expect(find.text('Changer les photos'), findsOneWidget);
  });

  testWidgets('Réglages → « Aide et contact » ouvre le formulaire', (
    tester,
  ) async {
    await _ouvrirProfil(tester, [], retourService: RetourServiceSimule());

    await _menu(tester, 'Réglages');
    await tester.tap(find.text('Aide et contact'));
    await tester.pumpAndSettle();

    expect(find.byType(EcranAide), findsOneWidget);
    expect(find.text('Un souci, une idée ?'), findsOneWidget);
  });

  testWidgets(
    'Réglages tient sur un iPhone, jusqu\'à « Supprimer mon compte »',
    (tester) async {
      await _ouvrirProfil(tester, []);
      // La hauteur d'un iPhone 17 (874 points) : la feuille débordait de
      // 37 px avec « Comptes bloqués ». La largeur reste grande : la police
      // des tests, plus large que la vraie, ferait déborder l'en-tête.
      tester.view.physicalSize = const Size(1000, 874);
      tester.view.devicePixelRatio = 1;
      await tester.pumpAndSettle();

      await _menu(tester, 'Réglages');
      expect(tester.takeException(), isNull);
      // Visible sans faire défiler : dans l'écran.
      expect(
        tester.getRect(find.text('Supprimer mon compte')).bottom,
        lessThanOrEqualTo(874),
      );
      expect(find.text('Comptes bloqués'), findsOneWidget);
    },
  );

  testWidgets('Réglages → « Comptes bloqués » ouvre la liste', (tester) async {
    await _ouvrirProfil(tester, []);

    await _menu(tester, 'Réglages');
    await tester.tap(find.text('Comptes bloqués'));
    await tester.pumpAndSettle();

    expect(find.byType(EcranComptesBloques), findsOneWidget);
    expect(find.text('Aucun compte bloqué'), findsOneWidget);
  });

  testWidgets('Réglages → l’interrupteur Clair ⇄ Sombre, sur place ; '
      '« Comme votre téléphone » revient au téléphone', (tester) async {
    // L'écran du test est de nuit : le réglage aussi.
    final apparence = ValueNotifier(Apparence.sombre);
    await _ouvrirProfil(tester, [], apparence: apparence);

    await _menu(tester, 'Réglages');
    // Plus de second menu : l'interrupteur est dans la feuille.
    expect(find.byType(TablInterrupteurApparence), findsOneWidget);
    expect(
      tester.widget<TablPuceFiltre>(find.byType(TablPuceFiltre)).actif,
      isFalse,
    );
    await tester.tap(find.byType(TablInterrupteurApparence));
    await tester.pumpAndSettle();
    expect(apparence.value, Apparence.clair);

    await tester.tap(find.text('Comme votre téléphone'));
    await tester.pumpAndSettle();
    expect(apparence.value, Apparence.automatique);
  });

  testWidgets('Réglages → « Langue » s’ouvre sur place : chaque langue par '
      'son nom et son « Bon appétit », le choix en cours coché', (
    tester,
  ) async {
    final langue = LangueChoisie(null);
    await _ouvrirProfil(tester, [], langue: langue);

    await _menu(tester, 'Réglages');
    await tester.tap(find.text('Langue'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    for (final l in languesDeTabl) {
      expect(find.text(nomDeLangue(l)), findsOneWidget);
    }
    expect(find.text('Guten Appetit'), findsOneWidget);
    expect(find.text('Eet smakelijk'), findsOneWidget);

    await tester.tap(find.text('Nederlands'));
    await tester.pumpAndSettle();
    expect(langue.value, const Locale('nl'));

    // « Comme votre téléphone » (la ligne de la langue, sous la puce de
    // l'apparence) revient au téléphone.
    await tester.ensureVisible(find.text('Comme votre téléphone').last);
    await tester.tap(find.text('Comme votre téléphone').last);
    await tester.pumpAndSettle();
    expect(langue.value, isNull);
  });

  testWidgets('Réglages : passer le profil en public demande confirmation', (
    tester,
  ) async {
    final abonnements = _FauxAbonnementService();
    await _ouvrirProfil(tester, [], abonnementService: abonnements);

    await _menu(tester, 'Réglages');
    await tester.tap(find.text('Profil privé'));
    await tester.pumpAndSettle();
    expect(find.text('Rendre votre profil public ?'), findsOneWidget);

    await tester.tap(find.text('Rendre public'));
    await tester.pumpAndSettle();

    expect(abonnements.reglagesPrive, [false]);
    expect(
      find.textContaining('Tous les utilisateurs de Tabl peuvent voir'),
      findsOneWidget,
    );
  });

  testWidgets('Réglages → « Supprimer mon compte », après confirmation '
      'seulement, puis retour à l\'accueil', (tester) async {
    final auth = _FauxAuthService();
    await _ouvrirProfil(tester, [], authService: auth);

    await _menu(tester, 'Réglages');
    await tester.tap(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer votre compte ?'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(auth.suppressions, 0);

    await _menu(tester, 'Réglages');
    await tester.tap(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(auth.suppressions, 1);
    expect(find.byType(EcranProfil), findsNothing);
    expect(find.byType(EcranAccueil), findsOneWidget);
    expect(find.text('Votre compte a été supprimé.'), findsOneWidget);
  });

  testWidgets('« Supprimer mon compte » qui échoue : on reste, et on le dit', (
    tester,
  ) async {
    final auth = _FauxAuthService(suppressionEchoue: true);
    await _ouvrirProfil(tester, [], authService: auth);

    await _menu(tester, 'Réglages');
    await tester.tap(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(auth.suppressions, 1);
    expect(find.text('Supprimer votre compte ?'), findsNothing);
    expect(find.byType(EcranProfil), findsOneWidget);
    expect(find.text(messageErreurGenerique), findsOneWidget);
  });

  testWidgets('« + Souvenir » en haut à droite de la page du profil, à '
      'côté de la photo ; plus en tête des souvenirs', (tester) async {
    await _ouvrirProfil(tester, [_monSouvenir('1', 'Bibo')]);

    final bouton = find.bySemanticsLabel('Ajouter un souvenir');
    expect(bouton, findsOneWidget);
    expect(find.byType(TablPiluleAjoutSouvenir), findsOneWidget);
    final zone = tester.getRect(bouton);
    final largeur =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    // Calé à droite de la colonne du profil (TablColonne), dans la page
    // (sous la couverture), au-dessus du prénom : à côté de la photo.
    expect(
      zone.right,
      closeTo(
        largeur - TablColonne.marge(largeur) - TablTokens.margeEcran,
        0.5,
      ),
    );
    final nom = tester.getRect(find.text(_moi.pseudo).first);
    expect(zone.bottom, lessThan(nom.top + 4));
    final photo = tester.getRect(find.byType(TablAvatar).first);
    expect(zone.left, greaterThan(photo.right));
    expect(zone.top, greaterThan(photo.top));
    // Ni dans les onglets ni sur la grille.
    final onglets = tester.getRect(find.byType(TablOngletsIcones));
    expect(zone.bottom, lessThan(onglets.top));

    await tester.tap(bouton);
    await tester.pumpAndSettle();
    expect(find.text('Comment retrouver vos souvenirs ?'), findsOneWidget);
  });

  testWidgets('« + Souvenir » s\'efface avec les chiffres quand la page '
      'défile', (tester) async {
    await _ouvrirProfil(tester, [
      for (var i = 0; i < 30; i++) _monSouvenir('$i', 'Bibo $i'),
    ]);
    double opacite() => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.byType(TablPiluleAjoutSouvenir),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    expect(opacite(), 1);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    expect(opacite(), 0);
  });
}
