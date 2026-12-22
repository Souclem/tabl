import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_image_mock/network_image_mock.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/ecran_abonnes.dart';
import 'package:app/ecrans/ecran_creer_instant.dart';
import 'package:app/ecrans/ecran_feed.dart';
import 'package:app/ecrans/ecran_profil_autre.dart';
import 'package:app/ecrans/ecran_viewer_instants.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

class _FauxSouvenirService extends SouvenirServiceSimule {
  final List<(String, bool)> appelsEnvie = [];

  @override
  Future<void> basculerEnvie(String restaurantId, {required bool envie}) async {
    appelsEnvie.add((restaurantId, envie));
  }

  _FauxSouvenirService({
    this.souvenirs = const [],
    this.erreur = false,
    this.erreurReaction = false,
  });

  final List<SouvenirFeed> souvenirs;
  final bool erreur;
  final bool erreurReaction;

  final List<(String, String?, String?)> appelsReaction = [];
  final List<String> tagsRetires = [];

  @override
  Future<void> retirerMonTag(String souvenirId) async =>
      tagsRetires.add(souvenirId);

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async =>
      souvenirs.where((s) => s.estAMoi).toList();
  @override
  Future<List<SouvenirFeed>> feed() async {
    if (erreur) throw Exception('erreur réseau');
    return souvenirs;
  }

  @override
  Future<void> reagir(
    String souvenirId, {
    required String? emoji,
    required String? avant,
  }) async {
    if (erreurReaction) throw Exception('erreur réseau');
    appelsReaction.add((souvenirId, emoji, avant));
  }
}

/// Le Fil d'hier, gardé sur le téléphone, puis le frais quand le test le
/// décide.
class _FilDejaVu extends SouvenirServiceSimule {
  _FilDejaVu({required this.avant, required this.frais});

  final List<SouvenirFeed> avant;
  final List<SouvenirFeed> frais;
  final _reponse = Completer<List<SouvenirFeed>>();

  void repondre() => _reponse.complete(frais);

  @override
  Future<List<SouvenirFeed>?> dejaVu(VueMoments vue) async =>
      vue == VueMoments.feed ? [...avant] : null;

  @override
  Future<List<SouvenirFeed>> feed() => _reponse.future;
}

/// Le premier Feed tout de suite, le suivant quand le test le décide.
class _FeedEnDeuxTemps extends _FauxSouvenirService {
  _FeedEnDeuxTemps({required List<SouvenirFeed> premier, required this.suite})
    : super(souvenirs: premier);

  final Future<List<SouvenirFeed>> suite;
  int lectures = 0;

  @override
  Future<List<SouvenirFeed>> feed() {
    lectures++;
    return lectures == 1 ? super.feed() : suite;
  }
}

/// Un Feed déjà vu sur ce téléphone, et la relecture quand le test le
/// décide.
class _FeedDejaVu extends _FauxSouvenirService {
  _FeedDejaVu({required this.connus, required this.suite});

  final List<SouvenirFeed> connus;
  final Future<List<SouvenirFeed>> suite;

  @override
  Future<List<SouvenirFeed>?> dejaVu(VueMoments vue) async =>
      vue == VueMoments.feed ? connus : null;

  @override
  Future<List<SouvenirFeed>> feed() => suite;
}

/// Faux [NotificationService] : les notifications à montrer, et combien
/// de fois on les a demandées.
class _FauxNotificationService
    with NouveautesParLaListe
    implements NotificationService {
  final List<NotificationTabl> notifications = [];
  int appels = 0;

  @override
  Future<({List<NotificationTabl> notifications, DateTime? vuesLe})>
  mesNotifications() async {
    appels++;
    return (notifications: [...notifications], vuesLe: null);
  }

  @override
  Future<void> marquerVues(DateTime moment) async {}
}

class _FauxAbonnementService extends AbonnementServiceSimule {
  _FauxAbonnementService({
    this.abonnements = const [],
    this.suggestionsProposees = const [],
  });

  final List<ProfilPublic> abonnements;
  final List<SuggestionAmi> suggestionsProposees;
  final List<String> suivis = [];
  final List<String> ecartes = [];

  @override
  Future<List<SuggestionAmi>> suggestions() async => suggestionsProposees;

  @override
  Future<void> ecarterSuggestion(String profilId) async {
    ecartes.add(profilId);
  }

