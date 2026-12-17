import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Une réponse de Google Places (API « New ») telle qu'elle arrive, avec
/// les champs que l'app demande.
Map<String, dynamic> _reponseGoogle() => {
  'places': [
    {
      'id': 'ChIJbibo',
      'displayName': {'text': 'Bibo', 'languageCode': 'fr'},
      'formattedAddress': 'Rue du Pont 16, 4000 Liège, Belgique',
      'location': {'latitude': 50.6445, 'longitude': 5.5745},
      'primaryType': 'italian_restaurant',
      'types': [
        'italian_restaurant',
        'restaurant',
        'food',
        'point_of_interest',
        'establishment',
      ],
      'addressComponents': [
        {
          'longText': '16',
          'types': ['street_number'],
        },
        {
          'longText': 'Rue du Pont',
          'types': ['route'],
        },
        {
          'longText': 'Liège',
          'types': ['locality', 'political'],
        },
        {
          'longText': '4000',
          'types': ['postal_code'],
        },
      ],
    },
    {
      'id': 'ChIJbanque',
      'displayName': {'text': 'Banque du Pont'},
      'formattedAddress': 'Rue du Pont 2, 4000 Liège, Belgique',
      'location': {'latitude': 50.6446, 'longitude': 5.5746},
      'primaryType': 'bank',
      'types': ['bank', 'finance', 'point_of_interest', 'establishment'],
    },
    {
      'id': 'ChIJparis',
      'displayName': {'text': 'Le Comptoir'},
      'formattedAddress': '9 Carrefour de l’Odéon, 75006 Paris, France',
      'location': {'latitude': 48.8519, 'longitude': 2.3389},
      'primaryType': 'restaurant',
      'types': ['restaurant', 'bar', 'food'],
      'addressComponents': [
        {
          'longText': 'Paris',
          'types': ['locality', 'political'],
        },
      ],
    },
    // Sans position : laissé.
    {
      'id': 'ChIJsanspos',
      'displayName': {'text': 'Fantôme'},
      'types': ['restaurant'],
    },
  ],
};

/// Les appels faits à Google, et ce qu'il répond.
class _Google {
  _Google([Map<String, dynamic>? reponse])
    : _reponse = reponse ?? _reponseGoogle();

  final Map<String, dynamic> _reponse;
  final appels =
      <({String methode, Map<String, dynamic> corps, String champs})>[];

  Future<Map<String, dynamic>> appel(
    String methode,
    Map<String, dynamic> corps,
    String champs,
  ) async {
    appels.add((methode: methode, corps: corps, champs: champs));
    return _reponse;
  }
}

