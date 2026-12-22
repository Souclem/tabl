import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/ecran_carte.dart';
import 'package:app/ecrans/ecran_profil_autre.dart';
import 'package:app/ecrans/feuille_restaurant.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

/// Faux service : applique quelques filtres comme le ferait la base, et
/// garde les recherches reçues pour vérifier que l'écran recharge.
class _FauxCarteService extends CarteServiceSimule {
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
              ModeExplorer.mesAdresses ||
              ModeExplorer.maCarte => l.visiteParMoi,
              ModeExplorer.cercle => l.amis > 0,
            } &&
            (!filtres.coupsDeCoeur || l.coupsDeCoeur > 0) &&
            (filtres.personnesIds.isEmpty || l.amiPseudo == 'Emma'))
          l,
    ];
  }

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

class _FauxAbonnementService extends AbonnementServiceSimule {
  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async => (
    abonnes: <ProfilPublic>[],
    abonnements: const [
      ProfilPublic(id: 'emma', pseudo: 'Emma', statut: StatutAbonnement.abonne),
    ],
  );
}

/// Garde ce qu'on propose.
class _FicheQuiPropose extends FicheRestaurantServiceSimule {
  final propositions = <(String, String)>[];

  @override
  Future<void> proposer(
    String restaurantId, {
    required List<String> a,
    required QuandProposition quand,
  }) async => propositions.add((restaurantId, a.join(',')));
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
  idsVisages: ['emma', if (amis > 1) 'martin'],
);

