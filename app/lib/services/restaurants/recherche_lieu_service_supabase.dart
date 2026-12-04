import 'package:supabase_flutter/supabase_flutter.dart';

import '../carte/lieu_carte.dart';
import 'lieu_restaurant.dart';
import 'recherche_lieu_service.dart';

/// Recherche adossée aux fonctions `rechercher_lieux` (migration
/// `20261017000000_annuaire_restaurants.sql`), `lieux_proches`
/// (`20261026010000_lieux_proches.sql`) et `lieux_zone`
/// (`20261203030000_lieux_zone_groupes.sql`).
class RechercheLieuServiceSupabase implements RechercheLieuService {
  RechercheLieuServiceSupabase(this._client);

  final SupabaseClient _client;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    if (texte.trim().length < 2) return const [];
    final lignes = await _client.rpc<List<dynamic>>(
      'rechercher_lieux',
      params: {
        'p_texte': texte,
        'p_latitude': latitude,
        'p_longitude': longitude,
      },
    );
    return _lieux(lignes);
  }

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async {
    final lignes = await _client.rpc<List<dynamic>>(
      'lieux_proches',
      params: {
        'p_latitude': latitude,
        'p_longitude': longitude,
        'p_rayon_m': rayonM,
        'p_limite': limite,
      },
    );
    return _lieux(lignes);
  }

  @override
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom}) async {
    final lignes = await _client.rpc<List<dynamic>>(
      'lieux_zone',
      params: {
        'p_sud': zone.sud,
        'p_ouest': zone.ouest,
        'p_nord': zone.nord,
        'p_est': zone.est,
        'p_zoom': zoom,
      },
    );
    final seuls = <dynamic>[];
    final groupes = <GroupeLieux>[];
    for (final ligne in lignes.cast<Map<String, dynamic>>()) {
      final nombre = (ligne['nombre'] as num?)?.toInt() ?? 1;
      if (nombre <= 1) {
        seuls.add(ligne);
        continue;
      }
      groupes.add((
        latitude: (ligne['latitude'] as num).toDouble(),
        longitude: (ligne['longitude'] as num).toDouble(),
        nombre: nombre,
      ));
    }
    return (lieux: _lieux(seuls), groupes: groupes);
  }

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() async {
    final moi = _client.auth.currentUser?.id;
    if (moi == null) return const [];
    // Sans « Chez moi » ni les personnes de Tabl : proposés à part.
    final lignes = await _client
        .from('restaurants')
        .select('id, nom, genre')
        .eq('prive', true)
        .eq('cree_par', moi)
        .isFilter('hote_id', null)
        .or('genre.is.null,genre.neq.domicile')
        .order('nom');
    return [
      for (final l in lignes)
        LieuRestaurant.personnel(
          nom: l['nom'] as String,
          restaurantId: l['id'] as String,
          genre: GenreLieu.depuisBase(l['genre'] as String?, prive: true),
        ),
    ];
  }

  List<LieuRestaurant> _lieux(List<dynamic> lignes) {
    return [
      for (final l in lignes.cast<Map<String, dynamic>>())
        LieuRestaurant(
          restaurantId: l['restaurant_id'] as String?,
          fsqPlaceId: l['fsq_place_id'] as String?,
          nom: l['nom'] as String,
          ville: l['ville'] as String? ?? '',
          adresse: l['adresse'] as String?,
          latitude: (l['latitude'] as num?)?.toDouble(),
          longitude: (l['longitude'] as num?)?.toDouble(),
          categories: (l['categories'] as List?)?.cast<String>() ?? const [],
          distanceM: (l['distance_m'] as num?)?.toDouble(),
        ),
    ];
  }
}
