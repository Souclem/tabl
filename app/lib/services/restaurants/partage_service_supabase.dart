import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'envies_restaurants.dart';
import 'lecteur_publication.dart';
import 'lieu_restaurant.dart';
import 'partage_service.dart';
import 'publication_partagee.dart';
import 'annuaire_restaurants.dart';
import 'reperage_publication.dart';
import '../position/position_service.dart';

/// [PartageService] sur Supabase. Les partages reçus arrivent du
/// téléphone par le canal `tabl/partages` : l'extension de partage d'iOS
/// (`ios/Partage/`) ou l'activité d'Android les y range ; `prendre` les
/// rend et les oublie.
class PartageServiceSupabase implements PartageService {
  PartageServiceSupabase(
    this._client, {
    required this._reperage,
    required this._restaurants,
    LecteurPublication? lecteur,
  }) : _lecteur = lecteur ?? LecteurPublication();

  final SupabaseClient _client;
  final ReperageRestaurant _reperage;
  final RegistreRestaurants _restaurants;
  final LecteurPublication _lecteur;

  static const _canal = MethodChannel('tabl/partages');

  @override
  Future<List<String>> prendreRecus() async {
    try {
      final recus = await _canal.invokeListMethod<String>('prendre');
      return recus ?? const [];
    } on MissingPluginException catch (e) {
      // Une plateforme sans partage (le web, les tests) : rien n'arrive.
      debugPrint('PartageService: $e');
      return const [];
    }
  }

  @override
  Future<PublicationPartagee> lire(PublicationPartagee publication) =>
      _lecteur.lire(publication);

  @override
  Future<RestaurantRepere> reperer(
    PublicationPartagee publication, {
    Coordonnees? ici,
  }) => _reperage.reperer(publication, ici: ici);

  @override
  Future<EnregistrementPartage> enregistrer(
    LieuRestaurant lieu,
    PublicationPartagee publication,
  ) async {
    final id = await _restaurants.idPour(lieu);
    final nouveau = await EnviesRestaurants(_client).enregistrerDepuis(
      id,
      url: publication.url,
      plateforme: publication.plateforme.valeur,
    );
    return (restaurantId: id, nouveau: nouveau);
  }

  @override
  Future<void> retirer(String restaurantId) =>
      EnviesRestaurants(_client).basculer(restaurantId, envie: false);

  @override
  Future<PublicationPartagee?> source(String restaurantId) async {
    final lien = await EnviesRestaurants(_client).lien(restaurantId);
    if (lien == null) return null;
    return PublicationPartagee(
      url: lien.url,
      plateforme: PlateformePublication.depuisBase(lien.plateforme),
    );
  }
}
