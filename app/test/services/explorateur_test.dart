import 'dart:async';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'services_simules.dart';

/// Les lieux de l'Explorer, comme la base les rendrait ; chaque appel à
/// [lieuxReseau] peut être retenu ([retenir]) pour simuler une réponse
/// lente, ou refusé ([refuser]).
class _Carte extends CarteServiceSimule {
  _Carte(this.lieux);

  List<LieuCarte> lieux;
  bool refuser = false;
  bool refuserEnvie = false;
  final List<ModeExplorer> modes = [];
  final List<Set<String>> photosDemandees = [];
  final List<({String id, bool envie})> envies = [];

  /// Retenues : la réponse n'arrive qu'en complétant le Completer.
  final List<Completer<List<LieuCarte>>> retenues = [];
  bool retenir = false;

  /// Ce que rend un mode en particulier ; sinon, [lieux].
  final Map<ModeExplorer, List<LieuCarte>> parMode = {};

  /// Ce que rendrait le réseau étendu, et chaque demande reçue.
  List<LieuCarte> etendus = const [];
  final List<({ZoneCarte zone, List<String>? categories})> demandesEtendues =
      [];

  @override
  Future<List<LieuCarte>> lieuxReseauEtendu(
    ZoneCarte zone, {
    List<String>? categories,
    int limite = nombreMaxLieuxReseauEtendu,
  }) async {
    demandesEtendues.add((zone: zone, categories: categories));
    return etendus;
  }

  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = 500,
  }) async {
    modes.add(mode);
    if (refuser) throw Exception('réseau');
    if (retenir) {
      final c = Completer<List<LieuCarte>>();
      retenues.add(c);
      return c.future;
    }
    return parMode[mode] ?? lieux;
  }

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async {
    photosDemandees.add(chemins.toSet());
    return {for (final c in chemins) c: 'https://photo/$c'};
  }

  @override
  Future<String> idRestaurant(LieuCarte lieu) async => lieu.cle;

  @override
  Future<void> basculerEnvie(String restaurantId, {required bool envie}) async {
    if (refuserEnvie) throw Exception('réseau');
    envies.add((id: restaurantId, envie: envie));
  }
}

/// Trois adresses à Liège, d'ouest en est, et une à Bruxelles.
LieuCarte _lieu(String id, double longitude, {double latitude = 50.64}) =>
    LieuCarte(
      restaurantId: id,
      nom: id,
      ville: 'Liège',
      latitude: latitude,
      longitude: longitude,
      amis: 1,
      cheminPhoto: 'photos/$id.jpg',
    );

final _a = _lieu('a', 5.560);
final _b = _lieu('b', 5.565);
final _c = _lieu('c', 5.580);
final _bruxelles = _lieu('bxl', 4.35, latitude: 50.85);

const _liege = ZoneCarte(sud: 50.6, ouest: 5.5, nord: 50.7, est: 5.7);

