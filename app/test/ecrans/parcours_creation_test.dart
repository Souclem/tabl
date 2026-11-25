import 'dart:io';

import 'package:app/ecrans/ecran_camera.dart';
import 'package:app/ecrans/ecran_cloche.dart';
import 'package:app/ecrans/ecran_finalisation.dart';
import 'package:app/ecrans/parcours_creation.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parcours_simule.dart';
import '../services/services_simules.dart';

/// La file d'envoi, simulée : la publication réussit aussitôt.
class _FauxEnvois extends EnvoiPublicationsSimule {
  _FauxEnvois(this.brouillons);

  @override
  final BrouillonsLocaux brouillons;
  final List<String> envoyes = [];

  @override
  Future<ResultatEnvoi> envoyer(
    String brouillonId, {
    void Function(int envoyees, int total)? surProgression,
  }) async {
    envoyes.add(brouillonId);
    return const ResultatEnvoi(StatutEnvoi.publie);
  }

  /// Les brouillons que l'auteur a demandé d'envoyer dès que possible.
  final enAttente = <String>[];

  @override
  Future<List<EnvoiPublication>> enAttenteDEnvoi() async => [
    for (final id in enAttente)
      EnvoiPublication(
        brouillonId: id,
        auteurId: 'moi',
        etat: EtatEnvoi.enAttente,
        creeLe: DateTime(2026, 11, 8),
      ),
  ];
}