  @override
  Future<ProfilVisite> profil(String id) async => ProfilVisite(
    id: id,
    pseudo: 'martin',
    estPrive: true,
    statut: StatutAbonnement.aucun,
  );

  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async =>
      (abonnes: <ProfilPublic>[], abonnements: abonnements);

  @override
  Future<bool> monProfilEstPrive() async => true;

  @override
  Future<StatutAbonnement> suivre(String suiviId) async {
    suivis.add(suiviId);
    return StatutAbonnement.abonne;
  }

  final List<String> bloques = [];

  @override
  Future<void> bloquer(String profilId) async => bloques.add(profilId);
}

/// Un Feed qui, comme la base, ne rend plus les moments des comptes
/// bloqués.
class _FeedSansBloques extends _FauxSouvenirService {
  _FeedSansBloques(this.abonnements, List<SouvenirFeed> souvenirs)
    : super(souvenirs: souvenirs);

  final _FauxAbonnementService abonnements;

  @override
  Future<List<SouvenirFeed>> feed() async => [
    for (final s in souvenirs)
      if (!abonnements.bloques.contains(s.auteurId)) s,
  ];
}

const _anna = SuggestionAmi(
  profil: ProfilPublic(
    id: 'anna-id',
    pseudo: 'anna',
    statut: StatutAbonnement.aucun,
    meSuit: true,
  ),
);

SouvenirFeed _souvenirDeTest({
  String id = '1',
  int nombreReactions = 0,
  String? maReaction,
  Map<String, int> reactionsParEmoji = const {},
  int nombreCommentaires = 0,
  List<PersonneQuiAime> premieresReactions = const [],
  PersonneQuiAime? monVisage,
  bool estAMoi = false,
  String? restaurantId = 'resto-1',
  String auteurPseudo = 'martin',
  String restaurantNom = 'Le Comptoir',
  List<PersonnePresente> presents = const [],
}) {
  return SouvenirFeed(
    id: id,
    photoUrl: null,
    legende: 'Onze petites assiettes.',
    restaurantNom: restaurantNom,
    ville: 'Paris',
    moment: 'soir',
    dateVisite: DateTime(2026, 8, 20),
    auteurPseudo: auteurPseudo,
    nombreReactions: nombreReactions,
    maReaction: maReaction,
    reactionsParEmoji: reactionsParEmoji,
    nombreCommentaires: nombreCommentaires,
    premieresReactions: premieresReactions,
    monVisage: monVisage,
    estAMoi: estAMoi,
    restaurantId: restaurantId,
    auteurId: estAMoi ? 'moi-id' : '$auteurPseudo-id',
    presents: presents,
  );
}

class _FauxInstantService extends InstantServiceSimule {
  _FauxInstantService({this.signauxParId = const {}});

  final Map<String, SignalInstants> signauxParId;

  /// Les publications demandées, appel par appel.
  final List<List<String>> appels = [];

  @override
  Future<Map<String, SignalInstants>> signaux(
    List<String> experienceIds,
  ) async {
    appels.add(experienceIds);
    return {
      for (final id in experienceIds)
        id: signauxParId[id] ?? SignalInstants.aucun,
    };
  }
}

/// Le Feed n'a plus de hauteur fixe par post (photo + texte + actions) :
/// la fenêtre de test par défaut (600 de haut) laisse les boutons du bas
/// hors-écran pour `tester.tap`. Une surface plus haute évite ça sans
/// dépendre de `ensureVisible` partout.
void _agrandirSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Les encarts fermés, retenus ici plutôt que sur l'appareil.
class _MemoireEncarts implements MemoireEncarts {
  final fermes_ = <String>[];
  @override
  Future<Set<String>> fermes() async => {...fermes_};
  @override
  Future<void> fermer(String id) async => fermes_.add(id);
}

