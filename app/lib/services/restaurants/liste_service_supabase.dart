import 'package:supabase_flutter/supabase_flutter.dart';

import 'liste_restaurants.dart';

class ListeServiceSupabase implements ListeService {
  ListeServiceSupabase(this._client);

  final SupabaseClient _client;

  String get _monId => _client.auth.currentUser!.id;

  static const _colonnes =
      'id, auteur_id, nom, description, publique, '
      'auteur:profils!listes_auteur_id_fkey(pseudo), '
      'listes_restaurants(rang, restaurant_id, '
      'restaurants(nom, ville, latitude, longitude))';

  @override
  Future<List<ListeRestaurants>> listesDe(String auteurId) async {
    final (lignes, enregistrees) = await (
      _client
          .from('listes')
          .select(_colonnes)
          .eq('auteur_id', auteurId)
          .order('cree_le', ascending: false),
      _mesEnregistrements(),
    ).wait;
    return [for (final l in lignes) _liste(l, enregistrees)];
  }

  @override
  Future<List<ListeRestaurants>> listesEnregistrees() async {
    final lignes = await _client
        .from('listes_enregistrees')
        .select('listes($_colonnes)')
        .eq('profil_id', _monId)
        .order('enregistree_le', ascending: false);
    return [
      for (final l in lignes)
        if (l['listes'] case final Map<String, dynamic> liste)
          _liste(liste, {liste['id'] as String}),
    ];
  }

  Future<Set<String>> _mesEnregistrements() async {
    final lignes = await _client
        .from('listes_enregistrees')
        .select('liste_id')
        .eq('profil_id', _monId);
    return {for (final l in lignes) l['liste_id'] as String};
  }

  ListeRestaurants _liste(Map<String, dynamic> l, Set<String> enregistrees) {
    final lignes = [...?l['listes_restaurants'] as List?]
      ..sort((a, b) => (a['rang'] as int).compareTo(b['rang'] as int));
    final id = l['id'] as String;
    return ListeRestaurants(
      id: id,
      auteurId: l['auteur_id'] as String,
      auteurPseudo:
          (l['auteur'] as Map<String, dynamic>?)?['pseudo'] as String? ?? '',
      nom: l['nom'] as String,
      description: l['description'] as String?,
      publique: l['publique'] as bool? ?? false,
      estAMoi: l['auteur_id'] == _monId,
      enregistree: enregistrees.contains(id),
      restaurants: [
        for (final r in lignes)
          if (r['restaurants'] case final Map<String, dynamic> resto)
            RestaurantDeListe(
              restaurantId: r['restaurant_id'] as String,
              nom: resto['nom'] as String? ?? '',
              ville: resto['ville'] as String? ?? '',
              latitude: (resto['latitude'] as num?)?.toDouble(),
              longitude: (resto['longitude'] as num?)?.toDouble(),
            ),
      ],
    );
  }

  @override
  Future<ListeRestaurants> creer({
    required String nom,
    String? description,
    required bool publique,
    required List<RestaurantDeListe> restaurants,
  }) async {
    final ligne = await _client
        .from('listes')
        .insert({
          'auteur_id': _monId,
          'nom': nom.trim(),
          'description': _description(description),
          'publique': publique,
        })
        .select('id')
        .single();
    final id = ligne['id'] as String;
    await _ranger(id, restaurants);
    final pseudo = await _client
        .from('profils')
        .select('pseudo')
        .eq('id', _monId)
        .single();
    return ListeRestaurants(
      id: id,
      auteurId: _monId,
      auteurPseudo: pseudo['pseudo'] as String? ?? '',
      nom: nom.trim(),
      description: _description(description),
      publique: publique,
      restaurants: restaurants,
      estAMoi: true,
    );
  }

  @override
  Future<void> modifier(ListeRestaurants liste) async {
    await _client
        .from('listes')
        .update({
          'nom': liste.nom.trim(),
          'description': _description(liste.description),
          'publique': liste.publique,
          'modifiee_le': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', liste.id);
    // Ceux qui n'y sont plus partent ; les autres prennent leur rang.
    final gardes = [for (final r in liste.restaurants) r.restaurantId];
    var retrait = _client
        .from('listes_restaurants')
        .delete()
        .eq('liste_id', liste.id);
    if (gardes.isNotEmpty) {
      retrait = retrait.not('restaurant_id', 'in', '(${gardes.join(',')})');
    }
    await retrait;
    await _ranger(liste.id, liste.restaurants);
  }

  Future<void> _ranger(String listeId, List<RestaurantDeListe> restaurants) {
    if (restaurants.isEmpty) return Future.value();
    return _client.from('listes_restaurants').upsert([
      for (var i = 0; i < restaurants.length; i++)
        {
          'liste_id': listeId,
          'restaurant_id': restaurants[i].restaurantId,
          'rang': i,
        },
    ], onConflict: 'liste_id,restaurant_id');
  }

  String? _description(String? texte) {
    final t = texte?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  @override
  Future<void> supprimer(String listeId) =>
      _client.from('listes').delete().eq('id', listeId);

  @override
  Future<void> enregistrer(String listeId, {required bool enregistrer}) async {
    if (enregistrer) {
      // Déjà enregistrée : rien à faire (sans droit de modifier la ligne).
      await _client
          .from('listes_enregistrees')
          .upsert(
            {'profil_id': _monId, 'liste_id': listeId},
            onConflict: 'profil_id,liste_id',
            ignoreDuplicates: true,
          );
    } else {
      await _client
          .from('listes_enregistrees')
          .delete()
          .eq('profil_id', _monId)
          .eq('liste_id', listeId);
    }
  }
}
