import 'dart:async';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

/// Une base qui répond quand le test le décide, et note chaque demande.
class _Base extends RechercheLieuServiceSimule {
  final demandes = <ZoneCarte>[];
  final zooms = <int>[];
  final reponses = <Completer<LieuxDeZone>>[];

  @override
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom}) {
    demandes.add(zone);
    zooms.add(zoom);
    final reponse = Completer<LieuxDeZone>();
    reponses.add(reponse);
    return reponse.future;
  }
}

LieuxDeZone _seuls(List<LieuRestaurant> lieux) =>
    (lieux: lieux, groupes: const <GroupeLieux>[]);

/// Une position qu'on fait attendre.
class _Position implements PositionService {
  _Position(this.reponse);
  final Future<Coordonnees?> reponse;
  @override
  Future<Coordonnees?> positionActuelle() => reponse;
}

LieuRestaurant _lieu(String id, double lat, double lng) => LieuRestaurant(
  restaurantId: id,
  nom: 'Lieu $id',
  ville: 'Liège',
  latitude: lat,
  longitude: lng,
);

/// Quelques rues de Liège, à l'écran.
const _ici = ZoneCarte(sud: 50.640, ouest: 5.565, nord: 50.650, est: 5.580);

ZoneCarte _decalee(ZoneCarte z, double dLat) => ZoneCarte(
  sud: z.sud + dLat,
  ouest: z.ouest,
  nord: z.nord + dLat,
  est: z.est,
);