void main() {
  late _Carte carte;
  late Explorateur explo;

  setUp(() {
    carte = _Carte([_a, _b, _c, _bruxelles]);
    explo = Explorateur(carte: carte, delaiFermeture: Duration.zero);
  });
  tearDown(() => explo.dispose());

  Future<void> regarderLiege() async {
    await explo.charger();
    explo.voirZone(_liege, 13);
  }

  group('charger', () {
    test('les lieux arrivent ; la liste montre ceux de la zone', () async {
      expect(explo.messageVide, 'Chargement…');
      expect(await explo.charger(), isTrue);
      explo.voirZone(_liege, 13);

      expect(explo.lieux, hasLength(4));
      expect(explo.lieuxVisibles.map((l) => l.cle), ['a', 'b', 'c']);
      expect(explo.lieuxAilleurs.map((l) => l.cle), ['bxl']);
      expect(explo.messageVide, isNull);
    });

    test('rien dans la zone, mais ailleurs : on le dit, et on propose ses '
        'villes', () async {
      await explo.charger();
      explo.voirZone(
        const ZoneCarte(sud: 10, ouest: 10, nord: 11, est: 11),
        13,
      );
      expect(explo.enAvant, isNull);
      expect(explo.messageVide, explo.compte(0));
      expect(explo.rienIciMaisAilleurs, isTrue);
    });

    test(
      'une réponse arrivée après une demande plus récente est ignorée',
      () async {
        carte.retenir = true;
        final premiere = explo.charger();
        final seconde = explo.charger();
        carte.retenues[1].complete([_a]);
        await seconde;
        carte.retenues[0].complete([_a, _b, _c]);
        await premiere;

        expect(explo.lieux.map((l) => l.cle), ['a']);
        expect(explo.chargement, isFalse);
      },
    );

    test('les débuts : personne de suivi n\'a partagé d\'adresse', () async {
      expect(explo.debuts, isFalse, reason: 'pas avant le premier chargement');
      carte.lieux = const [];
      await explo.charger();
      expect(explo.debuts, isTrue);
      await explo.appliquerFiltres(const FiltresCarte(coupsDeCoeur: true));
      expect(explo.debuts, isFalse, reason: 'un filtre : la liste le dit');
    });

    test('des adresses : pas les débuts', () async {
      await explo.charger();
      expect(explo.debuts, isFalse);
    });

    test('la base refuse : faux, et la liste le dit', () async {
      carte.refuser = true;
      expect(await explo.charger(), isFalse);
      expect(explo.enErreur, isTrue);
      expect(explo.messageVide, "Les adresses n'ont pas pu être chargées");
    });

    test('le lieu ouvert se met à jour, ou se ferme s\'il a disparu', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      carte.lieux = [_b, _c];
      await explo.charger();
      expect(explo.selection, isNull);
    });
  });

  group('ouvrir sur les abonnements', () {
    test('des abonnements qui ont des adresses : les leurs', () async {
      expect(await explo.ouvrirSurLesAbonnements(), isTrue);
      expect(explo.mode, ModeExplorer.cercle);
      expect(carte.modes, [ModeExplorer.cercle]);
    });

    test(
      'rien chez eux, mais ses propres adresses : « Mes adresses »',
      () async {
        carte.parMode[ModeExplorer.cercle] = const [];
        expect(await explo.ouvrirSurLesAbonnements(), isTrue);
        expect(explo.mode, ModeExplorer.mesAdresses);
        expect(explo.lieux, hasLength(4));
        expect(explo.debuts, isFalse);
      },
    );

    test('rien nulle part : les débuts, sur les abonnements', () async {
      carte.lieux = const [];
      expect(await explo.ouvrirSurLesAbonnements(), isTrue);
      expect(explo.mode, ModeExplorer.cercle);
      expect(explo.debuts, isTrue);
    });

    test('en sortant de la Constellation, sans abonnements', () async {
      carte.parMode[ModeExplorer.cercle] = const [];
      await explo.choisirMode(ModeExplorer.maCarte);
      final ouverture = explo.ouvrirSurLesAbonnements();
      expect(explo.debuts, isFalse, reason: 'rien ne clignote');
      await ouverture;
      expect(explo.mode, ModeExplorer.mesAdresses);
    });

    test('une vue choisie entre-temps garde la main', () async {
      carte.retenir = true;
      final premiere = explo.ouvrirSurLesAbonnements();
      final envies = explo.choisirMode(ModeExplorer.envies);
      carte.retenues[1].complete([_a]);
      await envies;
      carte.retenues[0].complete([_b]);
      await premiere;
      expect(explo.mode, ModeExplorer.envies);
      expect(explo.lieux.map((l) => l.cle), ['a']);
    });
  });

  group('l\'adresse en avant et la liste', () {
    test('au départ : la première du tri, la liste entrouverte', () async {
      await regarderLiege();
      expect(explo.cran, CranListe.entrouverte);
      expect(explo.enAvant?.cle, explo.lieuxListe.first.cle);
      expect(explo.enListe, isFalse);
    });

    test('toucher un lieu de la carte le met en avant, liste entrouverte, '
        'et le rend pour y amener la caméra', () async {
      await regarderLiege();
      explo.choisirCran(CranListe.repliee);
      final lieu = explo.toucherLieu('c');
      expect(lieu?.cle, 'c');
      expect(explo.enAvant?.cle, 'c');
      expect(explo.cran, CranListe.entrouverte);
    });

    test('un lieu disparu ne s\'ouvre pas', () async {
      await regarderLiege();
      expect(explo.toucherLieu('inconnu'), isNull);
      expect(explo.selection, isNull);
    });

    test('« Liste » cache la carte du restaurant ; « Carte » ramène la '
        'carte, rien de montré', () async {
      await regarderLiege();
      explo.toucherLieu('c');
      explo.montrerListe(true);
      expect(explo.enListe, isTrue);
      expect(explo.cran, CranListe.repliee);
      explo.montrerListe(false);
      expect(explo.enListe, isFalse);
      expect(explo.cran, CranListe.repliee);
    });

    test('une ligne touchée dans la liste : la carte revient, ce '
        'restaurant en avant, sa carte montrée', () async {
      await regarderLiege();
      explo.montrerListe(true);
      final lieu = explo.choisirDansListe('c');
      expect(lieu?.cle, 'c');
      expect(explo.enListe, isFalse);
      expect(explo.enAvant?.cle, 'c');
      expect(explo.cran, CranListe.entrouverte);
    });

    test('une carte demandée ailleurs ferme la liste', () async {
      await regarderLiege();
      explo.montrerListe(true);
      await explo.ouvrirAvec(FiltresCarte.aucun);
      expect(explo.enListe, isFalse);
    });

    test(
      'glisser passe à la voisine dans l\'ordre du tri, et boucle',
      () async {
        await regarderLiege();
        final ordre = [for (final l in explo.lieuxListe) l.cle];
        expect(ordre.length, greaterThan(2));
        expect(explo.glisser(1)?.cle, ordre[1]);
        expect(explo.enAvant?.cle, ordre[1]);
        expect(explo.glisser(-1)?.cle, ordre[0]);
        expect(explo.cran, CranListe.entrouverte);
        // Avant la première, la dernière ; après la dernière, la première.
        expect(explo.glisser(-1)?.cle, ordre.last);
        expect(explo.glisser(1)?.cle, ordre.first);
      },
    );

    test('un tap sur la carte replie la liste un instant plus tard, et '
        'l\'adresse en avant redevient la plus pertinente', () async {
      await regarderLiege();
      explo.toucherLieu('c');
      explo.toucherCarte();
      expect(explo.enAvant?.cle, 'c');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(explo.selection, isNull);
      expect(explo.cran, CranListe.repliee);
      expect(explo.enAvant?.cle, explo.lieuxListe.first.cle);
    });

    test('un tap sur la carte suivi d\'un tap sur un lieu : le lieu reste '
        'en avant', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      explo.toucherCarte();
      explo.toucherLieu('c');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(explo.selection?.cle, 'c');
      expect(explo.cran, CranListe.entrouverte);
    });

    test(
      'glisser la liste à un autre cran garde l\'adresse en avant',
      () async {
        await regarderLiege();
        explo.toucherLieu('b');
        explo.choisirCran(CranListe.repliee);
        expect(explo.enAvant?.cle, 'b');
      },
    );

    test('les photos des lignes qui s\'affichent sont signées ensemble, '
        'une fois', () async {
      await regarderLiege();
      final avant = carte.photosDemandees.length;
      expect(explo.photo(_a), isNull);
      expect(explo.photo(_b), isNull);
      expect(explo.photo(_a), isNull);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(carte.photosDemandees.skip(avant), [
        {'photos/a.jpg', 'photos/b.jpg'},
      ]);
      expect(explo.photo(_a), 'https://photo/photos/a.jpg');
      expect(carte.photosDemandees.length, avant + 1);
    });
  });

  group('envie', () {
    test('optimiste : le lieu et l\'adresse en avant changent tout de '
        'suite', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      final envie = explo.basculerEnvie(explo.selection!);
      expect(explo.selection!.estEnvie, isTrue);
      expect(explo.lieux.first.estEnvie, isTrue);
      expect(await envie, isTrue);
      expect(carte.envies, [(id: 'a', envie: true)]);
    });

    test('refusée par la base : tout revient, et rien n\'est rendu', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      carte.refuserEnvie = true;
      expect(await explo.basculerEnvie(explo.selection!), isNull);
      expect(explo.selection!.estEnvie, isFalse);
      expect(explo.lieux.first.estEnvie, isFalse);
    });
  });

  test(
    'changer de mode oublie le lieu touché et recharge les lieux du mode',
    () async {
      await regarderLiege();
      explo.toucherLieu('a');
      await explo.choisirMode(ModeExplorer.maCarte);
      expect(explo.selection, isNull);
      expect(carte.modes.last, ModeExplorer.maCarte);
    },
  );

  test('de Mes adresses à la Constellation : les mêmes lieux, rien à '
      'recharger', () async {
    await regarderLiege();
    await explo.choisirMode(ModeExplorer.mesAdresses);
    final demandes = carte.modes.length;
    final lieux = explo.lieux;
    await explo.choisirMode(ModeExplorer.maCarte);
    expect(carte.modes.length, demandes);
    expect(explo.lieux, same(lieux));
    expect(explo.mode, ModeExplorer.maCarte);
  });

  group('d\'une vue à l\'autre', () {
    late DateTime heure;
    late int ecritures;
    setUp(() {
      heure = DateTime(2026, 12, 17, 12);
      ecritures = 0;
      explo.dispose();
      explo = Explorateur(
        carte: carte,
        delaiFermeture: Duration.zero,
        maintenant: () => heure,
        ecritures: () => ecritures,
      );
      carte.parMode[ModeExplorer.mesAdresses] = [_a];
    });

    test('revenir à une vue déjà lue : elle est là tout de suite, sans rien '
        'redemander', () async {
      await explo.charger();
      await explo.choisirMode(ModeExplorer.mesAdresses);
      expect(carte.modes, hasLength(2));
      final retour = explo.choisirMode(ModeExplorer.cercle);
      expect(explo.lieux, hasLength(4));
      await retour;
      expect(carte.modes, hasLength(2));
    });

    test('lue depuis un moment : montrée, puis relue', () async {
      await explo.charger();
      await explo.choisirMode(ModeExplorer.mesAdresses);
      heure = heure.add(const Duration(minutes: 3));
      carte.lieux = [_a, _b];
      final retour = explo.choisirMode(ModeExplorer.cercle);
      expect(explo.lieux, hasLength(4));
      await retour;
      expect(explo.lieux, hasLength(2));
      expect(carte.modes, hasLength(3));
    });

    test('de retour d\'une fiche : rien à relire, sauf si j\'ai écrit '
        'quelque chose ou si la lecture date', () async {
      await explo.charger();
      expect(await explo.revenir(), isTrue);
      expect(carte.modes, hasLength(1));
      ecritures++;
      await explo.revenir();
      expect(carte.modes, hasLength(2));
      await explo.revenir();
      expect(carte.modes, hasLength(2));
      heure = heure.add(const Duration(minutes: 3));
      await explo.revenir();
      expect(carte.modes, hasLength(3));
    });

    test('un moment publié entre-temps : l\'autre vue est relue', () async {
      await explo.charger();
      await explo.choisirMode(ModeExplorer.mesAdresses);
      ecritures++;
      await explo.choisirMode(ModeExplorer.cercle);
      expect(carte.modes, hasLength(3));
    });

    test('une lecture partie pour l\'autre vue ne la ramène pas', () async {
      await explo.charger();
      await explo.choisirMode(ModeExplorer.mesAdresses);
      carte.retenir = true;
      final lente = explo.charger();
      await explo.choisirMode(ModeExplorer.cercle);
      carte.retenues.single.complete([_a]);
      await lente;
      expect(explo.mode, ModeExplorer.cercle);
      expect(explo.lieux, hasLength(4));
      expect(explo.chargement, isFalse);
    });

    test('une envie ajoutée se voit dans l\'autre vue, et la vue des '
        'envies est relue', () async {
      await explo.choisirMode(ModeExplorer.envies);
      await explo.choisirMode(ModeExplorer.mesAdresses);
      await explo.choisirMode(ModeExplorer.cercle);
      await explo.basculerEnvie(_a);
      await explo.choisirMode(ModeExplorer.mesAdresses);
      expect(explo.lieux.single.estEnvie, isTrue);
      final demandes = carte.modes.length;
      await explo.choisirMode(ModeExplorer.envies);
      expect(carte.modes, hasLength(demandes + 1));
    });

    test('d\'autres filtres : tout se relit', () async {
      await explo.charger();
      await explo.choisirMode(ModeExplorer.mesAdresses);
      await explo.appliquerFiltres(const FiltresCarte(coupsDeCoeur: true));
      final demandes = carte.modes.length;
      await explo.choisirMode(ModeExplorer.cercle);
      expect(carte.modes, hasLength(demandes + 1));
    });
  });

  test('d\'autres filtres oublient le lieu touché et rechargent', () async {
    await regarderLiege();
    explo.toucherLieu('a');
    await explo.appliquerFiltres(const FiltresCarte(coupsDeCoeur: true));
    expect(explo.selection, isNull);
    expect(explo.filtres.coupsDeCoeur, isTrue);
    expect(explo.rienDuTout, contains('ces filtres'));
  });

  group('le réseau étendu', () {
    // Une adresse du seul réseau étendu à Liège, et une que mes
    // abonnements connaissent déjà : elle n'apparaît pas deux fois.
    const etendue = LieuCarte(
      restaurantId: 'e',
      nom: 'e',
      ville: 'Liège',
      latitude: 50.64,
      longitude: 5.57,
      etendus: 2,
    );
    const doublon = LieuCarte(
      restaurantId: 'a',
      nom: 'a',
      ville: 'Liège',
      latitude: 50.64,
      longitude: 5.560,
      etendus: 1,
    );

    setUp(() => carte.etendus = [etendue, doublon]);

    Future<void> deTresPres() async {
      await explo.charger();
      explo.voirZone(_liege, 15);
      await pumpEventQueue();
    }

    test('pas de base : de loin, rien n\'est demandé', () async {
      await regarderLiege();
      await pumpEventQueue();
      expect(explo.reseauEtenduMontre, isFalse);
      expect(carte.demandesEtendues, isEmpty);
      expect(explo.lieux.map((l) => l.cle), ['a', 'b', 'c', 'bxl']);
    });

    test('de près, là où mes abonnements ont moins de 5 adresses : il '
        's\'ajoute, sans doublon', () async {
      await deTresPres();
      expect(explo.reseauEtenduMontre, isTrue);
      expect(carte.demandesEtendues, hasLength(1));
      expect(
        carte.demandesEtendues.single.zone.contientZone(_liege),
        isTrue,
        reason: 'la zone regardée, avec de la marge',
      );
      expect(explo.lieux.map((l) => l.cle), ['a', 'b', 'c', 'bxl', 'e']);
      expect(explo.lieuxVisibles.map((l) => l.cle), contains('e'));
    });

    test('de près, mais assez d\'adresses de mes abonnements : rien de '
        'plus', () async {
      carte.lieux = [
        for (var i = 0; i < minimumAdressesReseau; i++)
          _lieu('r$i', 5.56 + i / 1000),
      ];
      await deTresPres();
      expect(explo.reseauEtenduMontre, isFalse);
      expect(carte.demandesEtendues, isEmpty);
    });

    test('venu de lui-même : l\'écran est prévenu une fois, sa puce le '
        'dit ; il reste en bougeant un peu, et s\'en va quand mes '
        'abonnements ont de nouveau assez d\'adresses à l\'écran', () async {
      expect(explo.avisReseauEtendu, 0);
      await deTresPres();
      expect(explo.reseauEtenduAuto, isTrue);
      expect(explo.avisReseauEtendu, 1);
      expect(explo.filtres.reseauEtendu, isFalse);

      // Un peu plus loin, toujours peu d'adresses : pas de nouvel avis.
      explo.voirZone(_liege, 14.5);
      expect(explo.reseauEtenduAuto, isTrue);
      expect(explo.avisReseauEtendu, 1);

      // En reculant, assez d'adresses de mes abonnements : il s'en va.
      carte.lieux = [
        for (var i = 0; i < adressesSansReseauEtendu; i++)
          _lieu('r$i', 5.56 + i / 1000),
      ];
      await explo.charger();
      explo.voirZone(_liege, 12);
      expect(explo.reseauEtenduAuto, isFalse);
      expect(explo.reseauEtenduMontre, isFalse);
      expect(explo.lieux.map((l) => l.cle), isNot(contains('e')));
    });

    test('entre les deux seuils, il ne clignote pas', () async {
      await deTresPres();
      expect(explo.reseauEtenduAuto, isTrue);
      // Six adresses : assez pour ne pas venir, pas assez pour partir.
      carte.lieux = [
        for (var i = 0; i < minimumAdressesReseau + 1; i++)
          _lieu('r$i', 5.56 + i / 1000),
      ];
      await explo.charger();
      explo.voirZone(_liege, 15);
      expect(explo.reseauEtenduAuto, isTrue);
    });

    test('ailleurs qu\'en Abonnements, il attend : en revenant, il est '
        'encore là, sans nouvel avis', () async {
      await deTresPres();
      await explo.choisirMode(ModeExplorer.envies);
      expect(explo.reseauEtenduAuto, isFalse);
      await explo.choisirMode(ModeExplorer.cercle);
      expect(explo.reseauEtenduAuto, isTrue);
      expect(explo.avisReseauEtendu, 1);
    });

    test('« Voir N adresses » suit le même écart : déjà là, il compte '
        'encore entre les deux seuils', () async {
      await deTresPres();
      carte.lieux = [
        for (var i = 0; i < minimumAdressesReseau + 1; i++)
          _lieu('r$i', 5.56 + i / 1000),
      ];
      expect(
        await explo.compterAvec(const FiltresCarte(familles: {'Bar'})),
        minimumAdressesReseau + 3,
        reason:
            'six adresses de mes abonnements, et « e » et « a » du '
            'réseau étendu (« a » n\'est plus chez eux)',
      );
    });

    test('sa puce touchée : il s\'en va et ne revient plus seul, tant '
        'qu\'on ne le redemande pas dans les filtres', () async {
      await deTresPres();
      explo.retirerReseauEtenduAuto();
      expect(explo.reseauEtenduMontre, isFalse);
      expect(explo.lieux.map((l) => l.cle), isNot(contains('e')));
      explo.voirZone(_liege, 16);
      expect(explo.reseauEtenduMontre, isFalse);
      expect(explo.avisReseauEtendu, 1);

      await explo.appliquerFiltres(const FiltresCarte(reseauEtendu: true));
      await explo.appliquerFiltres(const FiltresCarte());
      explo.voirZone(_liege, 15.5);
      expect(explo.reseauEtenduAuto, isTrue);
    });

    test('demandé dans les filtres : à tout zoom', () async {
      await explo.charger();
      explo.voirZone(_liege, 8);
      await explo.appliquerFiltres(const FiltresCarte(reseauEtendu: true));
      await pumpEventQueue();
      expect(explo.reseauEtenduMontre, isTrue);
      expect(explo.lieux.map((l) => l.cle), contains('e'));
    });

    test('jamais avec un filtre qu\'il ne sait pas suivre, ni hors de la '
        'vue de mes abonnements', () async {
      await deTresPres();
      await explo.appliquerFiltres(
        const FiltresCarte(reseauEtendu: true, coupsDeCoeur: true),
      );
      expect(explo.reseauEtenduMontre, isFalse);
      expect(explo.lieux.map((l) => l.cle), isNot(contains('e')));

      await explo.appliquerFiltres(const FiltresCarte(reseauEtendu: true));
      await explo.choisirMode(ModeExplorer.envies);
      expect(explo.reseauEtenduMontre, isFalse);
      expect(explo.lieux.map((l) => l.cle), isNot(contains('e')));
    });

    test('la cuisine choisie le filtre aussi', () async {
      await deTresPres();
      await explo.appliquerFiltres(const FiltresCarte(familles: {'Bar'}));
      await pumpEventQueue();
      expect(carte.demandesEtendues.last.categories, contains('Wine Bar'));
    });

    test('bouger dans la zone déjà demandée ne redemande rien ; en sortir, '
        'si', () async {
      await deTresPres();
      explo.voirZone(
        const ZoneCarte(sud: 50.62, ouest: 5.55, nord: 50.66, est: 5.62),
        15.5,
      );
      expect(carte.demandesEtendues, hasLength(1));
      explo.voirZone(
        const ZoneCarte(sud: 50.80, ouest: 4.30, nord: 50.90, est: 4.40),
        15,
      );
      expect(carte.demandesEtendues, hasLength(2));
    });

    test('en reculant sans plus d\'adresses de mes abonnements, il '
        'reste', () async {
      await deTresPres();
      explo.voirZone(_liege, 12);
      expect(explo.reseauEtenduMontre, isTrue);
      expect(explo.lieux.map((l) => l.cle), contains('e'));
    });

    test('« Voir N adresses » le compte aussi', () async {
      await explo.charger();
      explo.voirZone(_liege, 15);
      expect(await explo.compterAvec(FiltresCarte.aucun), 4);
    });

    test('une adresse du réseau étendu s\'ouvre et s\'enregistre', () async {
      await deTresPres();
      final lieu = explo.toucherLieu('e');
      expect(lieu?.duReseauEtendu, isTrue);
      expect(await explo.basculerEnvie(lieu!), isTrue);
      expect(explo.lieux.firstWhere((l) => l.cle == 'e').estEnvie, isTrue);
    });
  });
}
