import 'dart:convert';
import 'dart:io';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

/// Un petit serveur HTTP local qui joue Google : il garde chaque requête
/// et répond ce qu'on lui dit. Vérifie le vrai chemin réseau de
/// [ApiGooglePlaces] (adresse, en-têtes, corps, erreurs), sans Google.
class _ServeurLocal {
  _ServeurLocal._(this._serveur) {
    _serveur.listen((requete) async {
      final corps = await utf8.decoder.bind(requete).join();
      requetes.add((
        methode: requete.method,
        chemin: requete.uri.path,
        cle: requete.headers.value('X-Goog-Api-Key'),
        champs: requete.headers.value('X-Goog-FieldMask'),
        type: requete.headers.contentType?.mimeType,
        longueur: requete.contentLength,
        morceaux: requete.headers.chunkedTransferEncoding,
        corps: corps.isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(corps) as Map<String, dynamic>,
      ));
      final (code, reponse) = repondre();
      requete.response
        ..statusCode = code
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(reponse));
      await requete.response.close();
    });
  }

  static Future<_ServeurLocal> demarrer() async =>
      _ServeurLocal._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _serveur;
  final requetes =
      <
        ({
          String methode,
          String chemin,
          String? cle,
          String? champs,
          String? type,
          int longueur,
          bool morceaux,
          Map<String, dynamic> corps,
        })
      >[];

  (int, Map<String, dynamic>) Function() repondre = () => (200, const {});

  String get adresse => 'http://127.0.0.1:${_serveur.port}/v1';

  Future<void> arreter() => _serveur.close(force: true);
}

Map<String, dynamic> _bibo() => {
  'places': [
    {
      'id': 'ChIJbibo',
      'displayName': {'text': 'Bibo'},
      'formattedAddress': 'Rue du Pont 16, 4000 Liège, Belgique',
      'location': {'latitude': 50.6445, 'longitude': 5.5745},
      'primaryType': 'italian_restaurant',
      'types': ['italian_restaurant', 'restaurant'],
      'addressComponents': [
        {
          'longText': 'Liège',
          'types': ['locality'],
        },
      ],
    },
  ],
};

void main() {
  late _ServeurLocal serveur;

  setUp(() async => serveur = await _ServeurLocal.demarrer());
  tearDown(() => serveur.arreter());

  test('l’adresse de Google par défaut', () {
    expect(ApiGooglePlaces.adresseGoogle, 'https://places.googleapis.com/v1');
  });

  test('chercher un nom : POST places:searchText, la clé, les champs, du '
      'JSON ; la réponse devient des lieux', () async {
    serveur.repondre = () => (200, _bibo());
    final lieux = await ApiGooglePlaces(
      'ma-cle',
      adresse: serveur.adresse,
    ).rechercher('bibo', latitude: 50.64, longitude: 5.57);

    final r = serveur.requetes.single;
    expect(r.methode, 'POST');
    expect(r.chemin, '/v1/places:searchText');
    expect(r.cle, 'ma-cle');
    expect(r.champs, ApiGooglePlaces.champs);
    expect(r.type, 'application/json');
    // La longueur annoncée, pas des morceaux : tous les serveurs la lisent.
    expect(r.morceaux, isFalse);
    expect(r.longueur, utf8.encode(jsonEncode(r.corps)).length);
    expect(r.corps['textQuery'], 'bibo');
    expect(r.corps['languageCode'], 'fr');
    expect(lieux.single.nom, 'Bibo');
    expect(lieux.single.annuaire, (source: 'google', id: 'ChIJbibo'));
    expect(lieux.single.distanceM, isNotNull);
  });

  test('autour d’un point : POST places:searchNearby', () async {
    serveur.repondre = () => (200, _bibo());
    await ApiGooglePlaces(
      'ma-cle',
      adresse: serveur.adresse,
    ).lieuxProches(latitude: 50.64, longitude: 5.57, rayonM: 300);
    final r = serveur.requetes.single;
    expect(r.chemin, '/v1/places:searchNearby');
    expect(r.corps['rankPreference'], 'DISTANCE');
    expect((r.corps['locationRestriction'] as Map)['circle']['radius'], 300);
  });

  test('aucun résultat : Google rend un objet vide', () async {
    serveur.repondre = () => (200, const {});
    expect(
      await ApiGooglePlaces(
        'ma-cle',
        adresse: serveur.adresse,
      ).rechercher('introuvable'),
      isEmpty,
    );
  });

  test('clé refusée (400, 403) ou panne (500) : une erreur qui dit le '
      'code', () async {
    final api = ApiGooglePlaces('ma-cle', adresse: serveur.adresse);
    for (final code in [400, 403, 500]) {
      serveur.repondre = () => (
        code,
        {
          'error': {'code': code, 'message': 'API key not valid.'},
        },
      );
      await expectLater(
        api.rechercher('bibo'),
        throwsA(
          isA<HttpException>().having(
            (e) => e.message,
            'message',
            contains('$code'),
          ),
        ),
      );
    }
  });

  test('serveur injoignable : une erreur, pas d’attente sans fin', () async {
    final adresse = serveur.adresse;
    await serveur.arreter();
    await expectLater(
      ApiGooglePlaces('ma-cle', adresse: adresse).rechercher('bibo'),
      throwsA(isA<SocketException>()),
    );
  });

  test('dans l’annuaire Google, une clé refusée laisse les restaurants de '
      'Tabl', () async {
    serveur.repondre = () => (
      403,
      {
        'error': {'code': 403},
      },
    );
    final annuaire = AnnuaireGoogle(
      tabl: _Tabl(),
      api: ApiGooglePlaces('ma-cle', adresse: serveur.adresse),
      lieux: _LieuxGoogle(),
    );
    expect((await annuaire.rechercher('bibo')).map((l) => l.nom), ['Bibo']);
    expect(serveur.requetes, hasLength(1));
  });
}

class _Tabl extends RestaurantsTablSimule {
  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => const [
    LieuRestaurant(nom: 'Bibo', ville: 'Liège', restaurantId: 'r-bibo'),
  ];
}

class _LieuxGoogle implements LieuxGoogle {
  @override
  Future<({String id, bool nouveau})> lien(String placeId) async =>
      (id: 'lg', nouveau: true);
}
