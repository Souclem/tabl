// L'onglet Listes du profil et la page d'une liste : ses photos, ses
// villes, ses cuisines, et le choix de la couverture.
import 'dart:typed_data';

import 'package:app/ecrans/creation_moment.dart';
import 'package:app/ecrans/ecran_carte.dart';
import 'package:app/ecrans/ecran_liste.dart';
import 'package:app/ecrans/ecran_profil_autre.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/ecrans/onglet_listes.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_image_mock/network_image_mock.dart';

import '../services/services_simules.dart';

const _bibo = RestaurantDeListe(
  restaurantId: 'bibo',
  nom: 'Bibo',
  ville: 'Liège',
  categories: ['Brasserie'],
  latitude: 50.64,
  longitude: 5.57,
);
const _tuttara = RestaurantDeListe(
  restaurantId: 'tuttara',
  nom: 'Tuttara',
  ville: 'Liège',
  categories: ['Italian Restaurant'],
  latitude: 50.63,
  longitude: 5.58,
);
const _joie = RestaurantDeListe(
  restaurantId: 'joie',
  nom: 'Joie',
  ville: 'Namur',
  categories: ['Wine Bar'],
);

class _Service extends ListeServiceSimule {
  _Service({this.avecAbonnements = false});

  /// Les listes de Léa, que je suis : seulement là où un test les regarde
  /// (elles repoussent les villes sous l'écran).
  final bool avecAbonnements;

  final choisies = <String, List<String>>{};

  /// Les restaurants ouverts d'une liste, et la publication demandée.
  final ouverts = <(String, String?)>[];

  /// Mes listes par règle, telles que la base les garde.
  final parRegle = <ListeRestaurants>[];
  final supprimees = <String, bool>{};
  final modifiees = <ListeRestaurants>[];

  @override
  Future<void> modifier(ListeRestaurants liste) async {
    modifiees.add(liste);
    final i = parRegle.indexWhere((l) => l.id == liste.id);
    if (i >= 0) parRegle[i] = liste;
  }

  @override
  Future<ListeRestaurants> creerParRegle(
    RegleListe regle, {
    required List<RestaurantDeListe> restaurants,
    List<RestaurantDeListe> retraits = const [],
    bool publique = true,
  }) async {
    final l = await super.creerParRegle(
      regle,
      restaurants: restaurants,
      retraits: retraits,
      publique: publique,
    );
    parRegle.add(l);
    return l;
  }

  @override
  Future<void> supprimerParRegle(
    String listeId, {
    required bool supprimee,
  }) async {
    supprimees[listeId] = supprimee;
    final i = parRegle.indexWhere((l) => l.id == listeId);
    if (i >= 0) parRegle[i] = parRegle[i].copierAvec(supprimee: supprimee);
  }

  @override
  Future<List<ListeRestaurants>> listesDe(String auteurId) async => [
    ListeRestaurants(
      id: 'l1',
      auteurId: auteurId,
      auteurPseudo: 'clem',
      nom: 'Dimanche en famille',
      publique: true,
      estAMoi: auteurId == 'moi',
      restaurants: const [_bibo, _tuttara],
    ),
    if (auteurId == 'moi') ...parRegle,
  ];

  @override
  Future<List<RestaurantDeListe>> enregistrement() async => const [_joie];

  @override
  Future<Map<String, AdresseDeListe>> adresses(
    String profilId,
    Iterable<String> restaurants,
  ) async => const {
    'bibo': AdresseDeListe(
      restaurantId: 'bibo',
      photoUrl: 'https://exemple.test/bibo.jpg',
      souvenirPhoto: 'moment-bibo',
      ressentis: ['🙂'],
      proches: 2,
      visages: [(pseudo: 'léa', photoUrl: null)],
      idsVisages: ['lea'],
    ),
    'tuttara': AdresseDeListe(
      restaurantId: 'tuttara',
      photoUrl: 'https://exemple.test/tuttara.jpg',
      ressentis: ['🤩'],
    ),
    'joie': AdresseDeListe(restaurantId: 'joie'),
  };

