import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_image_mock/network_image_mock.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/ecran_profil_autre.dart';
import 'package:app/ecrans/feuille_restaurant.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/navigation/mon_profil.dart';
import '../services/services_simules.dart';

class _FauxSouvenirService extends SouvenirServiceSimule {
  _FauxSouvenirService(
    this.moments, {
    this.etendus = const [],
    this.toutes = const [],
  });

  final List<SouvenirFeed> moments;

  /// Toutes les visites, quand il y en a plus que de moments chargés.
  final List<SouvenirFeed> toutes;
  int toutesDemandees = 0;

  /// Les publications du réseau étendu que je peux voir.
  final List<SouvenirFeed> etendus;
  final List<String> etendusDemandes = [];
  final List<String> restaurantsDemandes = [];
  final List<(String, bool)> envies = [];

  @override
  Future<List<SouvenirFeed>> souvenirsDuRestaurant(String restaurantId) async {
    restaurantsDemandes.add(restaurantId);
    return moments;
  }

  @override
  Future<List<SouvenirFeed>> visitesDuRestaurant(String restaurantId) async {
    toutesDemandees++;
    return toutes;
  }

  @override
  Future<List<SouvenirFeed>> souvenirsDuReseauEtendu(
    String restaurantId,
  ) async {
    etendusDemandes.add(restaurantId);
    return etendus;
  }

  @override
  Future<void> basculerEnvie(
    String restaurantId, {
    required bool envie,
  }) async => envies.add((restaurantId, envie));
}

/// Demander un avis : rien n'est envoyé.
class _FauxAvis implements AvisService {
  @override
  Future<void> demander({
    required String restaurantId,
    required List<String> destinataireIds,
    required String message,
  }) async {}

  @override
  Future<void> repondre(
    String demandeId,
    ReponseAvis reponse, {
    String? mot,
  }) async {}
}

/// Trois comptes que je suis ; Ana et Léa me suivent aussi.
class _Abonnements extends AbonnementServiceSimule {
  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async {
    ProfilPublic p(String id, String pseudo, {bool meSuit = false}) =>
        ProfilPublic(
          id: id,
          pseudo: pseudo,
          statut: StatutAbonnement.abonne,
          meSuit: meSuit,
        );
    return (
      abonnes: const <ProfilPublic>[],
      abonnements: [
        p('t', 'Tom'),
        p('l', 'Léa', meSuit: true),
        p('a', 'Ana', meSuit: true),
      ],
    );
  }
}

/// Ce que l'app sait de l'adresse, et ce qu'on lui répond.
class _FausseFiche extends FicheRestaurantServiceSimule {
  _FausseFiche({
    this.comptes = const ComptesInfos(),
    this.reponse,
    this.places = const [],
    this.decouverteLue,
    this.decouverteEnPanne = false,
    this.chiffres = const [],
  });

  final ComptesInfos comptes;
  final ReponseInfos? reponse;
  final List<PlaceRestaurant> places;
  final Decouverte? decouverteLue;
  final bool decouverteEnPanne;
  final List<ChiffresRestaurant> chiffres;
  final List<ReponseInfos> envoyees = [];
  final List<({String restaurant, String a, QuandProposition quand})>
  propositions = [];

  @override
  Future<void> proposer(
    String restaurantId, {
    required List<String> a,
    required QuandProposition quand,
  }) async => propositions.add((
    restaurant: restaurantId,
    a: a.join(','),
    quand: quand,
  ));

  @override
  Future<ComptesInfos> infos(String restaurantId) async => comptes;
  @override
  Future<ReponseInfos?> maReponse(String restaurantId) async => reponse;
  @override
  Future<void> repondre(String restaurantId, ReponseInfos reponse) async =>
      envoyees.add(reponse);
  @override
  Future<List<PlaceRestaurant>> classement(String restaurantId) async => places;
  @override
  Future<Decouverte?> decouverte(String restaurantId) async {
    if (decouverteEnPanne) throw Exception('hors ligne');
    return decouverteLue;
  }

  @override
  Future<List<ChiffresRestaurant>> restaurantsDeMesAbonnements() async =>
      chiffres;
}

/// La ligne « Découvert par » de la fiche, ou `null` s'il n'y en a pas.
TablDecouvertPar? _decouvertPar(WidgetTester tester) => tester
    .widgetList<TablDecouvertPar>(find.byType(TablDecouvertPar))
    .firstOrNull;

final _cetteAnnee = DateTime.now().year;

