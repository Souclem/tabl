import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

/// Ce que rend la base pour l'annuaire Google : des restaurants de Tabl
/// (et, d'une base pas encore à jour, des lieux de Foursquare), et ce
/// qu'on lui demande d'enregistrer.
class _Tabl extends RestaurantsTablSimule {
  _Tabl(this.lieux, {this.groupes = const [], this.existants = const {}});

  final List<LieuRestaurant> lieux;
  final List<GroupeLieux> groupes;

  /// Les restaurants déjà reliés à Google : `lieu_google_id` → id.
  final Map<String, String> existants;
  final crees = <(String, LienAnnuaire)>[];
  final cherches = <LienAnnuaire>[];

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => lieux;

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async => lieux;

  @override
  Future<LieuxDeZone> lieuxDansZone(
    ZoneCarte zone, {
    required int zoom,
  }) async => (lieux: lieux, groupes: groupes);

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() async => const [
    LieuRestaurant.personnel(nom: 'Chez mes parents', restaurantId: 'p1'),
  ];

  @override
  Future<String?> idSansAnnuaire(LieuRestaurant lieu) async =>
      lieu.restaurantId ??
      (lieu.estManuel || lieu.personnel ? 'commun-${lieu.nom}' : null);

  @override
  Future<String?> idPar(LienAnnuaire lien) async {
    cherches.add(lien);
    return existants[lien.valeur];
  }

  @override
  Future<String> creer(LieuRestaurant lieu, LienAnnuaire lien) async {
    crees.add((lieu.nom, lien));
    return 'cree-${lieu.nom}';
  }
}

/// L'API de Google : rend [lieux], ou tombe en panne.
class _Api implements ApiLieux {
  _Api(this.lieux, {this.panne = false});

  final List<LieuRestaurant> lieux;
  final bool panne;
  var appels = 0;

  Future<List<LieuRestaurant>> _rendre() async {
    appels++;
    if (panne) throw StateError('clé refusée');
    return lieux;
  }

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) => _rendre();

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) => _rendre();

  @override
  Future<List<LieuRestaurant>> lieuxDansZone(ZoneCarte zone) => _rendre();
}

/// La table `lieux_google` : les identifiants déjà gardés.
class _LieuxGoogle implements LieuxGoogle {
  _LieuxGoogle([this.connus = const {}]);

  /// `place_id` → id de la ligne.
  final Map<String, String> connus;
  final demandes = <String>[];

  @override
  Future<({String id, bool nouveau})> lien(String placeId) async {
    demandes.add(placeId);
    final connu = connus[placeId];
    return connu != null
        ? (id: connu, nouveau: false)
        : (id: 'lg-$placeId', nouveau: true);
  }
}

AnnuaireGoogle _annuaire(_Tabl tabl, {_Api? api, _LieuxGoogle? lieux}) =>
    AnnuaireGoogle(
      tabl: tabl,
      api: api ?? _Api(const []),
      lieux: lieux ?? _LieuxGoogle(),
    );

LieuRestaurant _tabl(String nom, {double lat = 50.64, double? distance}) =>
    LieuRestaurant(
      nom: nom,
      ville: 'Liège',
      restaurantId: 'r-$nom',
      latitude: lat,
      longitude: 5.57,
      distanceM: distance,
    );

LieuRestaurant _foursquare(String nom, {String? restaurantId}) =>
    LieuRestaurant(
      nom: nom,
      ville: 'Liège',
      restaurantId: restaurantId,
      fsqPlaceId: 'fsq-$nom',
      latitude: 50.64,
      longitude: 5.57,
    );

LieuRestaurant _google(String nom, {double lat = 50.64, double? distance}) =>
    LieuRestaurant(
      nom: nom,
      ville: 'Liège',
      latitude: lat,
      longitude: 5.57,
      distanceM: distance,
      annuaire: (source: 'google', id: 'ChIJ-$nom'),
    );

