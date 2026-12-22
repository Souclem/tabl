import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import '../carte/lieu_carte.dart';
import 'annuaire_restaurants.dart';
import 'distance.dart';
import 'lieu_restaurant.dart';

import '../../l10n/textes.dart';
import '../carte/noms_villes.dart';

/// Un appel à Google Places : la méthode (« places:searchText »), le
/// corps de la requête et les champs demandés. Remplacé dans les tests.
typedef AppelGooglePlaces =
    Future<Map<String, dynamic>> Function(
      String methode,
      Map<String, dynamic> corps,
      String champs,
    );

/// [ApiLieux] par Google Places (API « New »,
/// `places.googleapis.com/v1`), consulté en direct depuis le téléphone
/// avec la clé de `app/.env` (`GOOGLE_PLACES_CLE`).
///
/// Chaque appel se paie (Text Search et Nearby Search, avec ces champs :
/// le palier « Pro » de Google) : la feuille ne cherche qu'une fois la
/// frappe posée, et la carte ne l'appelle qu'en zoomant assez
/// (`AnnuaireGoogle.zoomApi`).
///
/// [adresse] : celle de Google par défaut ; un faux serveur pour les
/// essais sans clé (`scripts/faux_google_places.py`, `GOOGLE_PLACES_URL`
/// dans `app/.env`).
class ApiGooglePlaces implements ApiLieux {
  ApiGooglePlaces(String cle, {AppelGooglePlaces? appel, String? adresse})
    : _cle = cle,
      _appel =
          appel ??
          _appelReseau(
            cle,
            adresse == null || adresse.isEmpty ? adresseGoogle : adresse,
          );

  /// L'API « New » de Google Places.
  static const adresseGoogle = 'https://places.googleapis.com/v1';

  /// Au-delà, l'appel est abandonné : la recherche montre sans attendre
  /// les restaurants de Tabl.
  static const delaiMax = Duration(seconds: 8);

  final String _cle;
  final AppelGooglePlaces _appel;

  /// Les champs demandés à Google : ce que l'app montre, rien de plus
  /// (chaque champ en plus peut changer le prix de l'appel).
  static const champs =
      'places.id,places.displayName,places.formattedAddress,'
      'places.location,places.types,places.primaryType,'
      'places.addressComponents';

  /// Toujours la même, quelle que soit celle du téléphone : la ville d'un
  /// restaurant s'enregistre pour tout le monde (« Anvers », jamais
  /// « Antwerpen » selon qui l'a ajouté), et chacun la lit dans sa langue
  /// ([nomVilleLisible]).
  static final _langue = langueDeReference.languageCode;

  /// Les types de lieux où l'on mange ou boit, pour la recherche autour
  /// d'un point (types de la « table A » de Google).
  static const typesOuLOnMange = [
    'restaurant',
    'cafe',
    'coffee_shop',
    'bar',
    'bakery',
    'meal_takeaway',
    'ice_cream_shop',
    'sandwich_shop',
  ];

  /// Autour de moi pendant la frappe : les plus proches remontent, sans
  /// cacher le reste du monde.
  static const rayonBiaisM = 30000.0;

