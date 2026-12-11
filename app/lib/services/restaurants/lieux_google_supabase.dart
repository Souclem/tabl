import 'package:supabase_flutter/supabase_flutter.dart';

import 'annuaire_google.dart';

/// [LieuxGoogle] sur Supabase : la table `lieux_google` (migration
/// `20261208000000_sources_separees.sql`).
class LieuxGoogleSupabase implements LieuxGoogle {
  LieuxGoogleSupabase(this._client);

  final SupabaseClient _client;

  @override
  Future<({String id, bool nouveau})> lien(String placeId) async {
    final existant = await _existant(placeId);
    if (existant != null) return (id: existant, nouveau: false);
    try {
      final cree = await _client
          .from('lieux_google')
          .insert({'place_id': placeId})
          .select('id')
          .single();
      return (id: cree['id'] as String, nouveau: true);
    } on PostgrestException catch (e) {
      // Créé par un autre au même instant : le sien.
      if (e.code != '23505') rethrow;
      return (id: (await _existant(placeId))!, nouveau: false);
    }
  }

  Future<String?> _existant(String placeId) async {
    final ligne = await _client
        .from('lieux_google')
        .select('id')
        .eq('place_id', placeId)
        .maybeSingle();
    return ligne?['id'] as String?;
  }
}