  @override
  Future<List<PhotoDeListe>> mesPhotos(Iterable<String> restaurants) async => [
    for (var i = 1; i <= 5; i++)
      (chemin: 'p$i', url: 'https://exemple.test/p$i.jpg'),
  ];

  @override
  Future<void> choisirCouverture(String listeId, List<String> chemins) async =>
      choisies[listeId] = chemins;

  /// Les photos du téléphone retirées du stockage.
  final retirees = <String>[];

  @override
  Future<void> retirerCouvertures(Iterable<String> chemins) async =>
      retirees.addAll(chemins);

  /// La liste de Léa que j'ai épinglée, et celle que je n'ai pas épinglée.
  static const _epinglee = ListeRestaurants(
    id: 'lea-gand',
    auteurId: 'lea',
    auteurPseudo: 'léa',
    nom: 'À Gand',
    publique: true,
    enregistree: true,
    restaurants: [_bibo],
  );

  @override
  Future<List<ListeRestaurants>> listesEnregistrees() async =>
      avecAbonnements ? const [_epinglee] : const [];

  @override
  Future<List<ListeRestaurants>> listesDeMesAbonnements() async =>
      !avecAbonnements
      ? const []
      : const [
          _epinglee,
          ListeRestaurants(
            id: 'lea-envie',
            auteurId: 'lea',
            auteurPseudo: 'léa',
            nom: 'Envie à deux',
            publique: true,
            restaurants: [_joie],
          ),
        ];

  /// Chaque photo du téléphone a son nom, comme dans le stockage.
  int _deposees = 0;

  @override
  Future<PhotoDeListe> deposerCouverture(
    String listeId,
    Uint8List photo,
  ) async => (
    chemin: '${prefixeCouverture}moi/$listeId/telephone-${++_deposees}.jpg',
    url: 'https://exemple.test/telephone.jpg',
  );
}

/// La recherche de l'annuaire : un restaurant où je ne suis jamais allé.
class _Annuaire extends RechercheLieuServiceSimule {
  final demandes = <String>[];

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    demandes.add(texte);
    return const [
      LieuRestaurant(nom: 'Chez Léon', ville: 'Bruxelles'),
      LieuRestaurant(nom: 'Chez moi', ville: '', genre: GenreLieu.domicile),
    ];
  }
}

final _visites = [
  for (final r in [_bibo, _tuttara])
    VisiteProfil(
      restaurantId: r.restaurantId,
      nom: r.nom,
      ville: r.ville,
      categories: r.categories,
      latitude: 50.6,
      longitude: 5.5,
      dateVisite: DateTime(2026, 12),
    ),
];