SouvenirFeed _moment(
  String id,
  String auteur,
  DateTime date, {
  Emotion? emotion = Emotion.coupDeCoeur,
  bool moi = false,
  Map<String, int> notes = const {},
}) => SouvenirFeed(
  id: id,
  photoUrl: null,
  legende: null,
  restaurantNom: 'Como en Casa',
  ville: 'Liège',
  moment: 'soir',
  dateVisite: date,
  auteurPseudo: moi ? 'clem' : auteur,
  auteurId: moi ? 'moi' : auteur,
  nombreReactions: 0,
  nombreCommentaires: 0,
  emotion: emotion,
  estAMoi: moi,
  notes: notes,
  restaurantId: 'r1',
);

Future<void> _ouvrir(
  WidgetTester tester,
  _FauxSouvenirService service, {
  String? restaurantId = 'r1',
  Future<String> Function()? entrerDansTabl,
  String sousTitre = 'Végétarien · Rue Hors-Château 76, Liège',
  String nom = 'Como en Casa',
  double? latitude,
  double? longitude,
  AvisService? avisService,
  AbonnementService? abonnementService,
  int personnesReseauEtendu = 0,
  ThemeData? theme,
  FicheRestaurantService fiche = const FicheRestaurantServiceSimule(),
  PartageService partage = const PartageServiceSimule(),
  bool estEnvie = false,
  bool attendre = true,
  String? momentAOuvrir,
  MonProfil? monProfil,
}) async {
  tester.view.physicalSize = const Size(1000, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await mockNetworkImagesFor(() async {
    // Les services au-dessus de l'app, comme TablApp : les pages
    // ouvertes par-dessus la fiche (un profil) les trouvent aussi.
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(ficheRestaurant: fiche, partage: partage),
        monProfil: monProfil,
        child: MaterialApp(
          theme: theme ?? TablTheme.charte(),
          home: FicheRestaurant(
            momentAOuvrir: momentAOuvrir,
            nom: nom,
            sousTitre: sousTitre,
            latitude: latitude,
            longitude: longitude,
            restaurantId: restaurantId,
            abonnementService: abonnementService,
            avisService: avisService,
            personnesReseauEtendu: personnesReseauEtendu,
            souvenirService: service,
            entrerDansTabl: entrerDansTabl,
            estEnvie: estEnvie,
          ),
        ),
      ),
    );
    if (attendre) await tester.pumpAndSettle();
  });
}

/// Ce que le cercle a laissé : trois plats, dont deux qui se ressemblent.
List<SouvenirFeed> _momentsNotes() => [
  _moment(
    '3',
    'Emma',
    DateTime(_cetteAnnee, 1, 3),
    emotion: Emotion.inoubliable,
    notes: {'cuisine': 5, 'service': 4, 'plat:Côte de porc': 5},
  ),
  _moment(
    '2',
    'Emma',
    DateTime(_cetteAnnee - 1, 6, 3),
    emotion: Emotion.bof,
    notes: {'plat:Côtes de porc': 4},
  ),
  _moment(
    '1',
    'Thomas',
    DateTime(_cetteAnnee - 2, 9, 12),
    notes: {'plat:Parking': 2},
  ),
];