void main() {
  group('les lieux d\'une réponse de Google', () {
    test('prêts pour l\'app : nom, ville, adresse sans la ville, position, '
        'catégories de l\'app, référence', () {
      final lieux = lieuxDepuisGoogle(_reponseGoogle());
      expect(lieux.map((l) => l.nom), [
        'Bibo',
        'Banque du Pont',
        'Le Comptoir',
      ]);
      final bibo = lieux.first;
      expect(bibo.ville, 'Liège');
      expect(bibo.adresse, 'Rue du Pont 16');
      expect(bibo.latitude, 50.6445);
      expect(bibo.longitude, 5.5745);
      expect(bibo.categories, ['Italian Restaurant']);
      expect(bibo.annuaire, (source: 'google', id: 'ChIJbibo'));
      expect(bibo.restaurantId, isNull);
      expect(bibo.fsqPlaceId, isNull);
      expect(bibo.estManuel, isFalse);
      expect(bibo.distanceM, isNull);
      // Une adresse française : le numéro devant.
      expect(lieux.last.adresse, '9 Carrefour de l’Odéon');
      expect(lieux.last.ville, 'Paris');
    });

    test('la distance, quand on donne un point', () {
      final bibo = lieuxDepuisGoogle(
        _reponseGoogle(),
        latitude: 50.6445,
        longitude: 5.5755,
      ).first;
      expect(bibo.distanceM, closeTo(70, 10));
    });

    test('une réponse vide ou sans lieux : rien', () {
      expect(lieuxDepuisGoogle({}), isEmpty);
      expect(lieuxDepuisGoogle({'places': []}), isEmpty);
    });

    test('un hôtel qui a son bar : laissé', () {
      expect(
        lieuxDepuisGoogle({
          'places': [
            {
              'id': 'ChIJcorinthia',
              'displayName': {'text': 'Corinthia Grand Hotel Astoria Brussels'},
              'location': {'latitude': 50.85, 'longitude': 4.36},
              'primaryType': 'hotel',
              'types': ['hotel', 'lodging', 'bar', 'restaurant'],
            },
          ],
        }),
        isEmpty,
      );
    });

    test('un hypermarché qui a sa boulangerie : laissé', () {
      expect(
        lieuxDepuisGoogle({
          'places': [
            {
              'id': 'ChIJcarrefour',
              'displayName': {'text': 'Carrefour Athis-Mons'},
              'location': {'latitude': 48.71, 'longitude': 2.37},
              'primaryType': 'hypermarket',
              'types': ['hypermarket', 'supermarket', 'bakery', 'food'],
            },
          ],
        }),
        isEmpty,
      );
    });
  });

  group('les catégories de Google, dans le vocabulaire de l\'app', () {
    test('mot à mot quand c\'est possible, sinon traduites', () {
      expect(categoriesDepuisGoogle('italian_restaurant', const []), [
        'Italian Restaurant',
      ]);
      expect(categoriesDepuisGoogle('middle_eastern_restaurant', const []), [
        'Middle Eastern Restaurant',
      ]);
      expect(categoriesDepuisGoogle('pizza_restaurant', const []), [
        'Pizzeria',
      ]);
      expect(categoriesDepuisGoogle('cafe', const []), ['Café']);
      expect(categoriesDepuisGoogle('hamburger_restaurant', const []), [
        'Burger Joint',
      ]);
      // Les mêmes libellés que l'annuaire Foursquare.
      expect(
        libelleCategorie(categoriesDepuisGoogle('italian_restaurant', [])[0]),
        libelleCategorie('Italian Restaurant'),
      );
    });

    test('le type principal d\'abord, « Restaurant » seul s\'il n\'y a rien '
        'de plus précis, trois au plus', () {
      expect(categoriesDepuisGoogle('restaurant', ['restaurant', 'food']), [
        'Restaurant',
      ]);
      expect(
        categoriesDepuisGoogle('restaurant', ['bar', 'restaurant', 'food']),
        ['Bar'],
      );
      expect(
        categoriesDepuisGoogle('wine_bar', [
          'wine_bar',
          'bar',
          'cafe',
          'bakery',
          'restaurant',
        ]),
        ['Wine Bar', 'Bar', 'Café'],
      );
    });

    test('ni restaurant, ni bar, ni café : aucune', () {
      expect(categoriesDepuisGoogle('bank', ['bank', 'finance']), isEmpty);
      expect(categoriesDepuisGoogle(null, const []), isEmpty);
    });
  });

  group('les appels à Google', () {
    test('chercher un nom : Text Search, en français, autour de moi, '
        'seulement les lieux où l\'on mange', () async {
      final google = _Google();
      final lieux = await ApiGooglePlaces(
        'cle',
        appel: google.appel,
      ).rechercher('bibo', latitude: 50.64, longitude: 5.57);
      expect(lieux.map((l) => l.nom), ['Bibo', 'Le Comptoir']);
      expect(lieux.first.distanceM, isNotNull);
      final appel = google.appels.single;
      expect(appel.methode, 'places:searchText');
      expect(appel.champs, ApiGooglePlaces.champs);
      expect(appel.corps['textQuery'], 'bibo');
      expect(appel.corps['languageCode'], 'fr');
      expect(appel.corps['locationBias'], {
        'circle': {
          'center': {'latitude': 50.64, 'longitude': 5.57},
          'radius': ApiGooglePlaces.rayonBiaisM,
        },
      });
    });

    test('sans position : sans biais ; moins de deux lettres ou sans clé : '
        'aucun appel', () async {
      final google = _Google();
      final annuaire = ApiGooglePlaces('cle', appel: google.appel);
      await annuaire.rechercher('bibo');
      expect(google.appels.single.corps.containsKey('locationBias'), isFalse);
      expect(await annuaire.rechercher('b'), isEmpty);
      final sansCle = ApiGooglePlaces('', appel: google.appel);
      expect(await sansCle.rechercher('bibo'), isEmpty);
      expect(
        await sansCle.lieuxProches(latitude: 50.6, longitude: 5.5),
        isEmpty,
      );
      expect(google.appels, hasLength(1));
    });

    test('autour d\'un point : Nearby Search, du plus proche au plus loin, '
        'dans les limites de Google', () async {
      final google = _Google();
      final annuaire = ApiGooglePlaces('cle', appel: google.appel);
      await annuaire.lieuxProches(
        latitude: 50.64,
        longitude: 5.57,
        rayonM: 80000,
        limite: 50,
      );
      final corps = google.appels.single.corps;
      expect(google.appels.single.methode, 'places:searchNearby');
      expect(corps['includedTypes'], ApiGooglePlaces.typesOuLOnMange);
      expect(corps['rankPreference'], 'DISTANCE');
      expect(corps['maxResultCount'], 20);
      expect(
        (corps['locationRestriction'] as Map)['circle']['radius'],
        ApiGooglePlaces.rayonMaxM,
      );
    });

    test('une zone de la carte : le cercle qui touche ses coins, les plus '
        'connus d\'abord', () async {
      final google = _Google();
      await ApiGooglePlaces('cle', appel: google.appel).lieuxDansZone(
        const ZoneCarte(sud: 50.63, ouest: 5.56, nord: 50.65, est: 5.58),
      );
      final corps = google.appels.single.corps;
      expect(corps['rankPreference'], 'POPULARITY');
      final cercle = (corps['locationRestriction'] as Map)['circle'] as Map;
      expect(cercle['center'], {'latitude': 50.64, 'longitude': 5.57});
      expect(cercle['radius'] as double, closeTo(1320, 30));
    });
  });

  group('les adresses et les villes, partout', () {
    Map<String, dynamic> lieu({
      String? adresse,
      List<Map<String, dynamic>>? composantes,
      String? nom = 'Lieu',
      String? principal = 'restaurant',
      List<String> types = const ['restaurant'],
    }) => {
      'places': [
        {
          'id': 'ChIJx',
          'displayName': ?nom == null ? null : {'text': '  $nom  '},
          'formattedAddress': ?adresse,
          'location': {'latitude': 51.5, 'longitude': -0.1},
          'primaryType': ?principal,
          'types': types,
          'addressComponents': ?composantes,
        },
      ],
    };
    Map<String, dynamic> composante(String texte, String type) => {
      'longText': texte,
      'types': [type],
    };

    test('Royaume-Uni : la ville est la « postal_town »', () {
      final l = lieuxDepuisGoogle(
        lieu(
          adresse: '12 Fleet St, London EC4Y 1AA, UK',
          composantes: [composante('London', 'postal_town')],
        ),
      ).single;
      // Gardée en français, lue dans la langue de chacun (nomVilleLisible).
      expect(l.ville, 'Londres');
      expect(l.adresse, '12 Fleet St');
    });

    test('une ville flamande garde son nom français (Google, même en '
        'français, rend « Brugge »), et l’adresse perd bien la ville', () {
      final l = lieuxDepuisGoogle(
        lieu(
          adresse: 'Markt 7, 8000 Brugge, Belgique',
          composantes: [composante('Brugge', 'locality')],
        ),
      ).single;
      expect(l.ville, 'Bruges');
      expect(l.adresse, 'Markt 7');
    });

    test('sans commune : l’échelon au-dessus ; sans rien : vide', () {
      expect(
        lieuxDepuisGoogle(
          lieu(
            composantes: [
              composante(
                'Arrondissement de Liège',
                'administrative_area_level_2',
              ),
            ],
          ),
        ).single.ville,
        'Arrondissement de Liège',
      );
      expect(lieuxDepuisGoogle(lieu()).single.ville, '');
    });

    test('sans rue (code postal d’abord, ou la ville seule) : pas '
        'd’adresse', () {
      expect(
        lieuxDepuisGoogle(lieu(adresse: '4000 Liège, Belgique')).single.adresse,
        isNull,
      );
      expect(
        lieuxDepuisGoogle(
          lieu(
            adresse: 'Liège, Belgique',
            composantes: [composante('Liège', 'locality')],
          ),
        ).single.adresse,
        isNull,
      );
      expect(lieuxDepuisGoogle(lieu()).single.adresse, isNull);
    });

    test('le nom sans espaces autour ; sans nom : laissé', () {
      expect(lieuxDepuisGoogle(lieu()).single.nom, 'Lieu');
      expect(lieuxDepuisGoogle(lieu(nom: null)), isEmpty);
    });

    test('sans type principal : les catégories viennent des types', () {
      expect(
        lieuxDepuisGoogle(
          lieu(principal: null, types: ['fast_food_restaurant', 'restaurant']),
        ).single.categories,
        ['Fast Food Restaurant'],
      );
    });
  });

  test('la source se choisit par son nom ; Foursquare par défaut', () {
    expect(SourceAnnuaire.depuisNom('google'), SourceAnnuaire.google);
    expect(SourceAnnuaire.depuisNom(' Google '), SourceAnnuaire.google);
    expect(SourceAnnuaire.depuisNom(''), SourceAnnuaire.foursquare);
    expect(SourceAnnuaire.depuisNom('inconnue'), SourceAnnuaire.foursquare);
  });
}
