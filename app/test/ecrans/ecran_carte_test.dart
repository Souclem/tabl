import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/ecran_carte.dart';
import 'package:app/ecrans/feuille_restaurant.dart';

/// Faux service : applique quelques filtres comme le ferait la base, et
/// garde les recherches reçues pour vérifier que l'écran recharge.
class _FauxCarteService implements CarteService {
  _FauxCarteService(this.lieux);

  final List<LieuCarte> lieux;
  final List<FiltresCarte> recherches = [];
  final List<ZoneCarte> zones = [];
  final List<ModeExplorer> modes = [];
  final List<({String id, bool envie})> envies = [];

  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) async {
    recherches.add(filtres);
    zones.add(zone);
    modes.add(mode);
    return [
      for (final l in lieux)
        if (switch (mode) {
              ModeExplorer.envies => l.estEnvie,
              ModeExplorer.maCarte => l.visiteParMoi,
              ModeExplorer.cercle => l.amis > 0,
            } &&
            (!filtres.coupsDeCoeur || l.coupsDeCoeur > 0) &&
            (filtres.personneId == null || l.amiPseudo == 'Emma'))
          l,
    ];
  }

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async => {};

  @override
  Future<LieuCarte?> lieuDuRestaurant(String restaurantId) async =>
      lieux.where((l) => l.restaurantId == restaurantId).firstOrNull;

  @override
  Future<String> idRestaurant(LieuCarte lieu) async => lieu.restaurantId!;

  @override
  Future<void> basculerEnvie(String restaurantId, {required bool envie}) async {
    envies.add((id: restaurantId, envie: envie));
  }
}

class _FauxAbonnementService implements AbonnementService {
  @override
  Future<List<SuggestionAmi>> suggestions() async => const [];