Future<_Service> _ouvrir(
  WidgetTester tester, {
  String? prenom,
  RechercheLieuService annuaire = const RechercheLieuServiceSimule(),
  ChoisirPhotos? choisirPhotos,
  bool avecAbonnements = false,
  List<VisiteProfil>? visites,
}) async {
  final service = _Service(avecAbonnements: avecAbonnements);
  final donnees = ListesDuProfil(
    service: service,
    profilId: prenom ?? 'moi',
    estMonProfil: prenom == null,
  );
  addTearDown(donnees.dispose);
  await donnees.charger();
  await donnees.visitesLues(visites ?? _visites);
  await donnees.ouvrir();
  await tester.pumpWidget(
    FournisseurServices(
      services: ServicesSimules(listes: service, rechercheLieu: annuaire),
      child: MaterialApp(
        theme: TablTheme.charte(),
        home: Scaffold(
          body: Builder(
            builder: (context) => CustomScrollView(
              slivers: [
                OngletListes(
                  donnees: donnees,
                  prenom: prenom,
                  profilPrive: false,
                  onCreer: prenom == null ? () {} : null,
                  onOuvrirRestaurant: (_, _, {moment}) async {},
                  onOuvrirListe: (l, _) => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EcranListe(
                        liste: l,
                        listeService: service,
                        mesRestaurants: const [],
                        profilPrive: false,
                        adresses: donnees.adressesDe(l.auteurId),
                        onOuvrirRestaurant: (_, r, {moment}) async =>
                            service.ouverts.add((r.restaurantId, moment)),
                        choisirPhotos: choisirPhotos ?? (_) async => const [],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return service;
}

/// Neuf villes, un restaurant chacune : plus que le bloc n'en montre.
final _neufVilles = [
  for (final (i, ville) in [
    'Arlon',
    'Bastogne',
    'Charleroi',
    'Dinant',
    'Eupen',
    'Gand',
    'Hasselt',
    'Ixelles',
    'Jodoigne',
  ].indexed)
    VisiteProfil(
      restaurantId: 'r$i',
      nom: 'Resto $i',
      ville: ville,
      categories: const ['Brasserie'],
      latitude: 50.6,
      longitude: 5.5,
      dateVisite: DateTime(2026, 12),
    ),
];

/// Le profil ouvert se referme : retour à l'écran d'avant.
Future<void> _fermerProfil(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(EcranProfilAutre))).pop();
  await tester.pumpAndSettle();
}

/// Les noms des adresses, de haut en bas.
List<String> _adresses(WidgetTester tester) => [
  for (final c in tester.widgetList<TablCarteAdresse>(
    find.byType(TablCarteAdresse),
  ))
    c.nom,
];

void main() {
  testWidgets('mon profil : Enregistrement, mes listes, puis mes villes et '
      'mes cuisines dans le bloc Par ville ⇄ Par cuisine', (tester) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester);
      for (final texte in ['Enregistrement', 'Dimanche en famille', 'Liège']) {
        expect(find.text(texte), findsOneWidget, reason: texte);
      }
      // L'interrupteur et le titre : « Par ville » deux fois.
      expect(find.text('Par ville'), findsNWidgets(2));
      expect(find.text('Brasserie'), findsNothing);
      await tester.tap(find.text('Par cuisine'));
      await tester.pumpAndSettle();
      expect(find.text('Brasserie'), findsOneWidget);
      expect(find.text('Italien'), findsOneWidget);
      expect(find.text('Liège'), findsNothing);
      // « Nouvelle liste » : la dernière carte de « Mes listes ».
      expect(find.text('Nouvelle liste'), findsOneWidget);
      // Peu de listes : pas de recherche.
      expect(find.byType(TablBarreRecherche), findsNothing);
    });
  });

  testWidgets('le profil d’un autre : ni Enregistrement, ni « + », et ses '
      'notes portent son nom', (tester) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester, prenom: 'emma');
      expect(find.text('Enregistrement'), findsNothing);
      expect(find.text('Nouvelle liste'), findsNothing);
      await tester.tap(find.text('Liège'));
      await tester.pumpAndSettle();
      expect(find.text('Note de emma'), findsNWidgets(2));
    });
  });

  testWidgets('une ville : les mieux notées d’abord, ses cuisines en '
      'pastilles', (tester) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester);
      await tester.tap(find.text('Liège'));
      await tester.pumpAndSettle();
      expect(_adresses(tester), ['Tuttara', 'Bibo']);
      expect(find.text('2 proches'), findsOneWidget);
      expect(find.text('À tester'), findsNothing);

      await tester.tap(find.text('Brasserie  1'));
      await tester.pumpAndSettle();
      expect(_adresses(tester), ['Bibo']);
      await tester.tap(find.text('Tout'));
      await tester.pumpAndSettle();
      expect(_adresses(tester), hasLength(2));
    });
  });

  testWidgets('Enregistrement : « À tester » là où je ne suis pas allé', (
    tester,
  ) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester);
      await tester.tap(find.text('Enregistrement'));
      await tester.pumpAndSettle();
      expect(_adresses(tester), ['Joie']);
      expect(find.text('À tester'), findsOneWidget);
    });
  });

  testWidgets('« Voir sur la carte » : l’Explorer, sur les restaurants de '
      'la liste, sa pastille à son nom, cadré sur eux', (tester) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester);
      await tester.tap(find.text('Dimanche en famille'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Voir sur la carte'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // La carte Mapbox, une vue native, n'existe pas ici.
      tester.takeException();

      final carte = tester.widget<EcranCarte>(find.byType(EcranCarte));
      expect(carte.filtresInitiaux.liste?.nom, 'Dimanche en famille');
      expect(carte.filtresInitiaux.liste?.restaurantsIds, ['bibo', 'tuttara']);
      expect(carte.cadrage?.contient(50.64, 5.57), isTrue);
      expect(carte.cadrage?.contient(50.63, 5.58), isTrue);
      expect(carte.estOnglet, isFalse);
      expect(find.text('Dimanche en famille'), findsWidgets);
    });
  });

  testWidgets('ma liste de ville se modifie dans la page : glisser pour '
      'retirer (et « Annuler »), « Remettre », privée d’un toucher, '
      'supprimée puis rétablie', (tester) async {
    await mockNetworkImagesFor(() async {
      final service = await _ouvrir(tester);
      await tester.tap(find.text('Liège'));
      await tester.pumpAndSettle();
      // Plus de « Modifier » : tout se fait dans la page ; le « + » est
      // sur la ligne sous le titre.
      expect(find.byTooltip('Ajouter des restaurants'), findsOneWidget);

      // Rangée des mieux notées aux autres : Tuttara, puis Bibo.
      await tester.drag(find.text('Bibo'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      var liege = service.parRegle.single;
      expect(liege.regle, (genre: GenreRegle.ville, valeur: 'Liège'));
      expect([for (final r in liege.restaurants) r.restaurantId], ['tuttara']);
      expect([for (final r in liege.retraits) r.restaurantId], ['bibo']);
      expect(find.text('« Bibo » retiré de la liste'), findsOneWidget);
      expect(_adresses(tester), ['Tuttara']);

      // Elle reste visible, en bas, sous « Retirées » : on la remet.
      await tester.ensureVisible(find.text('Remettre'));
      await tester.tap(find.text('Remettre'));
      await tester.pumpAndSettle();
      liege = service.parRegle.single;
      expect(
        [for (final r in liege.restaurants) r.restaurantId],
        ['tuttara', 'bibo'],
      );
      expect(liege.retraits, isEmpty);
      expect(find.text('Retirées'), findsNothing);

      // Privée d'un toucher, dans le menu « ⋯ ».
      await tester.tap(find.byTooltip('Plus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rendre privée'));
      await tester.pumpAndSettle();
      expect(service.parRegle.single.publique, isFalse);
      expect(find.text('Privée'), findsWidgets);

      await tester.tap(find.byTooltip('Plus'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Rendre publique'), findsOneWidget);
      await tester.tap(find.text('Supprimer la liste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer').last);
      await tester.pumpAndSettle();
      expect(service.supprimees, {liege.id: true});

      // Revenue sur l'onglet : la liste est dans « Listes supprimées ».
      await tester.ensureVisible(find.text('Rétablir'));
      await tester.pumpAndSettle();
      expect(find.text('Listes supprimées'), findsOneWidget);
      await tester.tap(find.text('Rétablir'));
      await tester.pumpAndSettle();
      expect(service.supprimees, {liege.id: false});
      expect(find.text('Listes supprimées'), findsNothing);
    });
  });

  testWidgets('« + » : mes restaurants en liste ou sur la carte ; une '
      'épingle touchée se coche comme en liste, un seul « Ajouter »', (
    tester,
  ) async {
    await mockNetworkImagesFor(() async {
      final service = await _ouvrir(tester);
      await tester.tap(find.text('Liège'));
      await tester.pumpAndSettle();
      // Bibo retirée : elle redevient une adresse à ajouter.
      await tester.drag(find.text('Bibo'), const Offset(-500, 0));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Ajouter des restaurants'));
      await tester.pumpAndSettle();
      // En liste, comme ailleurs : son nom, sa cuisine et sa ville.
      expect(find.text('Bibo'), findsWidgets);
      await tester.tap(find.bySemanticsLabel('Choisir sur la carte'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // La carte Mapbox, une vue native, n'existe pas ici.
      tester.takeException();
      tester
          .widget<TablCarteMapbox>(find.byType(TablCarteMapbox))
          .onTapLieu('bibo');
      await tester.pump();
      // Rien de coché : un seul « Ajouter », grisé.
      expect(find.text('Ajouter'), findsOneWidget);
      // L'épingle touchée : la même ligne qu'en liste, qu'on coche.
      await tester.tap(find.text('Bibo').last);
      await tester.pump();
      expect(find.text('Ajouter'), findsNothing);
      await tester.tap(find.text('Ajouter · 1'));
      await tester.pumpAndSettle();
      tester.takeException();

      final liege = service.parRegle.single;
      expect(
        [for (final r in liege.restaurants) r.restaurantId],
        ['tuttara', 'bibo'],
      );
      expect(liege.retraits, isEmpty);
    });
  });

  testWidgets('ma liste faite maison se range en maintenant une adresse, '
      'puis en la glissant', (tester) async {
    await mockNetworkImagesFor(() async {
      final service = await _ouvrir(tester);
      await tester.tap(find.text('Dimanche en famille'));
      await tester.pumpAndSettle();
      expect(_adresses(tester), ['Bibo', 'Tuttara']);

      final geste = await tester.startGesture(
        tester.getCenter(find.text('Bibo')),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await geste.moveBy(const Offset(0, 160));
      await tester.pump();
      await geste.moveBy(const Offset(0, 160));
      await tester.pump();
      await geste.up();
      await tester.pumpAndSettle();

      expect(_adresses(tester), ['Tuttara', 'Bibo']);
      expect(
        [for (final r in service.modifiees.last.restaurants) r.restaurantId],
        ['tuttara', 'bibo'],
      );
    });
  });

  testWidgets('une liste garde l’ordre de son auteur, et se range par note', (
    tester,
  ) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester);
      await tester.tap(find.text('Dimanche en famille'));
      await tester.pumpAndSettle();
      expect(find.text('2 adresses'), findsOneWidget);
      expect(_adresses(tester), ['Bibo', 'Tuttara']);
      await tester.tap(find.text('Ordre de la liste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Les mieux notées d’abord'));
      await tester.pumpAndSettle();
      expect(_adresses(tester), ['Tuttara', 'Bibo']);
    });
  });

  testWidgets('Changer les photos : trois au plus, dans l’ordre où on les '
      'touche ; « Automatique » les rend', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await mockNetworkImagesFor(() async {
      final service = await _ouvrir(tester);
      Future<void> ouvrirChoix() async {
        await tester.tap(find.byTooltip('Plus'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Changer les photos'));
        await tester.pumpAndSettle();
      }

      Future<void> toucher(int n) async {
        await tester.tap(find.byKey(ValueKey('p$n')));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Dimanche en famille'));
      await tester.pumpAndSettle();
      await ouvrirChoix();
      for (final n in [3, 1, 2]) {
        await toucher(n);
      }
      // Une quatrième prend la place de la troisième ; retoucher retire.
      await toucher(4);
      await toucher(1);
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(service.choisies['l1'], ['p3', 'p4']);

      await ouvrirChoix();
      await tester.tap(find.text('Automatique'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(service.choisies['l1'], isEmpty);
    });
  });

  testWidgets('les listes de mes abonnements : une rubrique à part, sauf '
      'celles que j’ai épinglées, qui sont dans les miennes', (tester) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester, avecAbonnements: true);
      expect(find.text('Listes de vos abonnements'), findsOneWidget);
      expect(find.text('Envie à deux'), findsOneWidget);
      // Épinglée : une seule fois, dans sa rubrique à elle, jamais parmi
      // les miennes.
      expect(find.text('Listes épinglées'), findsOneWidget);
      expect(find.text('À Gand'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('À Gand')).dy,
        greaterThan(tester.getTopLeft(find.text('Listes épinglées')).dy),
      );
      expect(
        tester.getTopLeft(find.text('À Gand')).dy,
        lessThan(tester.getTopLeft(find.text('Listes de vos abonnements')).dy),
      );
      expect(find.byIcon(Icons.push_pin_rounded), findsOneWidget);
      // Sans photo : sa couleur et ses adresses.
      expect(
        find.descendant(
          of: find.byType(TablCouvertureNoms),
          matching: find.text('Joie'),
        ),
        findsOneWidget,
      );
      // Leur auteur, en photo.
      expect(find.byType(TablAvatar), findsNWidgets(2));
    });
  });

  testWidgets('beaucoup de villes : six, puis « Voir les 9 villes » ; la '
      'recherche ne s’ouvre que par la loupe', (tester) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester, visites: _neufVilles);
      final bloc = find.byType(TablListesAutomatiques);
      Finder drapeaux() =>
          find.descendant(of: bloc, matching: find.byType(TablDrapeau));
      expect(drapeaux(), findsNWidgets(6));
      await tester.ensureVisible(find.text('Voir les 9 villes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voir les 9 villes'));
      await tester.pumpAndSettle();
      expect(drapeaux(), findsNWidgets(9));
      await tester.ensureVisible(find.text('Voir moins'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voir moins'));
      await tester.pumpAndSettle();
      expect(drapeaux(), findsNWidgets(6));

      // Pas de barre tant qu'on n'a pas touché la loupe, en haut.
      expect(find.byType(TablBarreRecherche), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 800));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Rechercher'));
      await tester.pumpAndSettle();
      final champ = find.descendant(
        of: find.byType(TablBarreRecherche),
        matching: find.byType(TextField),
      );
      expect(champ, findsOneWidget);
      await tester.enterText(champ, 'jodo');
      await tester.pumpAndSettle();
      expect(find.text('Jodoigne'), findsOneWidget);
      expect(find.text('Dimanche en famille'), findsNothing);
      expect(drapeaux(), findsOneWidget);

      // La croix referme la recherche : tout revient.
      await tester.tap(find.byTooltip('Fermer la recherche'));
      await tester.pumpAndSettle();
      expect(find.byType(TablBarreRecherche), findsNothing);
      expect(find.text('Dimanche en famille'), findsOneWidget);
      expect(drapeaux(), findsNWidgets(6));
    });
  });

  testWidgets('une tête ou un pseudo touchés ouvrent toujours le profil ; '
      'la photo d’une adresse, sa publication', (tester) async {
    await mockNetworkImagesFor(() async {
      final service = await _ouvrir(tester, avecAbonnements: true);
      // La photo de Léa sur sa liste épinglée : son profil, pas la liste.
      final carte = find.ancestor(
        of: find.text('À Gand'),
        matching: find.byType(TablCarteListe),
      );
      await tester.tap(
        find.descendant(of: carte, matching: find.byType(TablAvatar)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EcranProfilAutre), findsOneWidget);
      expect(find.byType(EcranListe), findsNothing);
      await _fermerProfil(tester);

      // Sa liste ouverte : « Liste de léa » mène à son profil.
      await tester.tap(find.text('À Gand'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Liste de léa'));
      await tester.pumpAndSettle();
      expect(find.byType(EcranProfilAutre), findsOneWidget);
      await _fermerProfil(tester);

      // Une adresse : la tête de Léa, son profil ; la photo, sa
      // publication ; le reste, la page du restaurant.
      final adresse = find.byType(TablCarteAdresse);
      await tester.tap(
        find.descendant(of: adresse, matching: find.byType(TablAvatar)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EcranProfilAutre), findsOneWidget);
      expect(service.ouverts, isEmpty);
      await _fermerProfil(tester);
      await tester.tap(
        find.descendant(of: adresse, matching: find.byType(TablImageDeListe)),
      );
      await tester.tap(find.text('Bibo'));
      expect(service.ouverts, [('bibo', 'moment-bibo'), ('bibo', null)]);
    });
  });

  testWidgets('les listes automatiques : une ville a son drapeau, une '
      'cuisine non ; glisser le bloc passe de l’un à l’autre', (tester) async {
    await mockNetworkImagesFor(() async {
      await _ouvrir(tester);
      final bloc = find.byType(TablListesAutomatiques);
      expect(bloc, findsOneWidget);
      expect(
        find.descendant(of: bloc, matching: find.byType(TablDrapeau)),
        findsOneWidget,
      );
      expect(find.text('✦ 1 liste'), findsOneWidget);
      await tester.fling(find.text('Liège'), const Offset(-300, 0), 1200);
      await tester.pumpAndSettle();
      expect(find.text('Brasserie'), findsOneWidget);
      expect(
        find.descendant(of: bloc, matching: find.byType(TablDrapeau)),
        findsNothing,
      );
      expect(find.text('✦ 2 listes'), findsOneWidget);
      // Une cuisine s'ouvre comme une ville.
      await tester.tap(find.text('Brasserie'));
      await tester.pumpAndSettle();
      expect(find.byType(TablCarteAdresse), findsOneWidget);
    });
  });

  testWidgets('ma liste faite maison : « + » trouve aussi un restaurant où '
      'je ne suis jamais allé, jamais un lieu personnel', (tester) async {
    await mockNetworkImagesFor(() async {
      final annuaire = _Annuaire();
      final service = await _ouvrir(tester, annuaire: annuaire);
      await tester.tap(find.text('Dimanche en famille'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ajouter des restaurants'));
      await tester.pumpAndSettle();
      // Deux lettres : pas d'annuaire (chaque appel se paie).
      await tester.enterText(find.byType(TextField).last, 'Ch');
      await tester.pump(const Duration(milliseconds: 600));
      expect(annuaire.demandes, isEmpty);
      await tester.enterText(find.byType(TextField).last, 'Chez');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(annuaire.demandes, ['Chez']);
      expect(find.text('Autres restaurants'), findsOneWidget);
      expect(find.text('Chez moi'), findsNothing);
      await tester.tap(find.text('Chez Léon'));
      await tester.pumpAndSettle();
      // Coché en haut, plus parmi les autres.
      expect(find.text('Chez Léon'), findsOneWidget);
      expect(find.text('Autres restaurants'), findsNothing);
      await tester.tap(find.text('Ajouter · 1'));
      await tester.pumpAndSettle();
      expect(
        [for (final r in service.modifiees.last.restaurants) r.restaurantId],
        ['bibo', 'tuttara', 'trouve-Chez Léon'],
      );
    });
  });

  testWidgets('Changer les photos : une photo du téléphone devient la grande ; '
      'fermée sans enregistrer, elle repart du stockage', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await mockNetworkImagesFor(() async {
      final service = await _ouvrir(
        tester,
        choisirPhotos: (_) async => [
          Uint8List.fromList([1, 2, 3]),
        ],
      );
      await tester.tap(find.text('Dimanche en famille'));
      await tester.pumpAndSettle();
      Future<void> ouvrirChoix() async {
        await tester.tap(find.byTooltip('Plus'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Changer les photos'));
        await tester.pumpAndSettle();
      }

      const premiere = '${prefixeCouverture}moi/l1/telephone-1.jpg';
      const seconde = '${prefixeCouverture}moi/l1/telephone-2.jpg';
      await ouvrirChoix();
      await tester.tap(find.text('Une photo du téléphone'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('p2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(service.choisies['l1'], [premiere, 'p2']);
      expect(service.retirees, isEmpty);

      // Une autre, puis la feuille fermée : elle repart.
      await ouvrirChoix();
      await tester.tap(find.text('Une photo du téléphone'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Photos de la liste'))).pop();
      await tester.pumpAndSettle();
      expect(service.retirees, [seconde]);
    });
  });
}