const _zone = ZoneCarte(sud: 50.63, ouest: 5.56, nord: 50.65, est: 5.58);

void main() {
  test('c’est l’annuaire Google', () {
    expect(_annuaire(_Tabl(const [])).source, SourceAnnuaire.google);
  });

  group('chercher', () {
    test('les restaurants de Tabl et Google, sans rien de Foursquare ni ce '
        'que Tabl a déjà', () async {
      final annuaire = _annuaire(
        _Tabl([
          _tabl('Bibo'),
          _foursquare('Bibo Bar'),
          _foursquare('Bibo Café', restaurantId: 'r-fsq'),
        ]),
        api: _Api([
          // Le même que celui de Tabl, à quelques mètres : une fois.
          _google('Bibo', lat: 50.6401),
          // Le même nom à 2 km : un autre restaurant.
          _google('Bibo', lat: 50.66),
          _google('Bibonne'),
        ]),
      );
      final lieux = await annuaire.rechercher('bibo');
      expect(lieux.map((l) => (l.nom, l.restaurantId != null)), [
        ('Bibo', true),
        ('Bibo', false),
        ('Bibonne', false),
      ]);
    });

    test('le nom le plus proche de ce qui est tapé d’abord, même venu de '
        'Google ; à égalité, Tabl d’abord', () async {
      final annuaire = _annuaire(
        _Tabl([_tabl('Le Bistrot de Kabuki'), _tabl('Kabuki Sushi')]),
        api: _Api([
          _google('Kabuki', lat: 50.7),
          _google('Kabuki Ramen', lat: 50.7),
        ]),
      );
      expect((await annuaire.rechercher('Kabuki')).map((l) => l.nom), [
        'Kabuki',
        'Kabuki Sushi',
        'Kabuki Ramen',
        'Le Bistrot de Kabuki',
      ]);
    });

    test('moins de deux lettres : rien, aucun appel', () async {
      final api = _Api([_google('Bibo')]);
      final annuaire = _annuaire(_Tabl([_tabl('Bibo')]), api: api);
      expect(await annuaire.rechercher('b'), isEmpty);
      expect(api.appels, 0);
    });

    test('deux lettres : Tabl seul, Google n\'est pas appelé', () async {
      final api = _Api([_google('Bibonne')]);
      final annuaire = _annuaire(_Tabl([_tabl('Bibo')]), api: api);
      expect((await annuaire.rechercher('bi')).map((l) => l.nom), ['Bibo']);
      expect(api.appels, 0);
      await annuaire.rechercher('bib');
      expect(api.appels, 1);
    });

    test('Google en panne : les restaurants de Tabl restent', () async {
      final annuaire = _annuaire(
        _Tabl([_tabl('Bibo')]),
        api: _Api(const [], panne: true),
      );
      expect((await annuaire.rechercher('bibo')).map((l) => l.nom), ['Bibo']);
      expect(
        await annuaire.lieuxProches(latitude: 50.64, longitude: 5.57),
        hasLength(1),
      );
      expect(
        (await annuaire.lieuxDansZone(_zone, zoom: 15)).lieux,
        hasLength(1),
      );
    });

    test('autour d’un point : ensemble, du plus proche au plus loin, à la '
        'limite demandée', () async {
      final annuaire = _annuaire(
        _Tabl([
          _tabl('Loin', distance: 200),
          _tabl('Près', distance: 20),
          _foursquare('Foursquare'),
        ]),
        api: _Api([
          _google('Entre', lat: 50.65, distance: 90),
          _google('Tout près', lat: 50.66, distance: 5),
        ]),
      );
      final lieux = await annuaire.lieuxProches(
        latitude: 50.64,
        longitude: 5.57,
        limite: 3,
      );
      expect(lieux.map((l) => l.nom), ['Tout près', 'Près', 'Entre']);
    });

    test('la carte : Google seulement en zoomant assez ; les groupes de la '
        'base restent', () async {
      final api = _Api([_google('Bibonne')]);
      final annuaire = _annuaire(
        _Tabl(
          [_tabl('Bibo'), _foursquare('Foursquare')],
          groupes: const [(latitude: 50.6, longitude: 5.5, nombre: 12)],
        ),
        api: api,
      );
      final loin = await annuaire.lieuxDansZone(
        _zone,
        zoom: AnnuaireGoogle.zoomApi - 1,
      );
      expect(loin.lieux.map((l) => l.nom), ['Bibo']);
      expect(loin.groupes, hasLength(1));
      expect(api.appels, 0);

      final pres = await annuaire.lieuxDansZone(
        _zone,
        zoom: AnnuaireGoogle.zoomApi,
      );
      expect(pres.lieux.map((l) => l.nom), ['Bibo', 'Bibonne']);
      expect(api.appels, 1);
    });

    test('mes lieux personnels : ceux de la base', () async {
      final annuaire = _annuaire(_Tabl(const []));
      expect(
        (await annuaire.mesLieuxPersonnels()).single.nom,
        'Chez mes parents',
      );
    });
  });

  group('enregistrer', () {
    test('déjà dans Tabl, personnel ou saisi à la main : la base commune, '
        'sans Google', () async {
      final lieux = _LieuxGoogle();
      final annuaire = _annuaire(_Tabl(const []), lieux: lieux);
      expect(await annuaire.idPour(_tabl('Bibo')), 'r-Bibo');
      expect(
        await annuaire.idPour(LieuRestaurant.manuel(nom: 'Léon', ville: 'X')),
        'commun-Léon',
      );
      expect(
        await annuaire.idPour(const LieuRestaurant.personnel(nom: 'Maman')),
        'commun-Maman',
      );
      expect(lieux.demandes, isEmpty);
    });

    test('un lieu de Google déjà dans Tabl : le même restaurant', () async {
      final tabl = _Tabl(const [], existants: {'lg-1': 'r-bibo'});
      final annuaire = _annuaire(
        tabl,
        lieux: _LieuxGoogle({'ChIJ-Bibo': 'lg-1'}),
      );
      expect(await annuaire.idPour(_google('Bibo')), 'r-bibo');
      expect(tabl.crees, isEmpty);
    });

    test('un nouveau lieu de Google : son identifiant gardé, puis son '
        'restaurant, relié par lieu_google_id', () async {
      final tabl = _Tabl(const []);
      final lieux = _LieuxGoogle();
      final annuaire = _annuaire(tabl, lieux: lieux);
      expect(await annuaire.idPour(_google('Bibonne')), 'cree-Bibonne');
      expect(lieux.demandes, ['ChIJ-Bibonne']);
      // Identifiant tout neuf : aucun restaurant ne peut s'y relier.
      expect(tabl.cherches, isEmpty);
      expect(tabl.crees, [
        ('Bibonne', (colonne: 'lieu_google_id', valeur: 'lg-ChIJ-Bibonne')),
      ]);
    });

    test('un identifiant gardé sans restaurant (réseau coupé) : le '
        'restaurant est créé', () async {
      final tabl = _Tabl(const []);
      final annuaire = _annuaire(
        tabl,
        lieux: _LieuxGoogle({'ChIJ-Bibo': 'lg-1'}),
      );
      expect(await annuaire.idPour(_google('Bibo')), 'cree-Bibo');
      expect(tabl.cherches.single.valeur, 'lg-1');
    });

    test('un lieu de Foursquare : refusé, jamais mêlé à Google', () async {
      final tabl = _Tabl(const []);
      final annuaire = _annuaire(tabl);
      await expectLater(
        annuaire.idPour(_foursquare('Bibo')),
        throwsArgumentError,
      );
      expect(tabl.crees, isEmpty);
    });
  });
}