  /// La limite de Google pour une recherche autour d'un point.
  static const rayonMaxM = 50000.0;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    final q = texte.trim();
    if (q.length < 2 || _cle.isEmpty) return const [];
    final reponse = await _appel('places:searchText', {
      'textQuery': q,
      'languageCode': _langue,
      'pageSize': 10,
      if (latitude != null && longitude != null)
        'locationBias': _cercle(latitude, longitude, rayonBiaisM),
    }, champs);
    return lieuxDepuisGoogle(
      reponse,
      latitude: latitude,
      longitude: longitude,
    ).where((l) => l.categories.isNotEmpty).toList();
  }

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async {
    if (_cle.isEmpty) return const [];
    final reponse = await _appel('places:searchNearby', {
      'includedTypes': typesOuLOnMange,
      'maxResultCount': limite.clamp(1, 20),
      'rankPreference': 'DISTANCE',
      'languageCode': _langue,
      'locationRestriction': _cercle(
        latitude,
        longitude,
        rayonM.clamp(1, rayonMaxM).toDouble(),
      ),
    }, champs);
    return lieuxDepuisGoogle(reponse, latitude: latitude, longitude: longitude);
  }

  @override
  Future<List<LieuRestaurant>> lieuxDansZone(ZoneCarte zone) async {
    if (_cle.isEmpty) return const [];
    final lat = (zone.sud + zone.nord) / 2;
    final lng = (zone.ouest + zone.est) / 2;
    // Le cercle qui touche les coins de la zone.
    final rayon = math.min(
      distanceEnMetres(lat, lng, zone.nord, zone.est),
      rayonMaxM,
    );
    final reponse = await _appel('places:searchNearby', {
      'includedTypes': typesOuLOnMange,
      'maxResultCount': 20,
      'rankPreference': 'POPULARITY',
      'languageCode': _langue,
      'locationRestriction': _cercle(lat, lng, math.max(rayon, 1)),
    }, champs);
    return lieuxDepuisGoogle(reponse);
  }

  static Map<String, dynamic> _cercle(
    double latitude,
    double longitude,
    double rayonM,
  ) => {
    'circle': {
      'center': {'latitude': latitude, 'longitude': longitude},
      'radius': rayonM,
    },
  };

  /// L'appel par le réseau. Une clé restreinte à l'app iOS demande
  /// l'identifiant de l'app dans l'en-tête.
  static AppelGooglePlaces _appelReseau(String cle, String racine) =>
      (methode, corps, champs) async {
        final adresse = Uri.parse('$racine/$methode');
        final client = HttpClient()..connectionTimeout = delaiMax;
        try {
          final requete = await client.postUrl(adresse);
          requete.headers
            ..contentType = ContentType.json
            ..set('X-Goog-Api-Key', cle)
            ..set('X-Goog-FieldMask', champs);
          // La clé est restreinte à l'app : Google veut savoir laquelle.
          // Ailleurs qu'Android (les essais sur le Mac compris), l'app iOS.
          if (Platform.isAndroid) {
            requete.headers.set('X-Android-Package', 'be.tabl.app');
          } else {
            requete.headers.set('X-Ios-Bundle-Identifier', 'be.tabl.app');
          }
          // La longueur annoncée : sans elle, le corps part en morceaux
          // (« chunked »), que tous les serveurs ne lisent pas.
          final octets = utf8.encode(jsonEncode(corps));
          requete
            ..contentLength = octets.length
            ..add(octets);
          final reponse = await requete.close().timeout(delaiMax);
          final texte = await reponse
              .transform(utf8.decoder)
              .join()
              .timeout(delaiMax);
          if (reponse.statusCode != 200) {
            throw HttpException(
              'Google Places ${reponse.statusCode} : $texte',
              uri: adresse,
            );
          }
          return jsonDecode(texte) as Map<String, dynamic>;
        } finally {
          client.close();
        }
      };
}

/// Les lieux d'une réponse de Google Places (`places`), prêts pour l'app,
/// avec leur distance à ([latitude], [longitude]) quand on les donne.
/// Un lieu sans identifiant, sans nom ou sans position est laissé, comme
/// un magasin ou un hôtel (un hypermarché qui a sa boulangerie).
List<LieuRestaurant> lieuxDepuisGoogle(
  Map<String, dynamic> reponse, {
  double? latitude,
  double? longitude,
}) {
  final lieux = <LieuRestaurant>[];
  for (final p
      in (reponse['places'] as List? ?? const [])
          .cast<Map<String, dynamic>>()) {
    final id = p['id'] as String?;
    final nom = (p['displayName'] as Map?)?['text'] as String?;
    final position = p['location'] as Map?;
    final lat = (position?['latitude'] as num?)?.toDouble();
    final lng = (position?['longitude'] as num?)?.toDouble();
    if (id == null || nom == null || lat == null || lng == null) continue;
    // Un hypermarché avec sa boulangerie (« Carrefour Athis-Mons »), un
    // hôtel avec son bar : pas un endroit où l'on mange, même autour d'un
    // point (le restaurant d'un hôtel a sa propre fiche).
    if (_pasOuLOnMange.contains(p['primaryType'])) continue;
    final types = [...((p['types'] as List?) ?? const []).cast<String>()];
    lieux.add(
      LieuRestaurant(
        nom: nom.trim(),
        // Google garde le nom officiel d'une ville flamande (« Brugge »),
        // même en français : on enregistre le nom français, comme pour
        // l'annuaire, sinon Bruges serait « Brugge » pour tous.
        ville: nomFrancaisVille(_ville(p) ?? ''),
        adresse: _adresse(p),
        latitude: lat,
        longitude: lng,
        categories: categoriesDepuisGoogle(p['primaryType'] as String?, types),
        distanceM: latitude != null && longitude != null
            ? distanceEnMetres(latitude, longitude, lat, lng)
            : null,
        annuaire: (source: SourceAnnuaire.google.name, id: id),
      ),
    );
  }
  return lieux;
}