void main() {
  testWidgets('taper sur l\'auteur ouvre son profil, pas sur le sien', (
    tester,
  ) async {
    _agrandirSurface(tester);
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(),
        child: MaterialApp(
          home: EcranFeed(
            souvenirService: _FauxSouvenirService(
              souvenirs: [_souvenirDeTest()],
            ),
            abonnementService: _FauxAbonnementService(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('martin'));
    await tester.pumpAndSettle();

    expect(find.byType(EcranProfilAutre), findsOneWidget);
    expect(find.text('Ce profil est privé'), findsOneWidget);
  });

  testWidgets('sa propre tête mène à l\'onglet Profil, pas à une page', (
    tester,
  ) async {
    _agrandirSurface(tester);
    var monProfil = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(
            souvenirs: [_souvenirDeTest(estAMoi: true, auteurPseudo: 'moi')],
          ),
          abonnementService: _FauxAbonnementService(),
          onMonProfil: () => monProfil++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('moi'));
    await tester.pumpAndSettle();

    expect(find.byType(EcranProfilAutre), findsNothing);
    expect(monProfil, 1);
  });

  testWidgets('feed vide : état vide avec bouton "Trouver des personnes"', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bientôt ici, des'), findsOneWidget);
    expect(find.text('Trouver des personnes'), findsOneWidget);
  });

  testWidgets('taper sur "Trouver des personnes" ouvre l\'écran Cercle', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // L'écran de test est petit : les débuts y défilent.
    await tester.ensureVisible(find.text('Trouver des personnes'));
    await tester.tap(find.text('Trouver des personnes'));
    await tester.pumpAndSettle();

    expect(find.byType(EcranAbonnes), findsOneWidget);
  });

  testWidgets('« Trouver des personnes » : toucher quelqu\'un ouvre '
      'son profil', (tester) async {
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(),
        child: MaterialApp(
          home: EcranFeed(
            souvenirService: _FauxSouvenirService(),
            abonnementService: _FauxAbonnementService(
              abonnements: const [
                ProfilPublic(
                  id: 'martin-id',
                  pseudo: 'martin',
                  statut: StatutAbonnement.abonne,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Trouver des personnes'));
    await tester.tap(find.text('Trouver des personnes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abonnements · 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('martin'));
    await tester.pumpAndSettle();

    expect(find.byType(EcranProfilAutre), findsOneWidget);
  });

  testWidgets('les encarts glissent de côté, dans les deux sens ; la croix '
      'en retire un pour de bon', (tester) async {
    _agrandirSurface(tester);
    // Léa et Hugo ont mangé chez Bibo cette semaine : le Top 3 du Fil,
    // et l'astuce du jour.
    final hier = DateTime.now().subtract(const Duration(days: 1));
    SouvenirFeed moment(String id, String auteur, String resto) => SouvenirFeed(
      id: id,
      photoUrl: null,
      legende: '',
      restaurantNom: resto,
      ville: 'Liège',
      moment: 'soir',
      dateVisite: hier,
      auteurPseudo: auteur,
      auteurId: '$auteur-id',
      restaurantId: resto,
      nombreReactions: 0,
      nombreCommentaires: 0,
    );
    final memoire = _MemoireEncarts();
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(
            souvenirs: [
              moment('1', 'lea', 'Bibo'),
              moment('2', 'hugo', 'Bibo'),
              moment('3', 'lea', 'Kumo'),
              moment('4', 'tom', 'Forno'),
              moment('5', 'hugo', 'Kumo'),
              moment('6', 'tom', 'Bibo'),
            ],
          ),
          abonnementService: _FauxAbonnementService(),
          memoireEncarts: memoire,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final carrousel = find.byType(TablPagesGlissantes);
    await tester.scrollUntilVisible(
      carrousel,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // Au milieu de l'écran, loin de la barre du haut.
    unawaited(
      Scrollable.ensureVisible(tester.element(carrousel), alignment: 0.5),
    );
    await tester.pumpAndSettle();
    final points = find.descendant(
      of: carrousel,
      matching: find.byType(TablIndicateurPage),
    );
    final total = tester.widget<TablIndicateurPage>(points).total;
    expect(total, greaterThanOrEqualTo(2));
    // L'encart à l'écran, lu à ses textes.
    String visible() => [
      for (final t in tester.widgetList<Text>(
        find.descendant(of: carrousel, matching: find.byType(Text)),
      ))
        t.data ?? '',
    ].join(' ');
    final premier = visible();

    // Vers la gauche : l'encart suivant ; vers la droite : retour.
    await tester.fling(carrousel, const Offset(-400, 0), 1500);
    await tester.pumpAndSettle();
    expect(tester.widget<TablIndicateurPage>(points).index, 1);
    expect(visible(), isNot(premier));
    await tester.fling(carrousel, const Offset(400, 0), 1500);
    await tester.pumpAndSettle();
    expect(tester.widget<TablIndicateurPage>(points).index, 0);
    expect(visible(), premier);
    // Encore vers la droite : le dernier (on ne bute jamais).
    await tester.fling(carrousel, const Offset(400, 0), 1500);
    await tester.pumpAndSettle();
    expect(tester.widget<TablIndicateurPage>(points).index, total - 1);

    // La croix de celui-ci : retenu, et il ne revient plus.
    final ferme = visible();
    await tester.tap(
      find.descendant(
        of: carrousel,
        matching: find.bySemanticsLabel('Ne plus afficher'),
      ),
    );
    await tester.pumpAndSettle();
    expect(memoire.fermes_, hasLength(1));
    expect(find.text(ferme), findsNothing);
    final reste = find.byType(TablIndicateurPage);
    if (total > 2) {
      expect(tester.widget<TablIndicateurPage>(reste.first).total, total - 1);
    } else {
      expect(reste, findsNothing);
    }
  });

  testWidgets('feed rempli : affiche le contenu de chaque souvenir', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final souvenirs = [
      _souvenirDeTest(
        nombreReactions: 3,
        nombreCommentaires: 2,
        premieresReactions: const [
          PersonneQuiAime(pseudo: 'Louise'),
          PersonneQuiAime(pseudo: 'Arthur'),
        ],
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LE COMPTOIR'), findsOneWidget);
    // Le mot, le pseudo en gras devant, sans guillemets.
    expect(
      find.textContaining('Onze petites assiettes.', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('Paris'), findsOneWidget);
    expect(find.textContaining('martin'), findsWidgets);
    // Comme la maquette : le nombre à côté du cœur et de la bulle,
    // plus de phrase « … ont aimé ».
    expect(find.byTooltip('Commenter'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    // Des réactions d'avant les émojis : des 😍 (lus par VoiceOver).
    expect(
      tester.getSemantics(find.bySemanticsLabel("J'aime")).value,
      contains('😍'),
    );
    expect(find.text('2'), findsOneWidget);
    expect(find.textContaining('aimé'), findsNothing);
    expect(find.text('Bientôt ici, des'), findsNothing);
  });

  testWidgets('retoucher l\'onglet du Fil le ramène tout en haut', (
    tester,
  ) async {
    final remonter = ValueNotifier(0);
    addTearDown(remonter.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(
            souvenirs: [for (var i = 0; i < 12; i++) _souvenirDeTest(id: '$i')],
          ),
          abonnementService: _FauxAbonnementService(),
          remonter: remonter,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final liste = find.byType(Scrollable).first;
    await tester.drag(liste, const Offset(0, -6000));
    await tester.pumpAndSettle();
    double position() => tester.state<ScrollableState>(liste).position.pixels;
    expect(position(), greaterThan(1000));

    remonter.value++;
    await tester.pumpAndSettle();
    expect(position(), 0);
  });

  testWidgets('réagir : le nombre monte tout de suite', (tester) async {
    _agrandirSurface(tester);
    final souvenirs = [
      _souvenirDeTest(
        nombreReactions: 3,
        premieresReactions: const [
          PersonneQuiAime(pseudo: 'Louise', suivie: true),
          PersonneQuiAime(pseudo: 'Arthur'),
        ],
        monVisage: const PersonneQuiAime(pseudo: 'moi'),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3'), findsOneWidget);
    await tester.longPress(find.byType(TablReactionsPublication));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Réagir avec 🤤'));
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('tirer pour rafraîchir garde la liste jusqu\'à la nouvelle, '
      'sans roue', (tester) async {
    _agrandirSurface(tester);
    final suite = Completer<List<SouvenirFeed>>();
    final service = _FeedEnDeuxTemps(
      premier: [_souvenirDeTest(restaurantNom: 'Le Comptoir')],
      suite: suite.future,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: service,
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('LE COMPTOIR'), findsOneWidget);

    // Tirer d'un quart de l'écran au moins (la surface fait 2400 px).
    await tester.fling(find.text('LE COMPTOIR'), const Offset(0, 1200), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(service.lectures, 2);
    // Pendant la lecture : l'ancienne liste reste ; seule la lune du
    // rafraîchissement, en haut, dit qu'on relit (jamais une roue).
    expect(find.text('LE COMPTOIR'), findsOneWidget);
    expect(find.byType(TablChargementLune), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    suite.complete([_souvenirDeTest(restaurantNom: 'Bibo')]);
    await tester.pumpAndSettle();
    expect(find.text('BIBO'), findsOneWidget);
    expect(find.text('LE COMPTOIR'), findsNothing);
  });

  testWidgets('au lancement, le Feed déjà vu s\'affiche tout de suite, '
      'puis la relecture le remplace', (tester) async {
    _agrandirSurface(tester);
    final suite = Completer<List<SouvenirFeed>>();
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FeedDejaVu(
            connus: [_souvenirDeTest(restaurantNom: 'Le Comptoir')],
            suite: suite.future,
          ),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('LE COMPTOIR'), findsOneWidget);
    expect(find.byType(TablChargementLune), findsNothing);

    suite.complete([_souvenirDeTest(restaurantNom: 'Bibo')]);
    await tester.pumpAndSettle();
    expect(find.text('BIBO'), findsOneWidget);
    expect(find.text('LE COMPTOIR'), findsNothing);
  });

  testWidgets('erreur de chargement → message générique affiché', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(erreur: true),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(messageErreurGenerique), findsOneWidget);
  });

  testWidgets('réagir : le bouton ouvre les émojis, en toucher un réagit', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final service = _FauxSouvenirService(souvenirs: [_souvenirDeTest()]);

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: service,
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel("J'aime"), findsOneWidget);
    await tester.longPress(find.byType(TablReactionsPublication));
    await tester.pumpAndSettle();
    for (final emoji in emojisReaction) {
      expect(find.bySemanticsLabel('Réagir avec $emoji'), findsOneWidget);
    }
    await tester.tap(find.bySemanticsLabel('Réagir avec 🔥'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Réagir avec 🔥'), findsNothing);
    expect(find.bySemanticsLabel('Votre réaction : 🔥'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(service.appelsReaction, [('1', '🔥', null)]);
  });

  testWidgets('changer d\'émoji, puis retoucher le sien le retire', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final service = _FauxSouvenirService(
      souvenirs: [
        _souvenirDeTest(
          nombreReactions: 2,
          maReaction: '😍',
          reactionsParEmoji: {'😍': 1, '😋': 1},
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: service,
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2'), findsOneWidget);
    await tester.longPress(find.byType(TablReactionsPublication));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Retirer 😍'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Réagir avec 😂'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(find.bySemanticsLabel('Votre réaction : 😂'), findsOneWidget);

    await tester.longPress(find.byType(TablReactionsPublication));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Retirer 😂'));
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(find.bySemanticsLabel("J'aime"), findsOneWidget);
    expect(service.appelsReaction, [('1', '😂', '😍'), ('1', null, '😂')]);
  });

  testWidgets(
    'échec réseau en réagissant : revient à l\'état précédent + message',
    (tester) async {
      _agrandirSurface(tester);
      final service = _FauxSouvenirService(
        souvenirs: [_souvenirDeTest()],
        erreurReaction: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: EcranFeed(
            souvenirService: service,
            abonnementService: _FauxAbonnementService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.byType(TablReactionsPublication));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Réagir avec 😋'));
      await tester.pumpAndSettle();

      expect(find.text('1'), findsNothing);
      expect(find.bySemanticsLabel("J'aime"), findsOneWidget);
      expect(find.text(messageErreurGenerique), findsOneWidget);
    },
  );

  testWidgets('« ⋯ » : les miens se modifient, ceux des autres se signalent', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final souvenirs = [
      _souvenirDeTest(id: 'a-moi', estAMoi: true, restaurantNom: 'Bibo'),
      _souvenirDeTest(id: 'a-martin', restaurantNom: 'Le Comptoir'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Options'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Options').first);
    await tester.pumpAndSettle();
    expect(find.text('Modifier'), findsOneWidget);
    // Qui peut voir se change dans « Modifier ».
    expect(find.text('Qui peut voir'), findsNothing);
    expect(find.text('Supprimer'), findsOneWidget);
    expect(find.text('Signaler'), findsNothing);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Options').last);
    await tester.tap(find.byTooltip('Options').last);
    await tester.pumpAndSettle();
    expect(find.text('Signaler'), findsOneWidget);
    expect(find.text('Bloquer martin'), findsOneWidget);
    expect(find.text('Modifier'), findsNothing);
    expect(find.text('Retirer mon tag'), findsNothing);
  });

  testWidgets('tagué sur le moment d\'un autre : « Retirer mon tag »', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final service = _FauxSouvenirService(
      souvenirs: [
        _souvenirDeTest(
          id: 'avec-moi',
          presents: const [
            PersonnePresente(id: 'moi-id', pseudo: 'moi', estMoi: true),
            PersonnePresente(id: 'zoe-id', pseudo: 'zoe'),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: service,
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirer mon tag'));
    await tester.pumpAndSettle();

    expect(service.tagsRetires, ['avec-moi']);
    expect(find.text('Votre tag est retiré.'), findsOneWidget);
  });

  testWidgets('bloquer l\'auteur : après confirmation, ses moments partent', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final abonnements = _FauxAbonnementService();
    final souvenirs = _FeedSansBloques(abonnements, [
      _souvenirDeTest(id: 'a-moi', estAMoi: true, restaurantNom: 'Bibo'),
      _souvenirDeTest(id: 'a-martin', restaurantNom: 'Le Comptoir'),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: souvenirs,
          abonnementService: abonnements,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('LE COMPTOIR'), findsWidgets);

    await tester.ensureVisible(find.byTooltip('Options').last);
    await tester.tap(find.byTooltip('Options').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bloquer martin'));
    await tester.pumpAndSettle();
    expect(find.text('Bloquer martin ?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(TablDialogue),
        matching: find.text('Bloquer'),
      ),
    );
    await tester.pumpAndSettle();

    expect(abonnements.bloques, ['martin-id']);
    expect(find.text('LE COMPTOIR'), findsNothing);
    expect(find.text('BIBO'), findsWidgets);
    expect(find.text('Compte bloqué.'), findsOneWidget);
  });

  testWidgets('signaler un moment : le motif part à l\'équipe', (tester) async {
    _agrandirSurface(tester);
    final retour = RetourServiceSimule();
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(retour: retour),
        child: MaterialApp(
          home: EcranFeed(
            souvenirService: _FauxSouvenirService(
              souvenirs: [_souvenirDeTest(id: 'a-martin')],
            ),
            abonnementService: _FauxAbonnementService(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Signaler'));
    await tester.pumpAndSettle();
    expect(find.text('Signaler ce moment'), findsOneWidget);
    await tester.tap(find.text('Harcèlement ou propos haineux'));
    await tester.pumpAndSettle();

    final envoi = retour.envoyes.single;
    expect(envoi.type, TypeRetour.signalement);
    expect(envoi.texte, contains('Moment de martin (a-martin)'));
    expect(envoi.texte, contains('« Onze petites assiettes. »'));
  });

  testWidgets('"Commenter" ouvre les commentaires par-dessus le Feed', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final souvenirs = [_souvenirDeTest()];

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
          abonnementService: _FauxAbonnementService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Commenter'));
    await tester.pumpAndSettle();

    // Une feuille, pas une autre page : le Feed reste derrière.
    expect(find.byType(TablFeuilleCommentaires), findsOneWidget);
    expect(find.byType(EcranFeed), findsOneWidget);
    expect(find.text('Aucun commentaire pour l\'instant.'), findsOneWidget);
  });

  testWidgets(
    '"Enregistrer" ajoute le restaurant aux envies, pour tous ses posts',
    (tester) async {
      _agrandirSurface(tester);
      final service = _FauxSouvenirService(
        souvenirs: [
          _souvenirDeTest(id: '1'),
          _souvenirDeTest(id: '2', auteurPseudo: 'sarah'),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: EcranFeed(
            souvenirService: service,
            abonnementService: _FauxAbonnementService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Enregistrer').first);
      await tester.pumpAndSettle();

      expect(service.appelsEnvie, [('resto-1', true)]);
      // L'envie porte sur le lieu : l'autre post du même restaurant suit.
      await tester.scrollUntilVisible(find.byTooltip('Enregistrée').last, 300);
      expect(find.byTooltip('Enregistrer'), findsNothing);
    },
  );

  testWidgets(
    'sans instantService (règle 52) : aucun signal, aucun CTA Instant',
    (tester) async {
      _agrandirSurface(tester);
      final souvenirs = [_souvenirDeTest(estAMoi: true)];

      await tester.pumpWidget(
        MaterialApp(
          home: EcranFeed(
            souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
            abonnementService: _FauxAbonnementService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TablSignalInstants), findsNothing);
      expect(find.byType(TablBoutonAjouterInstant), findsNothing);
      expect(find.byType(TablRaccourciATableMaintenant), findsNothing);
    },
  );

  testWidgets('les Instants se demandent une fois, pour la liste fraîche, '
      'pas pour celle montrée en attendant', (tester) async {
    _agrandirSurface(tester);
    final instants = _FauxInstantService();
    final service = _FilDejaVu(
      avant: [_souvenirDeTest(id: 'hier')],
      frais: [_souvenirDeTest(id: 'neuf')],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: service,
          abonnementService: _FauxAbonnementService(),
          instantService: instants,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      find.textContaining(RegExp('le comptoir', caseSensitive: false)),
      findsWidgets,
    );
    expect(instants.appels, isEmpty);

    service.repondre();
    await tester.pumpAndSettle();
    expect(instants.appels, [
      ['neuf'],
    ]);
  });

  testWidgets('signal "3 nouveaux Instants" affiché sur le post', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final souvenirs = [_souvenirDeTest()];

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
          abonnementService: _FauxAbonnementService(),
          instantService: _FauxInstantService(
            signauxParId: {
              '1': const SignalInstants(
                total: 3,
                nonVus: 3,
                fenetreCreationOuverte: false,
              ),
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 nouveaux Instants'), findsOneWidget);
  });

  testWidgets(
    '"+ Instant" visible sur mon propre post si la fenêtre est ouverte, absent sinon',
    (tester) async {
      _agrandirSurface(tester);
      final souvenirs = [
        _souvenirDeTest(id: '1', estAMoi: true),
        _souvenirDeTest(id: '2', estAMoi: false, auteurPseudo: 'sarah'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: EcranFeed(
            souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
            abonnementService: _FauxAbonnementService(),
            instantService: _FauxInstantService(
              signauxParId: {
                '1': const SignalInstants(
                  total: 0,
                  nonVus: 0,
                  fenetreCreationOuverte: true,
                ),
                '2': const SignalInstants(
                  total: 0,
                  nonVus: 0,
                  fenetreCreationOuverte: true,
                ),
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Un seul CTA : le mien, jamais celui d'un post qui n'est pas le
      // mien même si sa fenêtre est ouverte (règle 3, owner only).
      expect(find.byType(TablBoutonAjouterInstant), findsOneWidget);
    },
  );

  testWidgets('tap sur "+ Instant" ouvre EcranCreerInstant', (tester) async {
    _agrandirSurface(tester);
    final souvenirs = [_souvenirDeTest(estAMoi: true)];

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
          abonnementService: _FauxAbonnementService(),
          instantService: _FauxInstantService(
            signauxParId: {
              '1': const SignalInstants(
                total: 0,
                nonVus: 0,
                fenetreCreationOuverte: true,
              ),
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TablBoutonAjouterInstant));
    await tester.pumpAndSettle();

    expect(find.byType(EcranCreerInstant), findsOneWidget);
  });

  testWidgets('tap sur le signal ouvre EcranViewerInstants', (tester) async {
    await mockNetworkImagesFor(() async {
      _agrandirSurface(tester);
      final souvenirs = [_souvenirDeTest()];

      await tester.pumpWidget(
        MaterialApp(
          home: EcranFeed(
            souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
            abonnementService: _FauxAbonnementService(),
            instantService: _FauxInstantService(
              signauxParId: {
                '1': const SignalInstants(
                  total: 1,
                  nonVus: 1,
                  fenetreCreationOuverte: false,
                ),
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TablSignalInstants));
      await tester.pumpAndSettle();

      expect(find.byType(EcranViewerInstants), findsOneWidget);
    });
  });

  testWidgets(
    '"À table maintenant" apparaît seulement à partir de 2 expériences actives',
    (tester) async {
      _agrandirSurface(tester);
      final unSeul = [_souvenirDeTest(id: '1')];

      await tester.pumpWidget(
        MaterialApp(
          home: EcranFeed(
            souvenirService: _FauxSouvenirService(souvenirs: unSeul),
            abonnementService: _FauxAbonnementService(),
            instantService: _FauxInstantService(
              signauxParId: {
                '1': const SignalInstants(
                  total: 1,
                  nonVus: 1,
                  fenetreCreationOuverte: false,
                ),
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TablRaccourciATableMaintenant), findsNothing);
    },
  );

  testWidgets('"À table maintenant · 2" apparaît avec 2 expériences actives', (
    tester,
  ) async {
    _agrandirSurface(tester);
    final deux = [
      _souvenirDeTest(id: '1', auteurPseudo: 'martin'),
      _souvenirDeTest(id: '2', auteurPseudo: 'sarah'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(souvenirs: deux),
          abonnementService: _FauxAbonnementService(),
          instantService: _FauxInstantService(
            signauxParId: {
              '1': const SignalInstants(
                total: 1,
                nonVus: 1,
                fenetreCreationOuverte: false,
              ),
              '2': const SignalInstants(
                total: 1,
                nonVus: 0,
                fenetreCreationOuverte: false,
              ),
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('À table maintenant · 2'), findsOneWidget);
  });

  testWidgets('la cloche se revérifie quand on revient dans l\'app', (
    tester,
  ) async {
    final notifications = _FauxNotificationService();
    // La cloche dit combien de nouvelles, dans une pastille d'accent.
    final pastilles = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).color == TablCouleurs.charte.accent,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EcranFeed(
          souvenirService: _FauxSouvenirService(),
          abonnementService: _FauxAbonnementService(),
          notificationService: notifications,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(pastilles, findsNothing);

    // Une demande de suivi arrive pendant que l'app est en arrière-plan.
    notifications.notifications.add(
      NotificationTabl(
        type: TypeNotification.demandeSuivi,
        acteur: (id: 'm', pseudo: 'martin', photoUrl: null),
        creeLe: DateTime.now(),
      ),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(pastilles, findsOneWidget);

    // Et chaque minute tant qu'elle reste ouverte.
    final avant = notifications.appels;
    await tester.pump(const Duration(minutes: 1));
    expect(notifications.appels, avant + 1);

    // Jusqu'à « 9+ » : ensuite, rien à redemander.
    for (var i = 0; i < 10; i++) {
      notifications.notifications.add(notifications.notifications.first);
    }
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(find.text('9+'), findsOneWidget);
    await tester.pump(const Duration(minutes: 5));
    expect(notifications.appels, avant + 2);
  });

  group('Suggestions dans le Feed', () {
    Future<_FauxAbonnementService> ouvrir(
      WidgetTester tester, {
      required List<SouvenirFeed> souvenirs,
    }) async {
      _agrandirSurface(tester);
      final abonnements = _FauxAbonnementService(
        suggestionsProposees: const [_anna],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: EcranFeed(
            souvenirService: _FauxSouvenirService(souvenirs: souvenirs),
            abonnementService: abonnements,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return abonnements;
    }

    // Un seul : une publication occupe déjà presque tout l'écran de test.
    final unPost = [_souvenirDeTest(restaurantNom: 'Bibo')];

    testWidgets('la carte se glisse après les publications, à chaque '
        'Feed', (tester) async {
      await ouvrir(tester, souvenirs: unPost);

      final titre = find.text('Vous les connaissez peut-être');
      expect(titre, findsOneWidget);
      expect(find.text('Vous suit'), findsOneWidget);
      // Feed court : après la dernière publication.
      expect(
        tester.getTopLeft(titre).dy,
        greaterThan(tester.getTopLeft(find.text('BIBO')).dy),
      );

      // Rouvert : elle est encore là.
      await tester.pumpWidget(const SizedBox());
      await ouvrir(tester, souvenirs: unPost);
      expect(titre, findsOneWidget);
    });

    testWidgets('« Suivre en retour » la suit, et le bouton le dit', (
      tester,
    ) async {
      final abonnements = await ouvrir(tester, souvenirs: unPost);

      await tester.tap(find.text('Suivre en retour'));
      await tester.pumpAndSettle();

      expect(abonnements.suivis, ['anna-id']);
      expect(find.text('Abonné'), findsOneWidget);
      expect(find.text('Suivre en retour'), findsNothing);
    });

    testWidgets('la croix l’écarte, et la carte vide disparaît', (
      tester,
    ) async {
      final abonnements = await ouvrir(tester, souvenirs: unPost);

      await tester.tap(find.byTooltip('Ne plus suggérer'));
      await tester.pumpAndSettle();

      expect(abonnements.ecartes, ['anna-id']);
      expect(find.text('Vous les connaissez peut-être'), findsNothing);
    });

    testWidgets('Feed vide : les suggestions sous l’invitation', (
      tester,
    ) async {
      await ouvrir(tester, souvenirs: const []);

      expect(find.text('Bientôt ici, des'), findsOneWidget);
      expect(find.text('Vous les connaissez peut-être'), findsOneWidget);
      expect(find.text('anna'), findsOneWidget);
    });
  });
}
