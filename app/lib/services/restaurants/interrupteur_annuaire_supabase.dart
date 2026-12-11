import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'annuaire_restaurants.dart';
import 'annuaire_selon_la_base.dart';

/// [InterrupteurAnnuaire] adossé à la table `annuaire_actif` : une ligne,
/// lisible sans compte (migration `20261208010000_mondes_separes`).
class InterrupteurAnnuaireSupabase implements InterrupteurAnnuaire {
  InterrupteurAnnuaireSupabase(this._client);

  final SupabaseClient _client;

  /// Au-delà, on garde le monde qu'on a.
  static const delaiMax = Duration(seconds: 8);

  @override
  Future<SourceAnnuaire?> lire() async {
    try {
      final ligne = await _client
          .from('annuaire_actif')
          .select('source')
          .maybeSingle()
          .timeout(delaiMax);
      final nom = ligne?['source'] as String?;
      return nom == null ? null : SourceAnnuaire.depuisNom(nom);
    } catch (e) {
      debugPrint('Annuaire actif : $e');
      return null;
    }
  }
}

/// [MemoireAnnuaire] dans les préférences du téléphone.
class MemoireAnnuairePreferences implements MemoireAnnuaire {
  static const String _cle = 'annuaire';

  @override
  Future<SourceAnnuaire?> lire() async {
    try {
      final nom = (await SharedPreferences.getInstance()).getString(_cle);
      return nom == null ? null : SourceAnnuaire.depuisNom(nom);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> retenir(SourceAnnuaire source) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _cle,
        source.name,
      );
    } catch (_) {
      // Pas de stockage : on relira la base au prochain lancement.
    }
  }
}