  @override
  Future<void> ecarterSuggestion(String profilId) async {}

  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async => (
    abonnes: <ProfilPublic>[],
    abonnements: const [
      ProfilPublic(id: 'emma', pseudo: 'Emma', statut: StatutAbonnement.abonne),
    ],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Un restaurant où Emma est allée (à Liège, sauf [latitude] et
/// [longitude] données).
/// Le géocodage, sans réseau : « par… » trouve Paris, « rue… » une rue de
/// Liège.
class _FausseRechercheEndroit implements RechercheEndroitService {
  @override
  Future<List<EndroitTrouve>> chercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => normaliserPourRecherche(texte).startsWith('rue')
      ? const [
          EndroitTrouve(
            nom: 'Rue Saint-Gilles',
            detail: '4000 Liège, Belgique',
            zone: ZoneCarte(
              sud: 50.632,
              ouest: 5.562,
              nord: 50.648,
              est: 5.578,
            ),
          ),
        ]
      : normaliserPourRecherche(texte).startsWith('par')
      ? const [
          EndroitTrouve(
            nom: 'Paris',
            detail: 'Île-de-France, France',
            zone: ZoneCarte(sud: 48.81, ouest: 2.22, nord: 48.91, est: 2.47),
          ),
          EndroitTrouve(
            nom: 'Parme',
            detail: 'Émilie-Romagne, Italie',
            zone: ZoneCarte(sud: 44.77, ouest: 10.29, nord: 44.83, est: 10.36),
          ),
        ]
      : const [];
}

LieuCarte _lieu(
  String nom, {
  bool coupDeCoeur = false,
  bool envie = false,
  int revenants = 0,
  int amis = 1,
  DateTime? derniere,
  String ville = 'Liège',
  double latitude = 50.64,
  double longitude = 5.57,
}) => LieuCarte(
  restaurantId: nom,
  nom: nom,
  ville: ville,
  latitude: latitude,
  longitude: longitude,
  categories: const ['Brasserie'],
  quartier: 'Carré',
  estEnvie: envie,
  amis: amis,
  visites: amis + revenants,
  coupsDeCoeur: coupDeCoeur ? 1 : 0,
  amiPseudo: 'Emma',
  amisQuiReviennent: revenants,
  derniereVisite: derniere ?? DateTime(2026, 9, 1),
  ressentis: [if (coupDeCoeur) '😍' else '🙂'],
  visages: [
    (pseudo: 'Emma', photoUrl: null),
    if (amis > 1) (pseudo: 'Martin', photoUrl: null),
  ],
);

class _FauxSouvenirService implements SouvenirService {
  @override
  Future<void> retirerMonNomDuLieu(String restaurantId) async {}

  @override
  Future<List<SouvenirFeed>> souvenirsDuRestaurant(String restaurantId) async =>
      const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<_FauxCarteService> _ouvrir(
  WidgetTester tester,
  List<LieuCarte> lieux, {
  ValueChanged<bool>? onImmersion,
  SouvenirService? souvenirService,
}) async {
  tester.view.physicalSize = const Size(1000, 2200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final service = _FauxCarteService(lieux);
  await tester.pumpWidget(
    MaterialApp(
      theme: TablTheme.sombre(),
      home: EcranCarte(
        carteService: service,
        abonnementService: _FauxAbonnementService(),
        rechercheEndroit: _FausseRechercheEndroit(),
        afficherCarte: false,
        onImmersion: onImmersion,
        souvenirService: souvenirService,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return service;
}

/// L'en-tête et la barre de l'Explorer se voient (et se touchent).
bool _explorerVisible(WidgetTester tester) {
  // Tous les fondus au-dessus de la barre : celui de l'Explorer (derrière
  // la Constellation) et le sien (le temps qu'on déplace la carte).
  final fondus = find.ancestor(
    of: find.byType(TablBarreExplorer),
    matching: find.byType(AnimatedOpacity),
  );
  return tester
      .widgetList<AnimatedOpacity>(fondus)
      .every((f) => f.opacity == 1);
}

/// Les noms des tuiles de la grille, dans l'ordre.
List<String> _tuiles(WidgetTester tester) => [
  for (final t in tester.widgetList<TablTuileLieu>(find.byType(TablTuileLieu)))
    t.nom,
];

Future<void> _ouvrirFiltres(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(RegExp('^Filtres')));
  await tester.pumpAndSettle();
}

/// Le bouton du bas de la feuille : « Voir 2 adresses », « Aucune
/// adresse »…
final _boutonVoir = find.descendant(
  of: find.byType(TablFeuilleCarnet),
  matching: find.byType(FilledButton),
);

Future<void> _voirLesAdresses(WidgetTester tester) async {
  await tester.ensureVisible(_boutonVoir);
  await tester.tap(_boutonVoir);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('en-tête et barre du bas : la ville, la Constellation, '
      'rechercher, filtrer, carte ou grille', (tester) async {
    await _ouvrir(tester, [_lieu('Bibo'), _lieu('Le Campus')]);

    // Trop loin pour une ville : tout le cercle.
    expect(find.text('Votre cercle'), findsOneWidget);
    expect(find.text('2 adresses connues par vos proches'), findsOneWidget);
    expect(find.bySemanticsLabel('Constellation'), findsOneWidget);
    for (final libelle in ['Rechercher', 'Filtres', 'Carte', 'Grille']) {
      expect(find.bySemanticsLabel(libelle), findsOneWidget);
    }
    // Plus de modes « Envies » ni « Le cercle » : le marque-page et les
    // filtres s'en chargent.
    expect(find.text('Envies'), findsNothing);
  });

  testWidgets('tout est chargé d\'un coup, en mode « Le cercle »', (
    tester,
  ) async {
    final service = await _ouvrir(tester, [_lieu('Bibo')]);

    // Le monde entier : les bulles de la carte comptent juste partout.
    expect(service.zones.single, same(ZoneCarte.monde));
    expect(service.modes.single, ModeExplorer.cercle);
  });

  testWidgets('la grille : des tuiles de la zone regardée, les plus '
      'récentes d\'abord', (tester) async {
    await _ouvrir(tester, [
      _lieu('Bibo', derniere: DateTime(2026, 8, 1)),
      _lieu('Le Campus', derniere: DateTime(2026, 10, 1), amis: 2),
      _lieu('Le Comptoir Paris', latitude: 48.86, longitude: 2.35),
    ]);

    // « Récents » ; la zone regardée est la Belgique au départ.
    expect(_tuiles(tester), ['Le Campus', 'Bibo']);
    final campus = tester.widget<TablTuileLieu>(
      find.byKey(const ValueKey('tuile-Le Campus')),
    );
    expect(campus.visages.map((v) => v.pseudo), ['Emma', 'Martin']);
    expect(campus.genre, GenreTuile.cercle);
  });

  testWidgets('les tris : « Ils y retournent » d\'abord ceux qui reviennent', (
    tester,
  ) async {
    await _ouvrir(tester, [
      _lieu('Bibo', derniere: DateTime(2026, 10, 1)),
      _lieu('Le Campus', revenants: 2, derniere: DateTime(2026, 1, 1)),
    ]);
    expect(_tuiles(tester).first, 'Bibo');

    // Le tri se choisit dans le menu « Trié par ».
    expect(find.text('Ils y retournent'), findsNothing);
    await tester.tap(find.text('Trié par '));
    await tester.pumpAndSettle();
    expect(find.text('Là où le plus de proches retournent'), findsOneWidget);
    await tester.tap(find.text('Ils y retournent'));
    await tester.pumpAndSettle();

    expect(find.text('Ils y retournent'), findsOneWidget);
    expect(_tuiles(tester).first, 'Le Campus');
    // Ils y retournent : la tuile est braise.
    expect(
      tester
          .widget<TablTuileLieu>(find.byKey(const ValueKey('tuile-Le Campus')))
          .genre,
      GenreTuile.retour,
    );
  });

  testWidgets('« Rechercher » : un endroit d\'abord, et l\'Explorer s\'y '
      'rend', (tester) async {
    await _ouvrir(tester, [
      _lieu('Bibo'),
      _lieu(
        'Le Comptoir Paris',
        ville: 'Paris',
        latitude: 48.86,
        longitude: 2.35,
      ),
    ]);
    expect(_tuiles(tester), ['Bibo']);

    await tester.tap(find.bySemanticsLabel('Rechercher'));
    await tester.pumpAndSettle();
    // Sans rien taper : les villes de mon cercle.
    expect(find.text('Là où votre cercle a des adresses'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'par');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    // En tête : chercher plutôt les restaurants de ce nom.
    expect(
      find.text('Chercher les restaurants dont le nom est « par »'),
      findsOneWidget,
    );
    // Ailleurs : ce que trouve le géocodage, sans redire les villes du
    // cercle.
    expect(find.text('Parme'), findsOneWidget);
    expect(find.text('Île-de-France, France'), findsNothing);

    // Paris, ville du cercle, d'abord : la grille s'y rend.
    await tester.tap(find.text('Paris').first);
    await tester.pumpAndSettle();
    expect(_tuiles(tester), ['Le Comptoir Paris']);
  });

  testWidgets('« Rechercher » : une rue où personne n\'est allé recule '
      'jusqu\'aux adresses les plus proches', (tester) async {
    await _ouvrir(tester, [
      _lieu('Bibo', latitude: 50.658, longitude: 5.57),
      _lieu('Le Comptoir Paris', latitude: 48.86, longitude: 2.35),
    ]);

    await tester.tap(find.bySemanticsLabel('Rechercher'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'rue saint-gilles');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rue Saint-Gilles'));
    await tester.pumpAndSettle();

    // Rien dans la rue même : Bibo, à 2 km, se montre ; Paris, non.
    expect(_tuiles(tester), ['Bibo']);
  });

  testWidgets('« Rechercher » : les restaurants de ce nom, sur demande', (
    tester,
  ) async {
    await _ouvrir(tester, [
      _lieu('Bibo'),
      _lieu('Le Comptoir Paris', latitude: 48.86, longitude: 2.35),
    ]);

    await tester.tap(find.bySemanticsLabel('Rechercher'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'comptoir');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Chercher les restaurants dont le nom est « comptoir »'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ailleurs'), findsOneWidget);
    expect(find.text('Le Comptoir Paris'), findsOneWidget);
    expect(find.text('Restaurants de votre cercle'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun restaurant de votre cercle ne s’appelle « zzz ».'),
      findsOneWidget,
    );
  });

  testWidgets('les filtres : une feuille, puis des puces à retirer', (
    tester,
  ) async {
    final service = await _ouvrir(tester, [
      _lieu('Le Campus', coupDeCoeur: true),
      _lieu('Bibo'),
    ]);

    await _ouvrirFiltres(tester);
    expect(find.text('Moment'), findsOneWidget);
    expect(find.text('2 adresses'), findsOneWidget);
    await tester.ensureVisible(find.text('Coups de cœur'));
    await tester.tap(find.text('Coups de cœur'));
    await tester.pumpAndSettle();
    // Le compte suit avant même d'appliquer.
    expect(find.text('Voir 1 adresse'), findsOneWidget);
    await _voirLesAdresses(tester);

    expect(service.recherches.last.coupsDeCoeur, isTrue);
    expect(find.bySemanticsLabel('Filtres, 1 actifs'), findsOneWidget);
    expect(find.text('Bibo'), findsNothing);

    // La puce retire le filtre.
    await tester.tap(find.bySemanticsLabel('Retirer le filtre Coups de cœur'));
    await tester.pumpAndSettle();
    expect(service.recherches.last.coupsDeCoeur, isFalse);
    expect(find.text('Bibo'), findsOneWidget);
  });

  testWidgets('filtre « Personnes » : la personne part à la base', (
    tester,
  ) async {
    final service = await _ouvrir(tester, [_lieu('Bibo')]);
    await _ouvrirFiltres(tester);
    await tester.tap(find.text('Un proche'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(TablRechercheProche),
        matching: find.byType(TextField),
      ),
      'em',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Emma').last);
    await tester.pumpAndSettle();
    expect(find.text('Emma'), findsWidgets);
    await _voirLesAdresses(tester);

    expect(service.recherches.last.personneId, 'emma');
    expect(find.bySemanticsLabel('Retirer le filtre Emma'), findsOneWidget);
  });

  testWidgets('aucune adresse pour ces filtres : on le dit', (tester) async {
    await _ouvrir(tester, [_lieu('Bibo')]);
    await _ouvrirFiltres(tester);
    await tester.ensureVisible(find.text('Coups de cœur'));
    await tester.tap(find.text('Coups de cœur'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune adresse'), findsWidgets);
    await _voirLesAdresses(tester);

    expect(
      find.text('Aucune adresse de vos proches ne correspond à ces filtres.'),
      findsOneWidget,
    );
  });

  testWidgets('le marque-page d\'une tuile garde l\'adresse pour plus tard', (
    tester,
  ) async {
    final service = await _ouvrir(tester, [_lieu('Bibo')]);

    await tester.tap(find.byTooltip('Garder pour plus tard'));
    await tester.pumpAndSettle();

    expect(service.envies.single.envie, isTrue);
  });

  testWidgets(
    'une tuile ouvre la fiche, posée sur l\'Explorer sans le cacher',
    (tester) async {
      await _ouvrir(tester, [
        _lieu('Bibo'),
      ], souvenirService: _FauxSouvenirService());

      await tester.tap(find.text('Bibo'));
      await tester.pumpAndSettle();

      expect(find.byType(FicheRestaurant), findsOneWidget);
      expect(find.byType(TablHerosFiche), findsOneWidget);
      final route = ModalRoute.of(
        tester.element(find.byType(FicheRestaurant)),
      )!;
      expect(route.opaque, isFalse);
      // L'Explorer reste dessiné dessous : sa carte n'est pas recréée.
      expect(find.byType(EcranCarte, skipOffstage: false), findsOneWidget);
      expect(find.byType(EcranCarte), findsOneWidget);

      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      expect(find.byType(FicheRestaurant), findsNothing);
    },
  );

  testWidgets('la Constellation, en plein écran : son ciel, son titre, et '
      'rien d\'autre que le bouton pour en sortir', (tester) async {
    final immersions = <bool>[];
    final service = await _ouvrir(tester, [
      LieuCarte(
        restaurantId: 'r1',
        nom: 'Le Comptoir',
        ville: 'Liège',
        latitude: 50.64,
        longitude: 5.57,
        visiteParMoi: true,
        mesVisites: 6,
        maPremiereVisite: DateTime(2024, 1, 1),
        maDerniereVisite: DateTime(2026, 8, 1),
      ),
      LieuCarte(
        restaurantId: 'r2',
        nom: 'Osteria Bella',
        ville: 'Milan',
        latitude: 45.46,
        longitude: 9.19,
        visiteParMoi: true,
        mesVisites: 2,
        maPremiereVisite: DateTime(2025, 7, 1),
        maDerniereVisite: DateTime(2026, 7, 1),
      ),
    ], onImmersion: immersions.add);

    await tester.tap(find.bySemanticsLabel('Constellation'));
    await tester.pumpAndSettle();
    expect(service.modes.last, ModeExplorer.maCarte);
    expect(immersions, [true]);
    expect(find.byType(TablCielConstellation), findsOneWidget);
    expect(find.text('2 tables · 8 repas · 2 villes'), findsOneWidget);
    // Plus de recherche, de filtres ni de vue à choisir : l'Explorer s'est
    // effacé derrière le ciel.
    expect(_explorerVisible(tester), isFalse);
    // Retenue pour la prochaine ouverture.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('explorer_mode'), 'maCarte');

    // Celui du ciel (celui de l'Explorer, effacé, est derrière).
    await tester.tap(find.byType(TablBoutonConstellation).last);
    await tester.pumpAndSettle();
    expect(immersions, [true, false]);
    expect(find.byType(TablCielConstellation), findsNothing);
    expect(_explorerVisible(tester), isTrue);
  });

  testWidgets('« Où cherchez-vous ? » : les villes du cercle', (tester) async {
    await _ouvrir(tester, [
      _lieu('Bibo'),
      _lieu('Le Campus'),
      _lieu(
        'Le Comptoir Paris',
        ville: 'Paris',
        latitude: 48.86,
        longitude: 2.35,
      ),
    ]);

    await tester.tap(find.bySemanticsLabel(RegExp('Changer de ville')));
    await tester.pumpAndSettle();
    expect(find.text('OÙ CHERCHEZ-VOUS ?'), findsOneWidget);
    expect(find.text('2 adresses connues par vos proches'), findsWidgets);

    await tester.tap(find.text('Paris'));
    await tester.pumpAndSettle();

    expect(find.text('Paris'), findsOneWidget);
    expect(find.text('1 adresse connue par vos proches'), findsOneWidget);
  });

  testWidgets('« Fermer » renonce : rien ne change', (tester) async {
    final service = await _ouvrir(tester, [
      _lieu('Le Campus', coupDeCoeur: true),
      _lieu('Bibo'),
    ]);
    await _ouvrirFiltres(tester);
    await tester.tap(find.text('Coups de cœur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();

    expect(find.byType(TablFeuilleCarnet), findsNothing);
    // Rien n'est appliqué : le bouton ne compte aucun filtre, et l'écran
    // n'a rechargé qu'une fois (au départ).
    expect(find.bySemanticsLabel('Filtres'), findsOneWidget);
    expect(service.recherches.where((f) => f.coupsDeCoeur), hasLength(1));
  });

  testWidgets('une seule ligne ouverte à la fois', (tester) async {
    await _ouvrir(tester, [_lieu('Bibo')]);
    await _ouvrirFiltres(tester);

    await tester.tap(find.text('Période'));
    await tester.pumpAndSettle();
    expect(find.text('3 derniers mois'), findsOneWidget);

    await tester.tap(find.text('Moment'));
    await tester.pumpAndSettle();
    expect(find.text('3 derniers mois'), findsNothing);
    expect(find.text('Déjeuner'), findsOneWidget);
  });

  testWidgets('charte « verre » : même réglé en clair, l\'Explorer est de '
      'nuit', (tester) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      TablApparence(
        reglage: ValueNotifier(Apparence.clair),
        child: MaterialApp(
          theme: TablTheme.sombre(),
          home: EcranCarte(
            carteService: _FauxCarteService([_lieu('Bibo')]),
            abonnementService: _FauxAbonnementService(),
            afficherCarte: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Color fond() =>
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor!;
    expect(fond(), PaletteExplorer.sombre.fond);

    await tester.tap(find.bySemanticsLabel('Constellation'));
    await tester.pumpAndSettle();
    expect(fond(), PaletteExplorer.sombre.fond);
  });
}