Future<_FauxCarteService> _ouvrir(
  WidgetTester tester,
  List<LieuCarte> lieux, {
  ValueChanged<bool>? onImmersion,
  SouvenirService? souvenirService,
  FiltresCarte filtres = FiltresCarte.aucun,
  ProfilPublic? personneFiltree,
  FicheRestaurantService? fiche,
}) async {
  tester.view.physicalSize = const Size(1000, 2200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final service = _FauxCarteService(lieux);
  await tester.pumpWidget(
    MaterialApp(
      theme: TablTheme.nuit(),
      builder: fiche == null
          ? null
          : (context, enfant) => FournisseurServices(
              services: ServicesSimules(ficheRestaurant: fiche),
              child: enfant!,
            ),
      home: EcranCarte(
        carteService: service,
        abonnementService: _FauxAbonnementService(),
        rechercheEndroit: _FausseRechercheEndroit(),
        afficherCarte: false,
        onImmersion: onImmersion,
        souvenirService: souvenirService,
        filtresInitiaux: filtres,
        personneFiltree: personneFiltree,
        estOnglet: personneFiltree == null,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return service;
}

/// La barre du haut de l'Explorer se voit.
bool _explorerVisible(WidgetTester tester) =>
    find.byType(TablBarreHautExplorer).evaluate().isNotEmpty;

/// L'adresse en avant, en tête de la liste.
String? _enAvant(WidgetTester tester) => tester
    .widgetList<TablCarteEnAvant>(find.byType(TablCarteEnAvant))
    .firstOrNull
    ?.nom;

/// Les noms des tuiles, sous l'adresse en avant, dans l'ordre (même celles
/// que la liste entrouverte cache encore).
List<String> _tuiles(WidgetTester tester) => [
  for (final t in tester.widgetList<TablTuileLieu>(
    find.byType(TablTuileLieu, skipOffstage: false),
  ))
    t.nom,
];

/// Toute la liste : l'adresse en avant, puis les tuiles.
List<String> _liste(WidgetTester tester) => [
  ?_enAvant(tester),
  ..._tuiles(tester),
];

/// Un tap sur la poignée : la liste monte d'un cran.
Future<void> _leverListe(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Agrandir la liste'));
  await tester.pumpAndSettle();
}

/// La liste, de repliée à ouverte.
Future<void> _ouvrirListe(WidgetTester tester) async {
  await _leverListe(tester);
  await _leverListe(tester);
}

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

  testWidgets('la barre du haut : filtrer, rechercher, et les trois vues ; '
      'ni ville, ni compte, ni Carte | Grille, ni Constellation', (
    tester,
  ) async {
    await _ouvrir(tester, [_lieu('Bibo'), _lieu('Le Campus')]);

    for (final libelle in [
      'Rechercher',
      'Filtres',
      'Amis',
      'Enregistrement',
      'Moi',
    ]) {
      expect(find.bySemanticsLabel(libelle), findsOneWidget);
    }
    // On est toujours sur la carte, la liste par-dessus ; la Constellation
    // est la vue Moi, vue de loin (2026-12-15).
    for (final libelle in ['Carte', 'Grille', 'Constellation']) {
      expect(find.bySemanticsLabel(libelle), findsNothing);
    }
    expect(find.text('Votre cercle'), findsNothing);
    expect(find.text('2 adresses connues par vos proches'), findsNothing);
  });

  testWidgets('ouvert depuis un profil : filtré sur cette personne, nommée '
      'même si je ne la suis pas', (tester) async {
    final service = await _ouvrir(
      tester,
      [_lieu('Bibo')],
      filtres: const FiltresCarte(personnesIds: {'lea-id'}),
      personneFiltree: const ProfilPublic(
        id: 'lea-id',
        pseudo: 'léa',
        statut: StatutAbonnement.aucun,
      ),
    );
    expect(service.recherches.last.personnesIds, {'lea-id'});
    // Sur sa puce.
    expect(find.text('léa'), findsOneWidget);
    expect(find.text('Une personne'), findsNothing);
  });

  testWidgets('tout est chargé d\'un coup, en mode « Le cercle »', (
    tester,
  ) async {
    final service = await _ouvrir(tester, [_lieu('Bibo')]);

    // Le monde entier : les bulles de la carte comptent juste partout.
    expect(service.zones.single, same(ZoneCarte.monde));
    expect(service.modes.single, ModeExplorer.cercle);
  });

  testWidgets('la liste : la plus récente en avant, sans photo, les autres '
      'en tuiles', (tester) async {
    await _ouvrir(tester, [
      _lieu('Bibo', derniere: DateTime(2026, 8, 1)),
      _lieu('Le Campus', derniere: DateTime(2026, 10, 1), amis: 2),
      _lieu('Le Comptoir Paris', latitude: 48.86, longitude: 2.35),
    ]);

    // « Récents » ; la zone regardée est la Belgique au départ.
    expect(_enAvant(tester), 'Le Campus');
    expect(_tuiles(tester), ['Bibo']);
    final campus = tester.widget<TablCarteEnAvant>(
      find.byType(TablCarteEnAvant),
    );
    expect(campus.visages.map((v) => v.pseudo), ['Emma', 'Martin']);
    expect(campus.qui, '2 proches');
    expect(campus.detail, 'Brasserie · Carré');
    expect((campus.note, campus.titreNote), ('3,0', 'Note'));
    // Un restaurant n'a pas de photo.
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('la barre de navigation revient seulement liste repliée', (
    tester,
  ) async {
    final immersions = <bool>[];
    await _ouvrir(tester, [
      _lieu('Bibo', derniere: DateTime(2026, 10, 1)),
      _lieu('Le Campus', derniere: DateTime(2026, 8, 1)),
    ], onImmersion: immersions.add);
    // Dans son onglet, l'Explorer s'ouvre la liste repliée.
    expect(immersions, isEmpty);

    await _leverListe(tester);
    expect(immersions, [true]);
    expect(
      tester.getSize(find.byType(TablFeuilleExplorer)).height -
          tester.getTopLeft(find.byType(TablCarteEnAvant)).dy,
      230 - 26 + 8,
    );
    await _leverListe(tester);
    expect(immersions, [true]);

    // Rabaissée d'un cran, elle est toujours levée ; glissée jusqu'en bas,
    // elle se replie.
    await tester.tap(find.bySemanticsLabel('Rabaisser la liste'));
    await tester.pumpAndSettle();
    expect(immersions, [true]);
    await tester.fling(
      find.bySemanticsLabel('Agrandir la liste'),
      const Offset(0, 400),
      1500,
    );
    await tester.pumpAndSettle();
    expect(immersions, [true, false]);
  });

  testWidgets('toucher le nom ouvre la fiche, comme « Ouvrir la fiche »', (
    tester,
  ) async {
    await _ouvrir(tester, [
      _lieu('Bibo'),
    ], souvenirService: SouvenirServiceSimule());
    await _leverListe(tester);
    await tester.tap(find.text('Bibo'));
    await tester.pumpAndSettle();
    expect(find.byType(FicheRestaurant), findsOneWidget);
  });

  testWidgets('une tête touchée ouvre son profil, en avant comme dans une '
      'tuile ; le restaurant ne s\'ouvre pas', (tester) async {
    await _ouvrir(
      tester,
      [
        _lieu('Bibo', amis: 2, derniere: DateTime(2026, 10, 1)),
        _lieu('Le Campus'),
      ],
      fiche: _FicheQuiPropose(),
      souvenirService: const SouvenirServiceSimule(),
    );
    await _ouvrirListe(tester);

    Future<void> toucher(Type ou, String pseudo) async {
      await tester.tap(
        find.descendant(
          of: find.byType(ou),
          matching: find.byWidgetPredicate(
            (w) => w is TablAvatar && w.pseudo == pseudo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final profil = tester.widget<EcranProfilAutre>(
        find.byType(EcranProfilAutre),
      );
      expect(profil.profilId, pseudo.toLowerCase());
      expect(find.byType(FicheRestaurant), findsNothing);
      Navigator.of(tester.element(find.byType(EcranProfilAutre))).pop();
      await tester.pumpAndSettle();
    }

    expect(_enAvant(tester), 'Bibo');
    await toucher(TablCarteEnAvant, 'Martin');
    await toucher(TablTuileLieu, 'Emma');
    expect(_enAvant(tester), 'Bibo');
  });

  testWidgets('« Proposer » : à quelqu\'un que je suis', (tester) async {
    final fiche = _FicheQuiPropose();
    await _ouvrir(tester, [_lieu('Bibo')], fiche: fiche);
    await _leverListe(tester);
    await tester.tap(find.bySemanticsLabel('Proposer'));
    await tester.pumpAndSettle();
    expect(find.text('Bibo, avec qui ?'), findsOneWidget);

    await tester.tap(find.text('Emma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proposer · ce soir'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(fiche.propositions, [('Bibo', 'emma')]);
    expect(find.text('Proposé à Emma.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('toucher une tuile la fait monter en tête ; la liste reste '
      'ouverte', (tester) async {
    await _ouvrir(tester, [
      _lieu('Bibo', derniere: DateTime(2026, 10, 1)),
      _lieu('Le Campus', derniere: DateTime(2026, 8, 1)),
    ]);
    expect(_liste(tester), ['Bibo', 'Le Campus']);

    await _ouvrirListe(tester);
    await tester.tap(find.byKey(const ValueKey('tuile-Le Campus')));
    await tester.pumpAndSettle();

    expect(_liste(tester), ['Le Campus', 'Bibo']);
    expect(find.bySemanticsLabel('Rabaisser la liste'), findsOneWidget);
  });

  testWidgets('glisser l\'adresse en avant de côté passe à la suivante, '
      'et boucle', (tester) async {
    await _ouvrir(tester, [
      _lieu('Bibo', derniere: DateTime(2026, 10, 1)),
      _lieu('Le Campus', derniere: DateTime(2026, 8, 1)),
      _lieu('Mamma', derniere: DateTime(2026, 6, 1)),
    ]);
    await _leverListe(tester);
    Future<void> glisser(double dx) async {
      await tester.fling(find.byType(TablCarteEnAvant), Offset(dx, 0), 1500);
      await tester.pumpAndSettle();
    }

    expect(_enAvant(tester), 'Bibo');
    await glisser(-300);
    expect(_liste(tester), ['Le Campus', 'Bibo', 'Mamma']);
    await glisser(-300);
    expect(_enAvant(tester), 'Mamma');
    // Après la dernière, la première.
    await glisser(-300);
    expect(_enAvant(tester), 'Bibo');
    // Avant la première, la dernière.
    await glisser(300);
    expect(_enAvant(tester), 'Mamma');
  });

  testWidgets('les tris : « Ils y retournent » d\'abord ceux qui reviennent', (
    tester,
  ) async {
    await _ouvrir(tester, [
      _lieu('Bibo', derniere: DateTime(2026, 10, 1)),
      _lieu('Le Campus', revenants: 2, derniere: DateTime(2026, 1, 1)),
    ]);
    expect(_enAvant(tester), 'Bibo');

    // Le tri se choisit dans le menu « Trié par », liste ouverte.
    await _leverListe(tester);
    expect(find.text('Trié par ').hitTestable(), findsNothing);
    await _leverListe(tester);
    expect(find.text('Ils y retournent'), findsNothing);
    await tester.tap(find.text('Trié par '));
    await tester.pumpAndSettle();
    expect(find.text('Là où le plus de proches retournent'), findsOneWidget);
    await tester.tap(find.text('Ils y retournent'));
    await tester.pumpAndSettle();

    expect(find.text('Ils y retournent'), findsOneWidget);
    expect(_liste(tester), ['Le Campus', 'Bibo']);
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
    expect(_liste(tester), ['Bibo']);

    await tester.tap(find.bySemanticsLabel('Rechercher'));
    await tester.pumpAndSettle();
    // La recherche s'est allongée (dans l'Explorer, dessous, comme sur sa
    // page) : les vues ne sont plus qu'un rond, qui la referme.
    expect(find.bySemanticsLabel('Fermer la recherche'), findsWidgets);
    // Sans rien taper : les villes de mon cercle.
    expect(find.text('LÀ OÙ VOTRE CERCLE A DES ADRESSES'), findsOneWidget);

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

    // Paris, ville du cercle, d'abord : la liste s'y rend.
    await tester.tap(find.text('Paris').first);
    await tester.pumpAndSettle();
    expect(_liste(tester), ['Le Comptoir Paris']);
    // Les vues ont repris leur place.
    expect(find.bySemanticsLabel('Amis'), findsOneWidget);
  });

  testWidgets('le rond des vues referme la recherche', (tester) async {
    await _ouvrir(tester, [_lieu('Bibo')]);
    await tester.tap(find.bySemanticsLabel('Rechercher'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Fermer la recherche').last);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.bySemanticsLabel('Amis'), findsOneWidget);
    expect(_explorerVisible(tester), isTrue);
  });

  testWidgets('la loupe de la recherche ouverte la referme', (tester) async {
    await _ouvrir(tester, [_lieu('Bibo')]);
    await tester.tap(find.bySemanticsLabel('Rechercher'));
    await tester.pumpAndSettle();

    // La loupe : le plus à gauche des « Fermer la recherche ».
    final fermer = find.bySemanticsLabel('Fermer la recherche');
    final loupe = tester
        .elementList(fermer)
        .map((e) => tester.getRect(find.byElementPredicate((x) => x == e)))
        .reduce((a, b) => a.left <= b.left ? a : b);
    await tester.tapAt(loupe.center);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(_explorerVisible(tester), isTrue);
  });

  testWidgets(
    'glisser vers le haut referme la recherche',
    (tester) async {
      await _ouvrir(tester, [_lieu('Bibo')]);
      await tester.tap(find.bySemanticsLabel('Rechercher'));
      await tester.pumpAndSettle();

      // Vers le bas, elle reste.
      await tester.drag(find.byType(ListView).last, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);

      await tester.drag(find.byType(ListView).last, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(_explorerVisible(tester), isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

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
    expect(_liste(tester), ['Bibo']);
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

    expect(find.text('AILLEURS'), findsOneWidget);
    expect(find.text('Le Comptoir Paris'), findsOneWidget);
    expect(find.text('RESTAURANTS DE VOTRE CERCLE'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun restaurant de votre cercle ne s’appelle « zzz ».'),
      findsOneWidget,
    );
  });

  testWidgets('les filtres : une feuille, chaque choix appliqué aussitôt, '
      'puis des puces à retirer', (tester) async {
    final service = await _ouvrir(tester, [
      _lieu('Le Campus', coupDeCoeur: true),
      _lieu('Bibo'),
    ]);

    await _ouvrirFiltres(tester);
    expect(find.text('Moment'), findsOneWidget);
    expect(find.text('2 adresses'), findsOneWidget);
    // Plus ni « Une Table » ni « Mon histoire ».
    expect(find.text('Une Table'), findsNothing);
    expect(find.text('Mon histoire'), findsNothing);
    // Le code couleur de la carte, en bas.
    expect(find.text('Très bien notés'), findsOneWidget);
    expect(find.text('Vous y êtes allé'), findsOneWidget);
    await tester.ensureVisible(find.text('Coups de cœur'));
    await tester.tap(find.text('Coups de cœur'));
    await tester.pumpAndSettle();
    // Appliqué sans rien valider : la base l'a déjà reçu.
    expect(service.recherches.last.coupsDeCoeur, isTrue);
    expect(find.text('Voir 1 adresse'), findsOneWidget);
    // Le bouton du bas ne fait que fermer.
    await _voirLesAdresses(tester);

    expect(service.recherches.last.coupsDeCoeur, isTrue);
    expect(find.bySemanticsLabel('Filtres, 1 actifs'), findsOneWidget);
    expect(_liste(tester), ['Le Campus']);

    // La puce retire le filtre.
    await tester.tap(find.bySemanticsLabel('Retirer le filtre Coups de cœur'));
    await tester.pumpAndSettle();
    expect(service.recherches.last.coupsDeCoeur, isFalse);
    expect(_liste(tester), contains('Bibo'));
  });

  testWidgets('filtre « Des proches » : la personne part à la base', (
    tester,
  ) async {
    final service = await _ouvrir(tester, [_lieu('Bibo')]);
    await _ouvrirFiltres(tester);
    await tester.tap(find.text('Des proches'));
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

    expect(service.recherches.last.personnesIds, {'emma'});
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

  testWidgets('le marque-page garde l\'adresse pour plus tard : celle en '
      'avant, comme une tuile', (tester) async {
    final service = await _ouvrir(tester, [
      _lieu('Bibo', derniere: DateTime(2026, 10, 1)),
      _lieu('Le Campus', derniere: DateTime(2026, 8, 1)),
    ]);

    await _leverListe(tester);
    await tester.tap(find.bySemanticsLabel('Garder pour plus tard'));
    await tester.pumpAndSettle();
    expect(service.envies.single, (id: 'Bibo', envie: true));

    await _leverListe(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('tuile-Le Campus')),
        matching: find.bySemanticsLabel('Garder pour plus tard'),
      ),
    );
    await tester.pumpAndSettle();
    expect(service.envies.last, (id: 'Le Campus', envie: true));
  });

  testWidgets('« Ouvrir la fiche » : posée sur l\'Explorer sans le cacher', (
    tester,
  ) async {
    await _ouvrir(tester, [
      _lieu('Bibo'),
    ], souvenirService: SouvenirServiceSimule());

    await _leverListe(tester);
    await tester.tap(find.bySemanticsLabel('Ouvrir la fiche'));
    await tester.pumpAndSettle();

    expect(find.byType(FicheRestaurant), findsOneWidget);
    expect(find.byType(TablMenuFiche), findsOneWidget);
    final route = ModalRoute.of(tester.element(find.byType(FicheRestaurant)))!;
    expect(route.opaque, isFalse);
    // L'Explorer reste dessiné dessous : sa carte n'est pas recréée.
    expect(find.byType(EcranCarte, skipOffstage: false), findsOneWidget);
    expect(find.byType(EcranCarte), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.byType(FicheRestaurant), findsNothing);
  });

  testWidgets('la fiche posée sur l\'Explorer se ferme en glissant vers la '
      'droite, de n\'importe où', (tester) async {
    await _ouvrir(tester, [
      _lieu('Bibo'),
    ], souvenirService: SouvenirServiceSimule());
    await _leverListe(tester);
    await tester.tap(find.bySemanticsLabel('Ouvrir la fiche'));
    await tester.pumpAndSettle();
    expect(find.byType(FicheRestaurant), findsOneWidget);

    await tester.dragFrom(const Offset(120, 400), const Offset(700, 0));
    await tester.pumpAndSettle();
    expect(find.byType(FicheRestaurant), findsNothing);
    expect(find.byType(EcranCarte), findsOneWidget);
  });

  testWidgets('la Constellation retenue d\'avant s\'ouvre sur la vue Moi, '
      'où elle est passée', (tester) async {
    SharedPreferences.setMockInitialValues({'explorer_mode': 'maCarte'});
    final service = await _ouvrir(tester, [
      const LieuCarte(
        restaurantId: 'r1',
        nom: 'Le Comptoir',
        ville: 'Liège',
        latitude: 50.64,
        longitude: 5.57,
        visiteParMoi: true,
        mesVisites: 6,
      ),
    ]);
    expect(service.modes.single, ModeExplorer.mesAdresses);
    expect(find.byType(TablCielConstellation), findsNothing);
    expect(_explorerVisible(tester), isTrue);
  });

  testWidgets('sans adresse d\'abonnements mais avec les siennes : « Mes '
      'adresses »', (tester) async {
    final service = await _ouvrir(tester, [
      const LieuCarte(
        restaurantId: 'r1',
        nom: 'Le Comptoir',
        ville: 'Liège',
        latitude: 50.64,
        longitude: 5.57,
        visiteParMoi: true,
        mesVisites: 1,
      ),
    ]);
    expect(service.modes, [ModeExplorer.cercle, ModeExplorer.mesAdresses]);
    expect(find.text('Moi'), findsWidgets);
  });

  testWidgets('les vues de la barre du haut : Envies et Mes adresses '
      'restent sur la carte, et sont retenues', (tester) async {
    final immersions = <bool>[];
    final service = await _ouvrir(tester, [
      _lieu('Bibo', envie: true),
      LieuCarte(
        restaurantId: 'r1',
        nom: 'Le Comptoir',
        ville: 'Liège',
        latitude: 50.64,
        longitude: 5.57,
        visiteParMoi: true,
        mesVisites: 2,
        maPremiereVisite: DateTime(2025, 1, 1),
        maDerniereVisite: DateTime(2026, 8, 1),
      ),
    ], onImmersion: immersions.add);
    final prefs = await SharedPreferences.getInstance();

    await tester.tap(find.bySemanticsLabel('Enregistrement'));
    await tester.pumpAndSettle();
    expect(service.modes.last, ModeExplorer.envies);
    expect(prefs.getString('explorer_mode'), 'envies');
    expect(_explorerVisible(tester), isTrue);

    await tester.tap(find.bySemanticsLabel('Moi'));
    await tester.pumpAndSettle();
    expect(service.modes.last, ModeExplorer.mesAdresses);
    // Sur la carte, pas dans le ciel.
    expect(find.byType(TablCielConstellation), findsNothing);
    expect(_explorerVisible(tester), isTrue);
    expect(immersions, isEmpty);
    expect(prefs.getString('explorer_mode'), 'mesAdresses');
  });

  testWidgets('on glisse le doigt d\'une vue à l\'autre : choisie en lâchant', (
    tester,
  ) async {
    final service = await _ouvrir(tester, [
      _lieu('Bibo', envie: true),
      const LieuCarte(
        restaurantId: 'r-comptoir',
        nom: 'Le Comptoir',
        ville: 'Liège',
        latitude: 50.64,
        longitude: 5.57,
        visiteParMoi: true,
      ),
    ]);
    expect(service.modes.single, ModeExplorer.cercle);

    // Depuis « Amis », le doigt glisse jusqu'à « Moi », sans lâcher.
    final depart = tester.getCenter(find.bySemanticsLabel('Amis'));
    final arrivee = tester.getCenter(find.bySemanticsLabel('Moi'));
    final geste = await tester.startGesture(depart);
    for (var i = 1; i <= 8; i++) {
      await geste.moveTo(Offset.lerp(depart, arrivee, i / 8)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    // La sélection a suivi le doigt, mais rien n'est encore choisi.
    expect(service.modes, [ModeExplorer.cercle]);
    expect(find.text('Moi'), findsOneWidget);

    await geste.up();
    await tester.pumpAndSettle();
    expect(service.modes.last, ModeExplorer.mesAdresses);
    expect(find.byType(TablCielConstellation), findsNothing);
    expect(_explorerVisible(tester), isTrue);
  });

  testWidgets('la vue choisie est retenue pour la prochaine ouverture', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'explorer_mode': 'envies'});
    final service = await _ouvrir(tester, [_lieu('Bibo', envie: true)]);
    expect(service.modes.single, ModeExplorer.envies);
  });

  testWidgets('rien ici mais ailleurs : la liste le dit, et « Voir mes '
      'villes » y emmène', (tester) async {
    await _ouvrir(tester, [
      _lieu(
        'Le Comptoir Paris',
        ville: 'Paris',
        latitude: 48.86,
        longitude: 2.35,
      ),
    ]);
    expect(_enAvant(tester), isNull);

    await _leverListe(tester);
    await tester.tap(find.text('Voir mes villes'));
    await tester.pumpAndSettle();
    expect(find.text('OÙ CHERCHEZ-VOUS ?'), findsOneWidget);

    await tester.tap(find.text('Paris'));
    await tester.pumpAndSettle();
    expect(_liste(tester), ['Le Comptoir Paris']);
  });

  testWidgets('« Fermer » garde ce qui est choisi : déjà appliqué', (
    tester,
  ) async {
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
    expect(find.bySemanticsLabel('Filtres, 1 actifs'), findsOneWidget);
    expect(service.recherches.last.coupsDeCoeur, isTrue);
    expect(_liste(tester), ['Le Campus']);
  });

  testWidgets('fermée aussitôt après un choix (touchée à côté) : le choix '
      's\'applique quand même, sans erreur', (tester) async {
    final service = await _ouvrir(tester, [
      _lieu('Le Campus', coupDeCoeur: true),
      _lieu('Bibo'),
    ]);
    await _ouvrirFiltres(tester);
    await tester.ensureVisible(find.text('Coups de cœur'));
    await tester.tap(find.text('Coups de cœur'));
    await tester.pump();
    // Avant la pause de 250 ms : rien n'est encore parti.
    expect(service.recherches.last.coupsDeCoeur, isFalse);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.byType(TablFeuilleCarnet), findsNothing);
    expect(service.recherches.last.coupsDeCoeur, isTrue);
    expect(find.bySemanticsLabel('Filtres, 1 actifs'), findsOneWidget);
  });

  testWidgets('« Voir N adresses » aussitôt après un choix : appliqué tout '
      'de suite', (tester) async {
    final service = await _ouvrir(tester, [
      _lieu('Le Campus', coupDeCoeur: true),
      _lieu('Bibo'),
    ]);
    await _ouvrirFiltres(tester);
    await tester.ensureVisible(find.text('Coups de cœur'));
    await tester.tap(find.text('Coups de cœur'));
    await tester.pump();
    await tester.ensureVisible(_boutonVoir);
    await tester.tap(_boutonVoir);
    await tester.pump();
    expect(service.recherches.last.coupsDeCoeur, isTrue);
    await tester.pumpAndSettle();
    expect(_liste(tester), ['Le Campus']);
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

  testWidgets('l\'Explorer suit la charte, de jour comme de nuit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: EcranCarte(
          carteService: _FauxCarteService([_lieu('Bibo')]),
          abonnementService: _FauxAbonnementService(),
          afficherCarte: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Color fond() =>
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor!;
    expect(fond(), PaletteExplorer.charte.fond);

    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.nuit(),
        home: EcranCarte(
          carteService: _FauxCarteService([_lieu('Bibo')]),
          abonnementService: _FauxAbonnementService(),
          afficherCarte: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(fond(), PaletteExplorer.nuit.fond);
  });
}