void main() {
  testWidgets('ouverte depuis la photo d’une liste : la publication de la '
      'photo s’ouvre tout de suite, la fiche derrière', (tester) async {
    await _ouvrir(
      tester,
      _FauxSouvenirService(_momentsNotes()),
      momentAOuvrir: '2',
    );
    // En haut de l'écran : la publication d'Emma de l'an dernier, pas la
    // plus récente.
    final vues = find.byType(TablPublication).hitTestable();
    expect(vues, findsWidgets);
    final enHaut = vues.evaluate().reduce(
      (a, b) =>
          tester.getTopLeft(find.byWidget(a.widget)).dy <=
              tester.getTopLeft(find.byWidget(b.widget)).dy
          ? a
          : b,
    );
    final vue = find.byWidget(enHaut.widget);
    final p = enHaut.widget as TablPublication;
    expect(p.auteurPseudo, 'Emma');
    expect(p.dateLisible, isNot(contains('$_cetteAnnee')));
    Navigator.of(tester.element(vue)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(TablPublication), findsNothing);
    expect(find.byType(FicheRestaurant), findsOneWidget);
  });

  testWidgets('sans publication demandée : la fiche seule', (tester) async {
    await _ouvrir(tester, _FauxSouvenirService(_momentsNotes()));
    expect(find.byType(TablPublication), findsNothing);
  });

  testWidgets('une tête touchée ouvre son profil : dernières visites, '
      'auteur d’une publication, « Ici, c’est chez » ; la mienne, mon '
      'onglet Profil', (tester) async {
    var monOnglet = 0;
    void ouvrirOnglet() => monOnglet++;
    final monProfil = MonProfil()
      ..brancher(id: 'moi', ouvrirOnglet: ouvrirOnglet);
    await _ouvrir(
      tester,
      _FauxSouvenirService([
        ..._momentsNotes(),
        _moment('4', 'clem', DateTime(_cetteAnnee, 1, 1), moi: true),
      ]),
      abonnementService: _Abonnements(),
      monProfil: monProfil,
    );
    Future<void> fermerProfil() async {
      Navigator.of(tester.element(find.byType(EcranProfilAutre))).pop();
      await tester.pumpAndSettle();
    }

    final visites = find.byType(TablVisitesMenu);
    // Emma, la plus récente des autres.
    await tester.tap(
      find.descendant(of: visites, matching: find.byType(TablAvatar)).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(EcranProfilAutre), findsOneWidget);
    await fermerProfil();

    final publications = find.byType(TablPublicationsFiche);
    await tester.ensureVisible(publications);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: publications, matching: find.text('Thomas')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EcranProfilAutre), findsOneWidget);
    expect(find.byType(TablPublication), findsNothing);
    await fermerProfil();

    await tester.ensureVisible(find.text('ICI, C’EST CHEZ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ICI, C’EST CHEZ'));
    await tester.pumpAndSettle();
    expect(find.byType(EcranProfilAutre), findsOneWidget);
    await fermerProfil();

    // Ma tête, dans les dernières visites : mon onglet Profil.
    await tester.ensureVisible(visites);
    await tester.pumpAndSettle();
    final miennes = tester.widget<TablVisitesMenu>(visites).visites;
    final rang = miennes.indexWhere((v) => v.pseudo == 'Vous');
    expect(rang, isNonNegative);
    await tester.tap(
      find.descendant(of: visites, matching: find.byType(TablAvatar)).at(rang),
    );
    await tester.pumpAndSettle();
    expect(monOnglet, 1);
    expect(find.byType(EcranProfilAutre), findsNothing);
  });

  testWidgets('le menu : le nom, la note de l\'année et ses catégories', (
    tester,
  ) async {
    final service = _FauxSouvenirService(_momentsNotes());
    await _ouvrir(tester, service);

    expect(service.restaurantsDemandes, ['r1']);
    expect(find.text('Como en Casa'), findsOneWidget);
    expect(find.text('VÉGÉTARIEN · LIÈGE'), findsOneWidget);
    // Cette année, 🤩 : 5 ; toutes années, 5, 😕 2 et 😍 4.
    expect(find.text('NOTE $_cetteAnnee'), findsOneWidget);
    expect(find.text('5,0'), findsWidgets);
    expect(find.text('Toutes années 3,7 · 3 avis'), findsOneWidget);
    expect(find.text('Cuisine'), findsOneWidget);
    expect(find.text('Service'), findsOneWidget);
    // Une catégorie que personne n'a notée n'est pas montrée.
    expect(find.text('Ambiance'), findsNothing);
  });

  testWidgets('ce qui ressort défile, et s\'ouvre sur tout ce qui a été noté', (
    tester,
  ) async {
    await _ouvrir(tester, _FauxSouvenirService(_momentsNotes()));

    expect(find.text('CE QUI RESSORT'), findsOneWidget);
    expect(find.text('Côte de porc'), findsOneWidget);
    expect(find.text('Côtes de porc'), findsNothing);

    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Côte de porc').evaluate().isEmpty) break;
    }
    expect(find.text('Côte de porc'), findsNothing);
    expect(find.text('Côtes de porc'), findsOneWidget);

    await tester.tap(find.text('Voir les 3'));
    await tester.pumpAndSettle();

    final feuille = find.byType(BottomSheet);
    expect(
      find.descendant(of: feuille, matching: find.text('Ce qui ressort')),
      findsOneWidget,
    );
    // Chacun sa ligne : « Côte de porc » et « Côtes de porc » ne sont
    // jamais regroupés.
    for (final plat in ['Côte de porc', 'Côtes de porc', 'Parking']) {
      expect(
        find.descendant(of: feuille, matching: find.text(plat)),
        findsOneWidget,
      );
    }
  });

  testWidgets('toucher la carte qui défile ouvre aussi la liste', (
    tester,
  ) async {
    await _ouvrir(tester, _FauxSouvenirService(_momentsNotes()));

    await tester.tap(find.text('Côte de porc'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(TablLignePlat), findsNWidgets(4));
  });

  testWidgets('dernières visites, publications et habitués', (tester) async {
    await _ouvrir(tester, _FauxSouvenirService(_momentsNotes()));

    expect(find.text('DERNIÈRES VISITES'), findsOneWidget);
    final visites = tester.widget<TablVisitesMenu>(
      find.byType(TablVisitesMenu),
    );
    // La plus récente d'abord.
    expect(
      [for (final v in visites.visites) v.pseudo],
      ['Emma', 'Emma', 'Thomas'],
    );
    expect(find.textContaining('Publications'), findsOneWidget);
    expect(find.byType(TablSceauNote), findsNWidgets(3));
    expect(find.text('ICI, C’EST CHEZ'), findsOneWidget);
    expect(find.textContaining('depuis'), findsOneWidget);
    expect(find.byType(TablProchesFiche), findsOneWidget);
    expect(find.text('proches y sont allés'), findsOneWidget);
    expect(find.text('1 habitué'), findsOneWidget);
  });

  testWidgets('un restaurant très fréquenté : toutes les visites comptent, '
      'pas seulement les derniers moments chargés', (tester) async {
    final toutes = [
      for (var i = 0; i < 80; i++)
        _moment('v$i', 'Proche${i % 30}', DateTime(_cetteAnnee, 1, 1)),
    ];
    final service = _FauxSouvenirService(
      toutes.take(nombreMaxSouvenirsCharges).toList(),
      toutes: toutes,
    );
    await _ouvrir(tester, service);
    expect(service.toutesDemandees, 1);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('80 avis'), findsOneWidget);

    // Ailleurs, rien de plus n'est lu.
    await tester.pumpWidget(const SizedBox());
    final petit = _FauxSouvenirService(_momentsNotes());
    await _ouvrir(tester, petit);
    expect(petit.toutesDemandees, 0);
  });

  testWidgets('une fiche courte : la barre reste en bas de l\'écran', (
    tester,
  ) async {
    await _ouvrir(tester, _FauxSouvenirService(const []));
    expect(find.text('Personne n\'y est encore allé.'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.byType(TablBarreFiche)).dy,
      greaterThan(3100),
    );
  });

  testWidgets('un seul proche : « son avis »', (tester) async {
    await _ouvrir(
      tester,
      _FauxSouvenirService([_moment('1', 'Emma', DateTime(_cetteAnnee))]),
      avisService: _FauxAvis(),
    );
    expect(find.text('Demander son avis'), findsOneWidget);
  });

  testWidgets('les proches qui y sont allés, en liste', (tester) async {
    await _ouvrir(tester, _FauxSouvenirService(_momentsNotes()));

    await tester.tap(find.text('proches y sont allés'));
    await tester.pumpAndSettle();

    expect(find.text('Qui y est allé'), findsOneWidget);
    expect(find.text('2 fois'), findsOneWidget);
    expect(find.text('Une fois'), findsOneWidget);
  });

  group('enregistré depuis une publication', () {
    const tiktok = _PartageAvecSource(
      PublicationPartagee(
        url: 'https://www.tiktok.com/@bibo/video/1',
        plateforme: PlateformePublication.tiktok,
      ),
    );

    testWidgets('« Voir sur TikTok » en haut', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(const []),
        partage: tiktok,
        estEnvie: true,
      );
      expect(find.text('Voir sur TikTok'), findsOneWidget);
    });

    testWidgets('retiré des enregistrements : le lien part avec', (
      tester,
    ) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(const []),
        partage: tiktok,
        estEnvie: true,
      );
      await tester.tap(find.text('Enregistré'));
      await tester.pumpAndSettle();
      expect(find.text('Voir sur TikTok'), findsNothing);
    });

    testWidgets('enregistré à la main : pas de lien', (tester) async {
      await _ouvrir(tester, _FauxSouvenirService(const []), estEnvie: true);
      expect(find.textContaining('Voir sur'), findsNothing);
    });
  });

  testWidgets('la fiche se dessine aussi la nuit', (tester) async {
    await _ouvrir(
      tester,
      _FauxSouvenirService(_momentsNotes()),
      theme: TablTheme.nuit(),
    );
    expect(tester.takeException(), isNull);
    final nom = tester.widget<Text>(find.text('Como en Casa'));
    expect(nom.style?.color, TablCouleurs.nuit.texte);
  });

  testWidgets('lieu de l\'annuaire : aucun avis, « Enregistrer » le fait '
      'entrer', (tester) async {
    final service = _FauxSouvenirService([]);
    var entrees = 0;
    await _ouvrir(
      tester,
      service,
      restaurantId: null,
      entrerDansTabl: () async {
        entrees++;
        return 'nouveau';
      },
    );

    expect(service.restaurantsDemandes, isEmpty);
    // Pas encore dans Tabl : personne n'a pu y publier, la découverte est
    // à prendre.
    expect(find.text('Personne n\'y est encore allé.'), findsOneWidget);
    expect(_decouvertPar(tester)!.libre, isTrue);
    expect(find.textContaining('Publications'), findsNothing);

    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(entrees, 1);
    expect(service.envies, [('nouveau', true)]);
    expect(find.text('Enregistré'), findsOneWidget);

    await tester.tap(find.text('Enregistré'));
    await tester.pumpAndSettle();

    expect(service.envies.last, ('nouveau', false));
    expect(find.text('Enregistrer'), findsOneWidget);
  });

  group('« Découvert par »', () {
    testWidgets('personne n\'y a publié de moment : la place est libre, et '
        'le menu invite à être le premier', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(const []),
        fiche: _FausseFiche(),
      );

      final ligne = _decouvertPar(tester)!;
      expect(ligne.libre, isTrue);
      expect(
        (ligne.debut, ligne.nom, ligne.fin),
        ('Découvert par ', 'vous', ' ?'),
      );
      expect(find.text('Personne n\'y est encore allé.'), findsOneWidget);
      expect(
        find.text(
          'Publiez le premier moment sur Tabl : la découverte sera à votre nom.',
        ),
        findsOneWidget,
      );
      expect(find.text('Ajouter mon moment ici'), findsOneWidget);
    });

    testWidgets('la personne venue la première, avec sa photo et le mois', (
      tester,
    ) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(_momentsNotes()),
        fiche: _FausseFiche(
          decouverteLue: const Decouverte(
            annee: 2026,
            mois: 3,
            personneId: 'Emma',
            pseudo: 'Emma',
          ),
        ),
      );

      final ligne = _decouvertPar(tester)!;
      expect((ligne.nom, ligne.fin), ('Emma', ' · mars 2026'));
      expect(ligne.personne?.pseudo, 'Emma');
      expect(ligne.libelle, 'Découvert par Emma en mars 2026');
      expect(find.text('Ajouter mon moment ici'), findsNothing);
    });

    testWidgets('quelqu\'un que je ne peux pas voir : Tabl, sans nom ; le '
        'menu propose quand même d\'ajouter mon moment', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(const []),
        fiche: _FausseFiche(decouverteLue: const Decouverte(annee: 2026)),
      );

      final ligne = _decouvertPar(tester)!;
      expect(
        (ligne.debut, ligne.nom, ligne.fin),
        ('Découvert sur Tabl', null, ' · 2026'),
      );
      expect(ligne.personne, isNull);
      expect(
        find.text('Aucun de vos abonnements n\'y est encore allé.'),
        findsOneWidget,
      );
      expect(find.text('Ajouter mon moment ici'), findsOneWidget);
    });

    testWidgets('illisible : pas de ligne, la fiche s\'en passe', (
      tester,
    ) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(_momentsNotes()),
        fiche: _FausseFiche(decouverteEnPanne: true),
      );

      expect(_decouvertPar(tester), isNull);
      expect(find.text('Como en Casa'), findsOneWidget);
    });
  });

  group('les badges', () {
    /// Dix restaurants de mes abonnements, et celui de la fiche ([ici]).
    List<ChiffresRestaurant> reseau(ChiffresRestaurant ici) => [
      ici,
      for (var i = 0; i < 10; i++)
        ChiffresRestaurant(
          restaurantId: 'autre$i',
          venus: 3,
          revenus: 0,
          ressentis: const ['🙂', '🙂', '🙂'],
        ),
    ];

    testWidgets('mieux noté et on y revient : un dans chaque coin ; les '
        'toucher les explique', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(_momentsNotes()),
        fiche: _FausseFiche(
          chiffres: reseau(
            const ChiffresRestaurant(
              restaurantId: 'r1',
              venus: 4,
              revenus: 3,
              ressentis: ['🤩', '🤩', '😍'],
            ),
          ),
        ),
      );

      final badges = tester
          .widgetList<TablBadgeFiche>(find.byType(TablBadgeFiche))
          .toList();
      expect([for (final b in badges) b.haut], ['MIEUX NOTÉ', 'ON Y REVIENT']);
      expect(
        tester.getCenter(find.byWidget(badges.first)).dx,
        lessThan(tester.getCenter(find.byWidget(badges.last)).dx),
      );

      await tester.tap(find.byWidget(badges.first));
      await tester.pumpAndSettle();
      expect(find.text('Mieux noté'), findsOneWidget);
      expect(
        find.text('3 des 4 abonnements venus ici y sont retournés.'),
        findsOneWidget,
      );
    });

    testWidgets('pas assez à comparer : aucun badge', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(_momentsNotes()),
        fiche: _FausseFiche(
          chiffres: const [
            ChiffresRestaurant(
              restaurantId: 'r1',
              venus: 4,
              revenus: 3,
              ressentis: ['🤩', '🤩', '😍'],
            ),
          ],
        ),
      );

      expect(find.byType(TablBadgeFiche), findsNothing);
    });
  });

  group('« On y va ? »', () {
    testWidgets('propose à ceux qu\'on choisit, pour quand on veut', (
      tester,
    ) async {
      final fiche = _FausseFiche();
      await _ouvrir(
        tester,
        _FauxSouvenirService([_moment('1', 'Emma', DateTime(2026, 10, 3))]),
        fiche: fiche,
        abonnementService: _Abonnements(),
      );

      // Les têtes de ceux à qui le proposer, dans la barre.
      final barre = tester.widget<TablBarreFiche>(find.byType(TablBarreFiche));
      expect([for (final v in barre.visages) v.pseudo], ['Ana', 'Léa']);

      await tester.tap(find.text('On y va ?'));
      await tester.pumpAndSettle();
      expect(find.text('Como en Casa, avec qui ?'), findsOneWidget);
      expect(find.text('Choisissez au moins une personne'), findsOneWidget);

      await tester.tap(find.text('Tom'));
      await tester.tap(find.text('Léa'));
      await tester.tap(find.text('Demain'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Proposer · demain'));
      await tester.pumpAndSettle();

      expect(fiche.propositions, [
        (restaurant: 'r1', a: 'l,t', quand: QuandProposition.demain),
      ]);
      expect(find.text('Proposé à Léa et Tom.'), findsOneWidget);
    });

    testWidgets('sans personne à qui le proposer : on le dit', (tester) async {
      await _ouvrir(tester, _FauxSouvenirService([]), fiche: _FausseFiche());
      await tester.tap(find.text('On y va ?'));
      await tester.pumpAndSettle();
      expect(
        find.text('Suivez quelqu\'un pour lui proposer une adresse.'),
        findsOneWidget,
      );
    });
  });

  group('le chargement', () {
    testWidgets('rien ne tourne : la note monte de zéro', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(_momentsNotes()),
        attendre: false,
      );
      expect(find.byType(TablChargementLune), findsNothing);
      expect(find.text('0,0'), findsOneWidget);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final enRoute = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .whereType<String>();
      expect(enRoute, isNot(contains('5,0')));

      await tester.pumpAndSettle();
      expect(find.text('5,0'), findsWidgets);
      expect(find.text('0,0'), findsNothing);
    });

    testWidgets('moins d\'animations : les notes sont là tout de suite', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _ouvrir(
        tester,
        _FauxSouvenirService(_momentsNotes()),
        attendre: false,
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('5,0'), findsWidgets);
    });
  });

  group('ce qu\'on y a vu', () {
    testWidgets('le prix et les infos sûres, tout en liste', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(_momentsNotes()),
        fiche: _FausseFiche(
          comptes: const ComptesInfos(
            cases: {
              InfoRestaurant.terrasse: CompteInfo(oui: 12, sur: 20),
              // 50 sur 1 000 : la part est trop faible.
              InfoRestaurant.menuEnfant: CompteInfo(oui: 50, sur: 1000),
            },
            prix: {2: 5, 3: 1},
          ),
        ),
      );
      expect(find.text('Terrasse'), findsOneWidget);
      expect(find.text('Menu enfant'), findsNothing);
      expect(find.text('15–25 €'), findsOneWidget);

      await tester.tap(find.text('Terrasse'));
      await tester.pumpAndSettle();
      expect(find.text('Vu sur place'), findsOneWidget);
      // Jamais combien l'ont vue.
      expect(find.textContaining('personnes sur'), findsNothing);
    });

    testWidgets('y être allé : « Pas d\'accord » sur une info, puis le '
        'retirer', (tester) async {
      final fiche = _FausseFiche(
        comptes: const ComptesInfos(
          cases: {InfoRestaurant.terrasse: CompteInfo(oui: 12, sur: 20)},
        ),
        // Déjà dit ce que j'y ai vu, après ma visite.
        reponse: ReponseInfos(prix: 2, reponduLe: DateTime(_cetteAnnee, 2, 2)),
      );
      await _ouvrir(
        tester,
        _FauxSouvenirService([
          ..._momentsNotes(),
          _moment('moi', '', DateTime(_cetteAnnee, 2, 1), moi: true),
        ]),
        fiche: fiche,
      );
      await tester.tap(find.text('Terrasse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terrasse').last);
      await tester.pumpAndSettle();
      expect(find.text('Je confirme'), findsOneWidget);

      await tester.tap(find.text('Pas d\u2019accord'));
      await tester.pumpAndSettle();
      expect(fiche.envoyees.last.contre, {InfoRestaurant.terrasse});
      expect(fiche.envoyees.last.prix, 2);
      expect(find.text('Merci, c\'est noté'), findsOneWidget);
      expect(find.text('Vous n\u2019êtes pas d\u2019accord'), findsOneWidget);

      // Le retoucher le retire.
      await tester.tap(find.text('Terrasse').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pas d\u2019accord'));
      await tester.pumpAndSettle();
      expect(fiche.envoyees.last.contre, isEmpty);
      expect(find.text('Vous n\u2019êtes pas d\u2019accord'), findsNothing);
    });

    testWidgets('sans y être allé : on lit, sans donner d\'avis', (
      tester,
    ) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(_momentsNotes()),
        fiche: _FausseFiche(
          comptes: const ComptesInfos(
            cases: {InfoRestaurant.terrasse: CompteInfo(oui: 12, sur: 20)},
          ),
        ),
      );
      await tester.tap(find.text('Terrasse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terrasse').last);
      await tester.pumpAndSettle();
      expect(find.text('Je confirme'), findsNothing);
    });

    testWidgets('rien de sûr : rien n\'est dit', (tester) async {
      await _ouvrir(tester, _FauxSouvenirService(_momentsNotes()));
      expect(find.byType(TablPrixEtInfosFiche), findsNothing);
    });
  });

  testWidgets('la place de chacun dans toute l\'app', (tester) async {
    await _ouvrir(
      tester,
      _FauxSouvenirService([
        ..._momentsNotes(),
        _moment('moi', '', DateTime(_cetteAnnee, 2, 1), moi: true),
      ]),
      fiche: _FausseFiche(
        places: const [
          PlaceRestaurant(
            personneId: 'Emma',
            moi: false,
            rang: 2,
            jusqua: 2,
            total: 100,
          ),
          PlaceRestaurant(
            personneId: 'moi',
            moi: true,
            rang: 18,
            jusqua: 20,
            total: 100,
          ),
        ],
      ),
    );
    expect(find.text('2e · Top 2 %'), findsOneWidget);
    expect(find.text('18e · Top 20 %'), findsOneWidget);
    expect(find.text('sur 100 personnes'), findsOneWidget);
    expect(find.text('Top 20 %'), findsOneWidget);
  });

  group('le formulaire', () {
    List<SouvenirFeed> avecMoi() => [
      ..._momentsNotes(),
      _moment('moi', '', DateTime(_cetteAnnee, 2, 1), moi: true),
    ];

    testWidgets('pas demandé à qui n\'y est pas allé', (tester) async {
      await _ouvrir(tester, _FauxSouvenirService(_momentsNotes()));
      expect(find.text('Vous y étiez comment ?'), findsNothing);
    });

    testWidgets('ni à qui a répondu depuis sa dernière visite', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(avecMoi()),
        fiche: _FausseFiche(
          reponse: ReponseInfos(
            prix: 2,
            reponduLe: DateTime(_cetteAnnee, 2, 2),
          ),
        ),
      );
      expect(find.text('Vous y étiez comment ?'), findsNothing);
    });

    testWidgets('deux étapes, « Merci ! », puis il se replie ; avec qui on y '
        'était n\'est pas envoyé', (tester) async {
      final fiche = _FausseFiche();
      await _ouvrir(tester, _FauxSouvenirService(avecMoi()), fiche: fiche);

      await tester.tap(find.text('15–25 €'));
      await tester.tap(find.text('Avec des enfants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      // Les cases de cette visite d'abord.
      expect(find.text('Pour votre visite'), findsOneWidget);
      expect(find.text('Terrasse'), findsNothing);
      await tester.tap(find.text('Menu enfant'));
      await tester.tap(find.text('Vegan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pump();
      await tester.pump();

      final envoyee = fiche.envoyees.single;
      expect(envoyee.prix, 2);
      expect(envoyee.vues, {InfoRestaurant.menuEnfant, InfoRestaurant.vegan});
      expect(envoyee.montrees, contains(InfoRestaurant.chaiseHaute));
      expect(envoyee.montrees, isNot(contains(InfoRestaurant.terrasse)));

      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('Merci !'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect(find.text('Merci !'), findsNothing);
      expect(find.text('Vous y étiez comment ?'), findsNothing);
    });

    testWidgets('« Voir d\'autres infos » montre le reste', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService(avecMoi()),
        fiche: _FausseFiche(),
      );
      await tester.tap(find.text('Passer'));
      await tester.pumpAndSettle();
      expect(find.text('Cochez au moins une case'), findsOneWidget);
      expect(find.text('Boucle auditive'), findsNothing);
      await tester.tap(find.text('Voir d\'autres infos'));
      await tester.pumpAndSettle();
      expect(find.text('Boucle auditive'), findsOneWidget);
    });
  });

  group('Itinéraire', () {
    final lancements = <String>[];

    setUp(() {
      lancements.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/url_launcher'),
            (appel) async {
              if (appel.method == 'launch') {
                lancements.add((appel.arguments as Map)['url'] as String);
              }
              return true;
            },
          );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/url_launcher'),
            null,
          );
    });

    testWidgets('part des coordonnées quand on les a', (tester) async {
      await _ouvrir(
        tester,
        _FauxSouvenirService([]),
        latitude: 50.64,
        longitude: 5.57,
      );

      await tester.tap(find.text('Liège · Rue Hors-Château 76').first);
      await tester.pumpAndSettle();

      expect(lancements.single, contains('50.64'));
      expect(lancements.single, contains('5.57'));
    });

    testWidgets('sans coordonnées : le nom et l\'adresse', (tester) async {
      await _ouvrir(tester, _FauxSouvenirService([]));

      await tester.tap(find.text('Itinéraire').first);
      await tester.pumpAndSettle();

      final lien = Uri.parse(lancements.single);
      expect(
        lien.queryParameters['destination'],
        'Como en Casa, Rue Hors-Château 76, Liège',
      );
    });

    testWidgets('masqué quand on ne sait rien pour y aller', (tester) async {
      await _ouvrir(tester, _FauxSouvenirService([]), nom: '', sousTitre: '');
      expect(find.text('Itinéraire'), findsNothing);
    });
  });

  group('une adresse du réseau étendu', () {
    testWidgets('ses publications publiques font la fiche ; les autres '
        'restent un nombre', (tester) async {
      final service = _FauxSouvenirService(
        const [],
        etendus: [
          _moment(
            'e1',
            'Léa',
            DateTime(_cetteAnnee, 2, 3),
            emotion: Emotion.inoubliable,
            notes: {'cuisine': 5, 'plat:Ris de veau': 5},
          ),
        ],
      );
      await _ouvrir(
        tester,
        service,
        personnesReseauEtendu: 3,
        avisService: _FauxAvis(),
      );

      expect(service.etendusDemandes, ['r1']);
      expect(find.text('NOTE $_cetteAnnee'), findsOneWidget);
      expect(find.text('Ris de veau'), findsWidgets);
      expect(find.textContaining('Publications'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TablProchesFiche),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        find.text('personnes de votre réseau étendu y sont allées'),
        findsOneWidget,
      );
      // Demander un avis, c'est à ses abonnements.
      expect(find.text('Demander leur avis'), findsNothing);
    });

    testWidgets('aucune publication visible : le menu dit seulement combien '
        'y sont allés', (tester) async {
      final service = _FauxSouvenirService(const []);
      await _ouvrir(tester, service, personnesReseauEtendu: 2);

      expect(
        find.text(
          'Aucun de vos abonnements n\'y est encore allé. '
          '2 personnes de votre réseau étendu y sont allées.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Publications'), findsNothing);
    });

    testWidgets('ouverte d\'ailleurs que la carte : mes abonnements n\'y '
        'sont pas allés, ses publications publiques font quand même la '
        'fiche', (tester) async {
      final service = _FauxSouvenirService(
        const [],
        etendus: [
          _moment('e1', 'Léa', DateTime(_cetteAnnee, 2, 3)),
          _moment('e2', 'Léa', DateTime(_cetteAnnee, 1, 9)),
          _moment('e3', 'Noé', DateTime(_cetteAnnee, 1, 2)),
        ],
      );
      await _ouvrir(tester, service, avisService: _FauxAvis());

      expect(service.etendusDemandes, ['r1']);
      expect(find.textContaining('Publications'), findsOneWidget);
      expect(
        find.text('personnes de votre réseau étendu y sont allées'),
        findsOneWidget,
      );
      expect(find.text('Personne n\'y est encore allé.'), findsNothing);
    });

    testWidgets('une adresse de mon réseau ne demande rien au réseau étendu', (
      tester,
    ) async {
      final service = _FauxSouvenirService(_momentsNotes());
      await _ouvrir(tester, service);
      expect(service.etendusDemandes, isEmpty);
    });
  });
}

/// Mon enregistrement vient de [publication].
class _PartageAvecSource extends PartageServiceSimule {
  const _PartageAvecSource(this.publication);

  final PublicationPartagee publication;

  @override
  Future<PublicationPartagee?> source(String restaurantId) async => publication;
}