/// La commune d'un lieu : « Liège », « Paris », « Ixelles ».
String? _ville(Map<String, dynamic> lieu) {
  final composantes = (lieu['addressComponents'] as List? ?? const [])
      .cast<Map<String, dynamic>>();
  for (final type in const [
    'locality',
    'postal_town',
    'administrative_area_level_3',
    'administrative_area_level_2',
  ]) {
    for (final c in composantes) {
      if ((c['types'] as List? ?? const []).contains(type)) {
        return c['longText'] as String?;
      }
    }
  }
  return null;
}

/// L'adresse sans la ville ni le pays, comme celles de l'annuaire :
/// « Rue du Pont 16, 4000 Liège, Belgique » → « Rue du Pont 16 ».
String? _adresse(Map<String, dynamic> lieu) {
  final complete = lieu['formattedAddress'] as String?;
  if (complete == null) return null;
  final rue = complete.split(',').first.trim();
  // Sans rue, Google commence par le code postal ou la ville.
  if (rue.isEmpty || RegExp(r'^\d{4,5}\s').hasMatch(rue)) return null;
  if (rue == _ville(lieu)) return null;
  return rue;
}

/// Les catégories d'un lieu de Google dans le vocabulaire de l'app, celui
/// de Foursquare (« italian_restaurant » → « Italian Restaurant », que
/// `libelleCategorie` dit « Italien ») : son type principal d'abord, au
/// plus trois. Vide : ni restaurant, ni bar, ni café.
List<String> categoriesDepuisGoogle(String? typePrincipal, List<String> types) {
  final categories = <String>[];
  for (final type in [?typePrincipal, ...types]) {
    final c = _categoriesGoogle[type] ?? _depuisRestaurant(type);
    if (c != null && !categories.contains(c)) categories.add(c);
  }
  // « Restaurant » seul n'ajoute rien à côté d'un type plus précis.
  if (categories.length > 1) categories.remove('Restaurant');
  return categories.take(3).toList();
}

/// Les types principaux d'un magasin ou d'un hôtel, même s'il sert à
/// manger.
const _pasOuLOnMange = {
  'hypermarket', 'supermarket', 'grocery_store', 'convenience_store', //
  'department_store', 'shopping_mall', 'store', 'gas_station', //
  'discount_store', 'warehouse_store', 'market', //
  'hotel', 'lodging', 'motel', 'resort_hotel', 'hostel', //
  'extended_stay_hotel', 'bed_and_breakfast', 'guest_house',
};

/// « middle_eastern_restaurant » → « Middle Eastern Restaurant ».
String? _depuisRestaurant(String type) {
  if (!type.endsWith('_restaurant')) return null;
  return type
      .split('_')
      .map((m) => m.isEmpty ? m : m[0].toUpperCase() + m.substring(1))
      .join(' ');
}

/// Les types de Google qui ne se traduisent pas mot à mot vers les
/// catégories de Foursquare.
const _categoriesGoogle = {
  'restaurant': 'Restaurant',
  'pizza_restaurant': 'Pizzeria',
  'hamburger_restaurant': 'Burger Joint',
  'barbecue_restaurant': 'BBQ Joint',
  'breakfast_restaurant': 'Breakfast Spot',
  'brunch_restaurant': 'Breakfast Spot',
  'vegan_restaurant': 'Vegan and Vegetarian Restaurant',
  'vegetarian_restaurant': 'Vegan and Vegetarian Restaurant',
  'buffet_restaurant': 'Buffet',
  'steak_house': 'Steakhouse',
  'cafe': 'Café',
  'coffee_shop': 'Coffee Shop',
  'tea_house': 'Tea Room',
  'bar': 'Bar',
  'pub': 'Pub',
  'wine_bar': 'Wine Bar',
  'cocktail_bar': 'Cocktail Bar',
  'bakery': 'Bakery',
  'ice_cream_shop': 'Ice Cream Parlor',
  'dessert_shop': 'Dessert Shop',
  'sandwich_shop': 'Sandwich Spot',
  'meal_takeaway': 'Snack Place',
  'cafeteria': 'Cafeteria',
  'diner': 'Diner',
  'deli': 'Deli',
  'food_court': 'Food Court',
};
