import 'package:supabase_flutter/supabase_flutter.dart';

import '../carte/lieu_carte.dart';
import 'lieu_restaurant.dart';
import 'recherche_lieu_service.dart';
import 'restaurants_tabl.dart';

import '../recherche_texte.dart';

/// [RestaurantsTabl] sur Supabase : la table `restaurants`, et les
/// fonctions `rechercher_lieux` (migration
/// `20261017000000_annuaire_restaurants.sql`), `lieux_proches`
/// (`20261026010000_lieux_proches.sql`) et `lieux_zone`
/// (`20261203030000_lieux_zone_groupes.sql`), filtrées par annuaire
/// (`20261208000000_sources_separees.sql`).
class RestaurantsTablSupabase implements RestaurantsTabl {
  RestaurantsTablSupabase(this._client);

  final SupabaseClient _client;

  String get _monId => _client.auth.currentSession!.user.id;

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

  @override
  Future<String?> idSansAnnuaire(LieuRestaurant lieu) async {
    final dejaDansTabl = lieu.restaurantId;
    if (dejaDansTabl != null) return dejaDansTabl;
    if (lieu.fsqPlaceId != null || lieu.annuaire != null) return null;
    if (lieu.personnel) return _lieuPersonnel(lieu);

    // Saisi à la main : même nom et même ville = même restaurant.
    final nom = lieu.nom.trim();
    final ville = lieu.ville.trim();
    final existant = await _client
        .from('restaurants')
        .select('id')
        .isFilter('fsq_place_id', null)
        .eq('prive', false)
        .ilike('nom', echapperJokers(nom))
        .ilike('ville', echapperJokers(ville))
        .limit(1)
        .maybeSingle();
    if (existant != null) return existant['id'] as String;
    return _inserer(lieu);
  }

  @override
  Future<String?> idPar(LienAnnuaire lien) async {
    final ligne = await _client
        .from('restaurants')
        .select('id')
        .eq(lien.colonne, lien.valeur)
        .maybeSingle();
    return ligne?['id'] as String?;
  }

  @override
  Future<String> creer(LieuRestaurant lieu, LienAnnuaire lien) async {
    try {
      return await _inserer(lieu, lien: lien);
    } on PostgrestException catch (e) {
      // Deux personnes ont choisi ce lieu au même instant : l'autre l'a
      // créé entre-temps, on réutilise sa ligne.
      if (e.code != '23505') rethrow;
      return (await idPar(lien))!;
    }
  }

  /// Le sien, ou un nouveau : jamais celui d'un autre. « Chez moi » est
  /// unique ; chez une personne de Tabl, une ligne par personne ; sinon,
  /// même genre et même nom = même lieu. Jamais d'adresse ni de position
  /// (la base le refuserait de toute façon).
  Future<String> _lieuPersonnel(LieuRestaurant lieu) async {
    final hote = lieu.hoteId;
    final nom = switch (lieu.genre) {
      GenreLieu.domicile => nomDomicile,
      GenreLieu.chez when hote != null => nomChezQuelquun,
      _ => lieu.nom.trim(),
    };
    var existant = _client
        .from('restaurants')
        .select('id')
        .eq('prive', true)
        .eq('cree_par', _monId);
    existant = switch (lieu.genre) {
      GenreLieu.domicile => existant.eq('genre', 'domicile'),
      GenreLieu.chez when hote != null => existant.eq('hote_id', hote),
      // Les lieux personnels d'avant les genres sont « chez ».
      GenreLieu.chez =>
        existant
            .or('genre.eq.chez,genre.is.null')
            .isFilter('hote_id', null)
            .ilike('nom', echapperJokers(nom)),
      _ =>
        existant.eq('genre', lieu.genre.name).ilike('nom', echapperJokers(nom)),
    };
    final trouve = await existant.limit(1).maybeSingle();
    if (trouve != null) return trouve['id'] as String;
    final cree = await _client
        .from('restaurants')
        .insert({
          'nom': nom,
          'ville': '',
          'nom_recherche': normaliserPourRecherche(nom),
          'cree_par': _monId,
          'prive': true,
          'genre': lieu.genre.enBase,
          'hote_id': hote,
        })
        .select('id')
        .single();
    return cree['id'] as String;
  }

  Future<String> _inserer(LieuRestaurant lieu, {LienAnnuaire? lien}) async {
    final nom = lieu.nom.trim();
    final cree = await _client
        .from('restaurants')
        .insert({
          'nom': nom,
          'ville': lieu.ville.trim(),
          'adresse': lieu.adresse,
          'latitude': lieu.latitude,
          'longitude': lieu.longitude,
          'categories': lieu.categories,
          'nom_recherche': normaliserPourRecherche(nom),
          'cree_par': _monId,
          if (lien != null) lien.colonne: lien.valeur,
        })
        .select('id')
        .single();
    return cree['id'] as String;
  }
}
