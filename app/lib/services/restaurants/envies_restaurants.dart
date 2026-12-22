import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/textes.dart';

/// Mes envies (table `restaurants_sauvegardes`) — partagé par le Feed
/// ("Enregistrer") et la carte ("Ajouter à mes envies", filtre "Mes
/// envies"), pour qu'il n'existe qu'une seule notion d'envie.
class EnviesRestaurants {
  EnviesRestaurants(this._client);

  final SupabaseClient _client;

  String get _monId => _client.auth.currentSession!.user.id;

  Future<Set<String>> mesEnviesIds() async {
    final lignes = await _client
        .from('restaurants_sauvegardes')
        .select('restaurant_id')
        .eq('profil_id', _monId);
    return lignes.map((l) => l['restaurant_id'] as String).toSet();
  }

  /// Enregistré depuis une publication partagée (TikTok, Instagram…),
  /// avec son lien. `false` : déjà enregistré — le premier lien reste,
  /// celui d'où vient l'enregistrement.
  Future<bool> enregistrerDepuis(
    String restaurantId, {
    required String url,
    required String plateforme,
  }) async {
    try {
      await _client.from('restaurants_sauvegardes').insert({
        'restaurant_id': restaurantId,
        'profil_id': _monId,
        'source_url': url,
        'source_plateforme': plateforme,
      });
      return true;
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow;
      return false;
    }
  }

  /// Le lien d'où vient mon enregistrement de ce restaurant ; `null` :
  /// pas enregistré, ou à la main.
  Future<({String url, String plateforme})?> lien(String restaurantId) async {
    final ligne = await _client
        .from('restaurants_sauvegardes')
        .select('source_url, source_plateforme')
        .eq('profil_id', _monId)
        .eq('restaurant_id', restaurantId)
        .maybeSingle();
    final url = ligne?['source_url'] as String?;
    final plateforme = ligne?['source_plateforme'] as String?;
    if (url == null || plateforme == null) return null;
    return (url: url, plateforme: plateforme);
  }

  Future<void> basculer(String restaurantId, {required bool envie}) async {
    if (envie) {
      try {
        await _client.from('restaurants_sauvegardes').insert({
          'restaurant_id': restaurantId,
          'profil_id': _monId,
        });
      } on PostgrestException catch (e) {
        // Déjà dans mes envies (double tap) : l'état voulu est atteint.
        if (e.code != '23505') rethrow;
      }
    } else {
      await _client
          .from('restaurants_sauvegardes')
          .delete()
          .eq('restaurant_id', restaurantId)
          .eq('profil_id', _monId);
    }
  }
}

/// Ce qu'on dit quand un lieu entre dans mes envies ou en sort : la même
/// phrase partout (fiche d'un restaurant, carte).
String messageEnvie({required bool envie}) =>
    envie ? tr.ajouteAVosEnvies : tr.retireDeVosEnvies;
