import '../carte/lieu_carte.dart';
import 'annuaire_restaurants.dart';
import 'lieu_restaurant.dart';
import 'recherche_lieu_service.dart';
import 'restaurants_tabl.dart';

/// L'annuaire Foursquare OS Places, copié dans la base
/// (`lieux_reference`) : les fonctions de recherche de Tabl le mêlent
/// déjà aux restaurants de Tabl, en une requête. Un de ses lieux entre
/// dans Tabl la première fois qu'il sert, relié par `fsq_place_id`.
class AnnuaireFoursquare implements AnnuaireRestaurants {
  AnnuaireFoursquare(this._tabl);

  final RestaurantsTabl _tabl;

  @override
  SourceAnnuaire get source => SourceAnnuaire.foursquare;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) => _tabl.rechercher(texte, latitude: latitude, longitude: longitude);

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) => _tabl.lieuxProches(
    latitude: latitude,
    longitude: longitude,
    rayonM: rayonM,
    limite: limite,
  );

  @override
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom}) =>
      _tabl.lieuxDansZone(zone, zoom: zoom);

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() =>
      _tabl.mesLieuxPersonnels();

  @override
  Future<String> idPour(LieuRestaurant lieu) async {
    final commun = await _tabl.idSansAnnuaire(lieu);
    if (commun != null) return commun;
    final fsqId = lieu.fsqPlaceId;
    if (fsqId == null) {
      // Un lieu d'un autre annuaire (un brouillon d'avant le changement) :
      // jamais mêlé à Foursquare.
      throw ArgumentError(
        'Lieu d’un autre annuaire : ${lieu.annuaire?.source}',
      );
    }
    final lien = (colonne: 'fsq_place_id', valeur: fsqId);
    return await _tabl.idPar(lien) ?? await _tabl.creer(lieu, lien);
  }
}