void main() {
  late Directory racine;
  late BrouillonsLocaux brouillons;
  late _FauxEnvois envois;
  late FausseCamera camera;
  late DateTime maintenant;
  var compteur = 0;
  ResultatCloche? resultat;
  var termine = false;

  setUp(() {
    racine = Directory.systemTemp.createTempSync('parcours_creation_test');
    maintenant = DateTime(2026, 11, 8, 12, 30);
    compteur = 0;
    brouillons = BrouillonsLocaux(
      racine,
      maintenant: () => maintenant,
      genererId: () => 'id${++compteur}',
    );
    envois = _FauxEnvois(brouillons);
    camera = FausseCamera(octetsPhoto: pngTest, maintenant: () => maintenant);
    resultat = null;
    termine = false;
  });

  tearDown(() => racine.deleteSync(recursive: true));

  /// Le Fil, d'où part le parcours, sur une vraie pile. [attendu] : ce que
  /// « + » ouvre (la caméra, sans brouillon en cours).
  Future<void> demarrer(WidgetTester tester, {Finder? attendu}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  resultat = await ParcoursCreation.ouvrir(
                    context,
                    souvenirService: SouvenirServiceSimule(),
                    abonnementService: AbonnementServiceSimule(),
                    camera: camera,
                    envois: envois,
                    rechercheLieuService: FausseRechercheLieu(),
                    positionService: PositionFixe(),
                    maintenant: () => maintenant,
                  );
                  termine = true;
                },
                child: const Text('Fil'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Fil'));
    await attendreAffichage(tester, attendu ?? find.byType(EcranCamera));
  }

  /// Un brouillon d'une photo par lieu, déjà sur le téléphone.
  Future<List<Brouillon>> brouillonsEnCours(
    WidgetTester tester,
    List<String> lieux,
  ) async {
    final faits = <Brouillon>[];
    for (final nom in lieux) {
      final b = await tester.runAsync(() async {
        final b = await brouillons.ajouterPhoto(
          octets: pngTest,
          priseLe: maintenant,
        );
        maintenant = maintenant.add(const Duration(minutes: 1));
        return brouillons.mettreAJour(
          b.id,
          (b) => b.copieAvec(
            lieu: () => LieuRestaurant(nom: nom, ville: 'Liège'),
          ),
        );
      });
      faits.add(b!);
    }
    return faits;
  }

  /// Une photo prise : elle rejoint la pile, le restaurant est proposé
  /// d'après la position.
  Future<void> prendreUnePhoto(WidgetTester tester) async {
    await tester.tap(find.byType(DeclencheurCamera));
    await attendreAffichage(tester, find.byType(PilePhotosCamera));
    await attendreAffichage(tester, find.text('Le Comptoir'));
  }

  /// Le brouillon retenu comme ouvert, une fois les écritures faites :
  /// relu par petits tours jusqu'à valoir [attendu] (ou abandonné après
  /// une seconde ; on rend alors ce qui est lu).
  Future<BrouillonOuvert?> ouvertApres(
    WidgetTester tester,
    BrouillonOuvert? attendu,
  ) async {
    BrouillonOuvert? lu;
    for (var i = 0; i < 40; i++) {
      await attendre(tester, tours: 1);
      // Relu par un autre accès : celui de l'écran a sa file à lui.
      lu = await tester.runAsync<BrouillonOuvert?>(
        () => BrouillonsLocaux(racine).brouillonOuvert(),
      );
      if (lu == attendu) break;
    }
    return lu;
  }

  /// Les brouillons du téléphone, relus par un autre accès : la file de
  /// celui de l'écran peut attendre un tour de l'horloge simulée, que
  /// `runAsync` ne donne jamais.
  Future<List<Brouillon>?> relire(WidgetTester tester) =>
      tester.runAsync(() => BrouillonsLocaux(racine).lister());

  /// Le parcours a rendu la main au Fil ; les transitions (en temps simulé)
  /// se terminent ensuite.
  Future<void> attendreRetourAuFil(WidgetTester tester) async {
    await attendreJusque(tester, () => termine, attendu: 'le retour au Fil');
    await attendre(tester, tours: 10);
    // La dernière écriture du parcours : le brouillon n'est plus « ouvert ».
    // Avant elle, la file de l'écran est occupée, et la lire hors du temps
    // simulé (runAsync) l'attendrait sans fin.
    await ouvertApres(tester, null);
  }

  group('brouillon ouvert', () {
    testWidgets('la première photo le retient ; « Plus tard » le ferme', (
      tester,
    ) async {
      await demarrer(tester);
      await prendreUnePhoto(tester);
      const ouvert = (brouillonId: 'id1', etape: EtapeCreation.camera);
      expect(await ouvertApres(tester, ouvert), ouvert);

      await tester.tap(find.text('Plus tard'));
      await attendreRetourAuFil(tester);
      expect(await ouvertApres(tester, null), isNull);
    });

    testWidgets('reprendre l\'ouvre directement, avec ce qui était choisi', (
      tester,
    ) async {
      final b = (await brouillonsEnCours(tester, ['Le Comptoir'])).single;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => ParcoursCreation.reprendre(
                    context,
                    brouillon: b,
                    etape: EtapeCreation.finalisation,
                    souvenirService: SouvenirServiceSimule(),
                    abonnementService: AbonnementServiceSimule(),
                    camera: camera,
                    envois: envois,
                    rechercheLieuService: FausseRechercheLieu(),
                    positionService: PositionFixe(),
                    maintenant: () => maintenant,
                  ),
                  child: const Text('Fil'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Fil'));
      await attendreAffichage(tester, find.byType(PilePhotosCamera));
      expect(find.byType(EcranFinalisation), findsOneWidget);
      expect(find.text('Le Comptoir'), findsWidgets);
    });
  });

  testWidgets('« + » ouvre la caméra, la finalisation posée dessus', (
    tester,
  ) async {
    await demarrer(tester);

    expect(find.byType(EcranCamera), findsOneWidget);
    expect(find.byType(EcranFinalisation), findsOneWidget);
    expect(find.text('Plus tard'), findsOneWidget);
    expect(find.text('Tout le monde'), findsOneWidget);
    expect(find.text('Publier'), findsOneWidget);
    expect(find.text('Importer'), findsOneWidget);
  });

  testWidgets('photo, emoji, « Publier » → cloche → résultat rendu au Fil', (
    tester,
  ) async {
    await demarrer(tester);
    await prendreUnePhoto(tester);

    await tester.tap(find.text('🤩'));
    await attendre(tester, tours: 4);
    await tester.tap(find.text('Publier'));
    await attendreRetourAuFil(tester);

    expect(envois.envoyes, ['id1']);
    expect(termine, isTrue);
    expect(resultat!.issue, IssueCloche.publie);
    expect(find.byType(EcranCloche), findsNothing);
    expect(find.byType(EcranFinalisation), findsNothing);
    expect(find.byType(EcranCamera), findsNothing);
    expect(find.text('Fil'), findsOneWidget);
  });

  testWidgets('l\'emoji choisi avant la photo est écrit au brouillon', (
    tester,
  ) async {
    await demarrer(tester);
    await tester.tap(find.text('🤩'));
    await attendre(tester, tours: 4);

    await prendreUnePhoto(tester);
    await attendre(tester, tours: 10);

    // La photo et l'émotion s'écrivent en tâche de fond : on relit jusqu'à
    // les voir (le brouillon peut ne pas encore exister).
    Brouillon? relu;
    for (var i = 0; i < 80 && relu?.emotion == null; i++) {
      await attendre(tester, tours: 1);
      final liste = await relire(tester) ?? const <Brouillon>[];
      relu = liste.isEmpty ? null : liste.single;
    }
    expect(relu?.emotion, Emotion.inoubliable);
  });

  testWidgets('« Plus tard » revient au Fil, sans résultat', (tester) async {
    await demarrer(tester);
    await prendreUnePhoto(tester);

    await tester.tap(find.text('Plus tard'));
    await attendreRetourAuFil(tester);

    expect(termine, isTrue);
    expect(resultat, isNull);
    expect(find.byType(EcranCamera), findsNothing);
    expect(find.text('Fil'), findsOneWidget);
    expect(envois.envoyes, isEmpty);
    expect(await relire(tester), hasLength(1));
  });

  testWidgets('« Plus tard » sans photo : retour au Fil, aucun brouillon', (
    tester,
  ) async {
    await demarrer(tester);

    await tester.tap(find.text('Plus tard'));
    await attendreRetourAuFil(tester);

    expect(termine, isTrue);
    expect(resultat, isNull);
    expect(find.text('Fil'), findsOneWidget);
    expect(await relire(tester), isEmpty);
  });

  group('brouillons en cours', () {
    testWidgets('« + » ouvre la caméra ; « Brouillons » ② à la place de '
        '« Publier »', (tester) async {
      await brouillonsEnCours(tester, ['Bibo', 'Chez Paul']);
      await demarrer(tester);

      expect(find.byType(EcranCamera), findsOneWidget);
      expect(_boutonBrouillons(2), findsOneWidget);
      expect(find.text('Publier'), findsNothing);
      expect(find.text('Importer'), findsOneWidget);
    });

    testWidgets('la liste, par-dessus la caméra : le plus récent d\'abord, '
        'sans « Nouveau moment »', (tester) async {
      await brouillonsEnCours(tester, ['Bibo', 'Chez Paul']);
      await demarrer(tester);

      await tester.tap(_boutonBrouillons(2));
      await attendreAffichage(tester, find.text('Brouillons'));
      expect(find.byType(EcranCamera), findsOneWidget);
      expect(find.textContaining('1 photo'), findsNWidgets(2));
      double y(String t) => tester.getCenter(find.text(t)).dy;
      expect(y('Chez Paul'), lessThan(y('Bibo')));
      expect(find.text('Nouveau moment'), findsNothing);
    });

    testWidgets('reprendre un brouillon : ses photos et ce qui était choisi, '
        'sans rouvrir la caméra', (tester) async {
      await brouillonsEnCours(tester, ['Bibo', 'Chez Paul']);
      await demarrer(tester);
      await tester.tap(_boutonBrouillons(2));
      await attendreAffichage(tester, find.text('Brouillons'));

      await tester.tap(find.text('Bibo'));
      await attendreAffichage(tester, find.byType(PilePhotosCamera));
      expect(find.text('Importer'), findsNothing);
      expect(find.text('Bibo'), findsOneWidget);
      expect(find.text('Chez Paul'), findsNothing);
      expect(find.text('Publier'), findsOneWidget);
      expect(
        find.widgetWithText(TablBoutonPrincipalFinalisation, 'Brouillons'),
        findsNothing,
      );
      expect(camera.ouvertures, 1);
      expect(camera.fermetures, 0);
    });

    testWidgets('la première photo : « Publier » revient, un brouillon à '
        'part', (tester) async {
      await brouillonsEnCours(tester, ['Bibo']);
      await demarrer(tester);
      expect(_boutonBrouillons(1), findsOneWidget);

      await tester.tap(find.byType(DeclencheurCamera));
      await attendreAffichage(tester, find.byType(PilePhotosCamera));
      await attendre(tester);
      expect(find.text('Publier'), findsOneWidget);
      expect(
        find.widgetWithText(TablBoutonPrincipalFinalisation, 'Brouillons'),
        findsNothing,
      );
      expect(await relire(tester), hasLength(2));
    });

    testWidgets('fermer la liste : on reste sur la caméra', (tester) async {
      await brouillonsEnCours(tester, ['Bibo']);
      await demarrer(tester);
      await tester.tap(_boutonBrouillons(1));
      await attendreAffichage(tester, find.text('Brouillons'));

      await tester.tapAt(const Offset(200, 40));
      await attendre(tester, tours: 6);

      expect(find.byType(TablListeBrouillons), findsNothing);
      expect(find.byType(EcranCamera), findsOneWidget);
      expect(_boutonBrouillons(1), findsOneWidget);
      expect(termine, isFalse);
    });

    testWidgets('supprimer depuis la caméra : le compte suit', (tester) async {
      await brouillonsEnCours(tester, ['Bibo', 'Chez Paul']);
      await demarrer(tester);
      await tester.tap(_boutonBrouillons(2));
      await attendreAffichage(tester, find.text('Brouillons'));

      await tester.tap(find.byTooltip('Supprimer ce brouillon').first);
      await attendreAffichage(tester, find.text('Supprimer ce brouillon ?'));
      await tester.tap(find.text('Supprimer'));
      await attendreJusque(
        tester,
        () => find.text('Chez Paul').evaluate().isEmpty,
        attendu: 'Chez Paul retiré de la liste',
      );
      await tester.tapAt(const Offset(200, 40));
      await attendreJusque(
        tester,
        () => _boutonBrouillons(1).evaluate().isNotEmpty,
        attendu: '« Brouillons » ①',
      );
    });

    testWidgets('trois brouillons : « Nouveau moment » attend qu\'on en '
        'publie ou supprime un', (tester) async {
      await brouillonsEnCours(tester, ['A', 'B', 'C']);
      await demarrer(tester, attendu: find.text('Brouillons'));

      expect(find.text(libelleLimiteBrouillons), findsOneWidget);
      await tester.tap(find.text('Nouveau moment'));
      await attendre(tester, tours: 6);
      expect(find.byType(EcranCamera), findsNothing);

      // Supprimer B (après confirmation) libère une place.
      // Le plus récent d'abord : C, B, A.
      await tester.tap(find.byTooltip('Supprimer ce brouillon').at(1));
      await attendreAffichage(tester, find.text('Supprimer ce brouillon ?'));
      expect(
        find.text('Sa photo sera effacée de ce téléphone.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Supprimer'));
      await attendreJusque(
        tester,
        () => find.text('B').evaluate().isEmpty,
        attendu: 'B retiré de la liste',
      );

      expect(find.text(libelleLimiteBrouillons), findsNothing);
      final liste = await tester.runAsync(brouillons.lister);
      expect([
        for (final b in liste!) b.lieu!.nom,
      ], unorderedEquals(['A', 'C']));

      await tester.tap(find.text('Nouveau moment'));
      await attendreAffichage(tester, find.byType(EcranCamera));
      // Les deux autres restent à portée, sur la caméra.
      expect(_boutonBrouillons(2), findsOneWidget);
    });

    testWidgets('au-delà de trois brouillons, les plus anciens sont '
        'effacés', (tester) async {
      await brouillonsEnCours(tester, ['A', 'B', 'C', 'D', 'E']);
      await demarrer(tester, attendu: find.text('Brouillons'));

      expect(find.text('E'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(find.text('C'), findsOneWidget);
      expect(find.text('B'), findsNothing);
      expect(find.text('A'), findsNothing);
      await attendre(tester);
      final liste = await tester.runAsync(brouillons.lister);
      expect([
        for (final b in liste!) b.lieu!.nom,
      ], unorderedEquals(['C', 'D', 'E']));
    });

    testWidgets('brouillons illisibles : pas de nouveau moment, un message', (
      tester,
    ) async {
      // Un dossier des brouillons qu'on ne peut pas lire : la liste échoue.
      final dossier = Directory('${racine.path}/brouillons')..createSync();
      Process.runSync('chmod', ['000', dossier.path]);
      addTearDown(() => Process.runSync('chmod', ['755', dossier.path]));

      await demarrer(tester, attendu: find.text(messageErreurGenerique));

      expect(find.byType(EcranCamera), findsNothing);
      expect(termine, isTrue);
    });

    testWidgets('« Annuler » à la confirmation garde le brouillon', (
      tester,
    ) async {
      await brouillonsEnCours(tester, ['Bibo']);
      await demarrer(tester);
      await tester.tap(_boutonBrouillons(1));
      await attendreAffichage(tester, find.text('Brouillons'));

      await tester.tap(find.byTooltip('Supprimer ce brouillon'));
      await attendreAffichage(tester, find.text('Supprimer ce brouillon ?'));
      await tester.tap(find.text('Annuler'));
      await attendre(tester, tours: 6);

      expect(find.text('Bibo'), findsOneWidget);
      expect(await tester.runAsync(brouillons.lister), hasLength(1));
    });

    testWidgets('un brouillon qui attend d\'être envoyé n\'est pas proposé', (
      tester,
    ) async {
      final faits = await brouillonsEnCours(tester, ['Bibo']);
      envois.enAttente.add(faits.single.id);

      await demarrer(tester);

      expect(find.byType(EcranCamera), findsOneWidget);
      expect(find.text('Brouillons'), findsNothing);
      expect(find.text('Publier'), findsOneWidget);
    });
  });
}

/// « Brouillons » sur la caméra, avec leur [nombre] en pastille.
Finder _boutonBrouillons(int nombre) => find.byWidgetPredicate(
  (w) =>
      w is TablBoutonPrincipalFinalisation &&
      w.libelle == 'Brouillons' &&
      w.pastille == '$nombre',
);