void main() {
  late _Base base;
  late ChoixSurCarte choix;

  setUp(() {
    base = _Base();
    choix = ChoixSurCarte(
      recherche: base,
      proches: [_lieu('proche', 50.645, 5.572)],
    );
  });
  tearDown(() => choix.dispose());

  test('une seule demande pour la zone regardée, élargie de moitié, au '
      'cran de zoom', () async {
    choix.voirZone(_ici, 16.6);
    expect(base.demandes, hasLength(1));
    expect(base.zooms.single, 16);
    final demandee = base.demandes.single;
    expect(demandee.contientZone(_ici), isTrue);
    expect(demandee.nord - demandee.sud, closeTo(0.020, 1e-9));
    expect(choix.chargement, isTrue);

    base.reponses.single.complete(_seuls([_lieu('a', 50.646, 5.571)]));
    await pumpEventQueue();
    expect(choix.chargement, isFalse);
    expect(choix.lieux.map((l) => l.restaurantId), ['proche', 'a']);
  });

  test('bouger un peu, ou zoomer sans changer de cran : rien de redemandé', () {
    choix.voirZone(_ici, 16);
    choix.voirZone(_decalee(_ici, 0.002), 16.3);
    choix.voirZone(_ici, 16.9);
    expect(base.demandes, hasLength(1));
  });

  test('sortir de la zone demandée : redemandé', () {
    choix.voirZone(_ici, 16);
    choix.voirZone(_decalee(_ici, 0.02), 16);
    expect(base.demandes, hasLength(2));
  });

  test('changer de cran de zoom : redemandé (les groupes en dépendent)', () {
    choix.voirZone(_ici, 15.8);
    choix.voirZone(_ici, 16.1);
    expect(base.zooms, [15, 16]);
    // En s'éloignant aussi, même dans la zone déjà demandée.
    final petite = _ici.elargie(-0.2);
    choix.voirZone(petite, 15.5);
    expect(base.zooms, [15, 16, 15]);
  });

  test('les groupes de la base : à part, jamais touchés', () async {
    choix.voirZone(_ici, 16);
    base.reponses.single.complete((
      lieux: [_lieu('a', 50.646, 5.571)],
      groupes: [(latitude: 50.647, longitude: 5.574, nombre: 12)],
    ));
    await pumpEventQueue();
    expect(choix.groupes.single.nombre, 12);
    expect(choix.lieux.map((l) => l.restaurantId), ['proche', 'a']);
    // La réponse suivante les remplace.
    choix.voirZone(_decalee(_ici, 0.05), 16);
    base.reponses[1].complete(_seuls([_lieu('b', 50.696, 5.571)]));
    await pumpEventQueue();
    expect(choix.groupes, isEmpty);
  });

  test('chaque réponse remplace la précédente : rien ne s\'empile', () async {
    choix.voirZone(_ici, 16);
    base.reponses[0].complete(_seuls([_lieu('a', 50.646, 5.571)]));
    await pumpEventQueue();
    choix.voirZone(_decalee(_ici, 0.05), 16);
    base.reponses[1].complete(_seuls([_lieu('b', 50.696, 5.571)]));
    await pumpEventQueue();
    expect(choix.lieux.map((l) => l.restaurantId), ['proche', 'b']);
  });

  test(
    'une réponse dépassée par une demande plus récente est ignorée',
    () async {
      choix.voirZone(_ici, 16);
      choix.voirZone(_decalee(_ici, 0.05), 16);
      base.reponses[1].complete(_seuls([_lieu('recent', 50.696, 5.571)]));
      await pumpEventQueue();
      base.reponses[0].complete(_seuls([_lieu('ancien', 50.646, 5.571)]));
      await pumpEventQueue();
      expect(choix.lieux.map((l) => l.restaurantId), ['proche', 'recent']);
      expect(choix.chargement, isFalse);
    },
  );

  test('un échec est redemandé au mouvement suivant', () async {
    choix.voirZone(_ici, 16);
    base.reponses[0].completeError(Exception('réseau'));
    await pumpEventQueue();
    expect(choix.chargement, isFalse);
    choix.voirZone(_decalee(_ici, 0.001), 16);
    expect(base.demandes, hasLength(2));
  });

  test('de trop loin : rien de demandé, « rapprochez-vous »', () {
    choix.voirZone(_ici, 12.5);
    expect(base.demandes, isEmpty);
    expect(choix.tropLoin, isTrue);
    choix.voirZone(_ici, 15);
    expect(choix.tropLoin, isFalse);
    expect(base.demandes, hasLength(1));
  });

  test('le restaurant déjà choisi reste, touché, et un lieu s\'en va avec '
      'sa zone', () async {
    final choisi = _lieu('choisi', 50.645, 5.573);
    final autre = ChoixSurCarte(recherche: base, choisi: choisi);
    addTearDown(autre.dispose);
    expect(autre.touche, choisi);
    autre.voirZone(_ici, 16);
    base.reponses[0].complete(_seuls([_lieu('a', 50.646, 5.571)]));
    await pumpEventQueue();
    expect(autre.toucherLieu('a')?.restaurantId, 'a');
    autre.toucherCarte();
    expect(autre.touche, isNull);
    expect(autre.toucherLieu('inconnu'), isNull);
    expect(autre.lieux.map((l) => l.restaurantId), ['choisi', 'a']);
  });

  test('avec les endroits des photos : la distance de chacun', () async {
    final autre = ChoixSurCarte(
      recherche: base,
      endroits: const [(latitude: 50.645, longitude: 5.572)],
    );
    addTearDown(autre.dispose);
    autre.voirZone(_ici, 16);
    base.reponses[0].complete(_seuls([_lieu('a', 50.646, 5.572)]));
    await pumpEventQueue();
    expect(autre.lieux.single.distanceM, closeTo(111, 2));
  });

  test('sans service : la carte montre ce qu\'elle a, sans rien demander', () {
    final sans = ChoixSurCarte(
      recherche: null,
      proches: [_lieu('proche', 50.645, 5.572)],
    );
    addTearDown(sans.dispose);
    sans.voirZone(_ici, 16);
    expect(sans.chargement, isFalse);
    expect(sans.lieux, hasLength(1));
  });

  group('là où la carte s\'ouvre', () {
    const photo = (latitude: 50.64, longitude: 5.57);
    const ici = (latitude: 50.65, longitude: 5.58);
    final choisi = _lieu('choisi', 50.84, 4.35);

    test('l\'endroit des photos, puis là où l\'on est, tout de suite', () {
      expect(
        departChoixSurCarte(endroits: [photo], position: ici, lieux: [choisi]),
        photo,
      );
      expect(departChoixSurCarte(position: ici, lieux: [choisi]), ici);
    });

    test('là où l\'on est, demandé au téléphone, avant le restaurant '
        'choisi', () async {
      final depart = departChoixSurCarte(
        positionService: _Position(Future.value(ici)),
        lieux: [choisi],
      );
      expect(depart, isA<Future<Coordonnees>>());
      expect(await depart, ici);
    });

    test('sans réponse du téléphone : le restaurant choisi, sinon le '
        'départ par défaut', () async {
      final jamais = Completer<Coordonnees?>().future;
      expect(
        await departChoixSurCarte(
          positionService: _Position(jamais),
          lieux: [choisi],
          attente: const Duration(milliseconds: 10),
        ),
        (latitude: 50.84, longitude: 4.35),
      );
      expect(
        await departChoixSurCarte(positionService: _Position(Future.value())),
        departParDefaut,
      );
      expect(
        await departChoixSurCarte(
          positionService: _Position(Future.error(Exception('refusée'))),
        ),
        departParDefaut,
      );
      expect(departChoixSurCarte(), departParDefaut);
    });
  });
}
