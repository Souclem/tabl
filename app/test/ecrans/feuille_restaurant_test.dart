import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_image_mock/network_image_mock.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/feuille_restaurant.dart';
import '../services/services_simules.dart';

class _FauxSouvenirService extends SouvenirServiceSimule {
  _FauxSouvenirService(this.moments, {this.etendus = const []});

  final List<SouvenirFeed> moments;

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

class _FausseTableService extends TableServiceSimule {
  _FausseTableService(this.tables);

  final List<ResumeTable> tables;
  final List<({String table, String restaurant, String ville})> proposees = [];

  @override
  Future<List<ResumeTable>> mesTables() async => tables;

  @override
  Future<({PropositionTable proposition, bool dejaExistante})> proposer({
    required String tableId,
    required String nomRestaurant,
    required String ville,
  }) async {
    proposees.add((table: tableId, restaurant: nomRestaurant, ville: ville));
    return (
      proposition: PropositionTable(
        id: 'p1',
        restaurantId: 'r1',
        restaurantNom: nomRestaurant,
        ville: ville,
        proposePar: 'clem',
        parMoi: true,
        etatTexte: '',
        active: true,
        nombreGo: 0,
      ),
      dejaExistante: false,
    );
  }
}

const _tableDuMardi = ResumeTable(
  id: 't1',
  nom: 'Les mardis',
  emoji: '🍝',
  nombreMembres: 4,
  etatTexte: '',
  actionRequise: false,
);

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
  TableService? tableService,
  AvisService? avisService,
  int personnesReseauEtendu = 0,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(1000, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await mockNetworkImagesFor(() async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? TablTheme.charte(),
        home: FicheRestaurant(
          nom: nom,
          sousTitre: sousTitre,
          latitude: latitude,
          longitude: longitude,
          restaurantId: restaurantId,
          tableService: tableService,
          avisService: avisService,
          personnesReseauEtendu: personnesReseauEtendu,
          souvenirService: service,
          entrerDansTabl: entrerDansTabl,
        ),
      ),
    );
    await tester.pumpAndSettle();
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

    await tester.pump(const Duration(milliseconds: 3500));
    await tester.pumpAndSettle();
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
    expect(
      [for (final v in visites.visites) v.pseudo],
      ['Thomas', 'Emma', 'Emma'],
    );
    expect(find.textContaining('Publications'), findsOneWidget);
    expect(find.byType(TablSceauNote), findsNWidgets(3));
    expect(find.text('Ici, c\'est chez Emma'), findsOneWidget);
    expect(find.textContaining('2 visites depuis'), findsOneWidget);
    expect(find.text('2 proches y sont allés'), findsOneWidget);
    expect(find.text('dont 1 habitué'), findsOneWidget);
  });

  testWidgets('les proches qui y sont allés, en liste', (tester) async {
    await _ouvrir(tester, _FauxSouvenirService(_momentsNotes()));

    await tester.tap(find.text('2 proches y sont allés'));
    await tester.pumpAndSettle();

    expect(find.text('Qui y est allé'), findsOneWidget);
    expect(find.text('2 fois'), findsOneWidget);
    expect(find.text('Une fois'), findsOneWidget);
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
    expect(find.textContaining('Aucun de vos abonnements'), findsOneWidget);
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

  testWidgets('« On y va ? » propose à la Table choisie', (tester) async {
    final tables = _FausseTableService([_tableDuMardi]);
    await _ouvrir(
      tester,
      _FauxSouvenirService([_moment('1', 'Emma', DateTime(2026, 10, 3))]),
      tableService: tables,
    );

    expect(find.text('🍝'), findsOneWidget);
    await tester.tap(find.text('On y va ?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Les mardis'));
    await tester.pumpAndSettle();

    expect(tables.proposees, [
      (table: 't1', restaurant: 'Como en Casa', ville: 'Liège'),
    ]);
    expect(find.text('Proposé à Les mardis.'), findsOneWidget);
  });

  testWidgets('sans Table, l\'itinéraire prend la place de « On y va ? »', (
    tester,
  ) async {
    await _ouvrir(
      tester,
      _FauxSouvenirService([_moment('1', 'Emma', DateTime(2026, 10, 3))]),
      tableService: _FausseTableService(const []),
    );
    expect(find.text('On y va ?'), findsNothing);
    final barre = tester.widget<TablBarreFiche>(find.byType(TablBarreFiche));
    expect(barre.onYVa, isNull);
    expect(barre.onItineraire, isNotNull);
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

      await tester.tap(find.text('Rue Hors-Château 76, Liège').first);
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
        find.text('3 personnes de votre réseau étendu y sont allées'),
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

    testWidgets('une adresse de mon réseau ne demande rien au réseau étendu', (
      tester,
    ) async {
      final service = _FauxSouvenirService(_momentsNotes());
      await _ouvrir(tester, service);
      expect(service.etendusDemandes, isEmpty);
    });
  });
}
