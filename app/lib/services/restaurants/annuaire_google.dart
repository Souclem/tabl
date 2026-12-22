import 'package:flutter/foundation.dart';

import '../carte/lieu_carte.dart';
import 'annuaire_restaurants.dart';
import 'distance.dart';
import 'lieu_restaurant.dart';
import 'recherche_lieu_service.dart';
import 'reperage_publication.dart'
    show
        Correspondance,
        correspondanceNom,
        normaliserNom,
        ressemblanceNom,
        ressemblanceSuffisante;
import 'restaurants_tabl.dart';

/// La table `lieux_google` : l'identifiant de Google d'un lieu entré dans
/// Tabl, le seul que ses conditions permettent de garder.
abstract interface class LieuxGoogle {
  /// La ligne de [placeId], créée s'il le faut ; [nouveau] : créée à
  /// l'instant, aucun restaurant ne s'y relie encore.
  Future<({String id, bool nouveau})> lien(String placeId);
}

/// L'annuaire Google Places : l'API ([ApiLieux], consultée en direct) et,
/// en même temps, les restaurants de Tabl ([RestaurantsTabl], que la base
/// filtre : rien de Foursquare), réunis sans doublon.
///
/// Un même restaurant peut venir des deux : celui de Tabl l'emporte (il a
/// déjà ses moments). Une panne de l'API ne cache pas les restaurants de
/// Tabl : elle est seulement écrite dans la console. Un lieu de Google
/// entre dans Tabl la première fois qu'il sert : son identifiant dans
/// `lieux_google`, puis son restaurant, relié par `lieu_google_id`.
class AnnuaireGoogle implements AnnuaireRestaurants {
  AnnuaireGoogle({
    required this._tabl,
    required this._api,
    required this._lieux,
  });

  final RestaurantsTabl _tabl;
  final ApiLieux _api;
  final LieuxGoogle _lieux;

  /// Plus loin que ça, deux lieux du même nom sont deux restaurants.
  static const memeLieuM = 150.0;

  /// En dessous de ce zoom, la carte montre des groupes chiffrés : pas
  /// d'appel à Google (une vingtaine de lieux sur tout un pays n'aiderait
  /// pas, et chaque appel se paie).
  static const zoomApi = 13;

  /// Au plus autant de résultats pendant la frappe.
  static const maxResultats = 20;

  /// Moins de lettres tapées : Tabl seul (Google ne répondrait rien
  /// d'utile, et chaque appel se paie).
  static const lettresApi = 3;

  @override
  SourceAnnuaire get source => SourceAnnuaire.google;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    if (texte.trim().length < 2) return const [];
    final (tabl, api) = await (
      _tabl.rechercher(texte, latitude: latitude, longitude: longitude),
      texte.trim().length < lettresApi
          ? Future.value(const <LieuRestaurant>[])
          : _sansPanne(
              _api.rechercher(texte, latitude: latitude, longitude: longitude),
            ),
    ).wait;
    final lieux = _ensemble(_deTabl(tabl), api);
    // Le nom le plus proche de ce qui est tapé d'abord ; à égalité, Tabl
    // avant Google, puis l'ordre de chacun (pertinence, distance).
    final q = normaliserNom(texte);
    int rang(LieuRestaurant l) {
      final n = normaliserNom(l.nom);
      if (n == q) return 0;
      if (n.startsWith(q) ||
          correspondanceNom(texte, l.nom) == Correspondance.forte) {
        return 1;
      }
      return n.contains(q) ? 2 : 3;
    }

    final ranges = [for (final (i, l) in lieux.indexed) (i, rang(l), l)]
      ..sort((a, b) {
        final r = a.$2.compareTo(b.$2);
        return r != 0 ? r : a.$1.compareTo(b.$1);
      });
    return [for (final (_, _, l) in ranges.take(maxResultats)) l];
  }

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async {
    final (tabl, api) = await (
      _tabl.lieuxProches(
        latitude: latitude,
        longitude: longitude,
        rayonM: rayonM,
        limite: limite,
      ),
      _sansPanne(
        _api.lieuxProches(
          latitude: latitude,
          longitude: longitude,
          rayonM: rayonM,
          limite: limite,
        ),
      ),
    ).wait;
    final lieux = _ensemble(_deTabl(tabl), api)
      ..sort(
        (a, b) => (a.distanceM ?? double.infinity).compareTo(
          b.distanceM ?? double.infinity,
        ),
      );
    return lieux.take(limite).toList();
  }

  @override
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom}) async {
    final (tabl, api) = await (
      _tabl.lieuxDansZone(zone, zoom: zoom),
      zoom < zoomApi
          ? Future.value(const <LieuRestaurant>[])
          : _sansPanne(_api.lieuxDansZone(zone)),
    ).wait;
    // Les groupes, comptés par la base, ne comptent que les restaurants
    // de Tabl ; en zoomant, Google montre les siens.
    return (lieux: _ensemble(_deTabl(tabl.lieux), api), groupes: tabl.groupes);
  }

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() =>
      _tabl.mesLieuxPersonnels();

  @override
  Future<String> idPour(LieuRestaurant lieu) async {
    final commun = await _tabl.idSansAnnuaire(lieu);
    if (commun != null) return commun;
    final ref = lieu.annuaire;
    if (ref == null || ref.source != SourceAnnuaire.google.name) {
      // Un lieu de Foursquare (un brouillon d'avant le changement) :
      // jamais mêlé à Google.
      throw ArgumentError('Lieu d’un autre annuaire : ${ref?.source}');
    }
    final ligne = await _lieux.lien(ref.id);
    final lien = (colonne: 'lieu_google_id', valeur: ligne.id);
    if (!ligne.nouveau) {
      final existant = await _tabl.idPar(lien);
      if (existant != null) return existant;
    }
    return _tabl.creer(lieu, lien);
  }

  /// Ce que la base rend, sans rien de Foursquare (une base pas encore à
  /// jour en rendrait encore).
  static List<LieuRestaurant> _deTabl(List<LieuRestaurant> lieux) => [
    for (final l in lieux)
      if (l.restaurantId != null && l.fsqPlaceId == null) l,
  ];

  /// Tabl d'abord, puis Google sans ce que Tabl a déjà : le même nom (ou
  /// presque) à moins de [memeLieuM].
  static List<LieuRestaurant> _ensemble(
    List<LieuRestaurant> tabl,
    List<LieuRestaurant> api,
  ) {
    bool dejaDansTabl(LieuRestaurant l) => tabl.any((t) => _memeLieu(t, l));
    return [...tabl, ...api.where((l) => !dejaDansTabl(l))];
  }

  static bool _memeLieu(LieuRestaurant a, LieuRestaurant b) {
    final memeNom =
        correspondanceNom(a.nom, b.nom) == Correspondance.forte ||
        ressemblanceNom(a.nom, b.nom) >= ressemblanceSuffisante;
    if (!memeNom) return false;
    final (la, lo, lb, lob) = (
      a.latitude,
      a.longitude,
      b.latitude,
      b.longitude,
    );
    if (la == null || lo == null || lb == null || lob == null) return false;
    return distanceEnMetres(la, lo, lb, lob) < memeLieuM;
  }

  static Future<List<LieuRestaurant>> _sansPanne(
    Future<List<LieuRestaurant>> appel,
  ) async {
    try {
      return await appel;
    } catch (e) {
      debugPrint('API Google Places : $e');
      return const [];
    }
  }
}
