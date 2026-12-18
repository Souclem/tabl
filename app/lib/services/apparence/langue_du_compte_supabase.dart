import 'dart:ui';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/textes.dart';
import 'langue_choisie.dart';

/// [LangueDuCompte] dans la table `preferences`.
class LangueDuCompteSupabase implements LangueDuCompte {
  LangueDuCompteSupabase(this._client);

  final SupabaseClient _client;

  @override
  String? get id => _client.auth.currentSession?.user.id;

  @override
  Stream<void> get sessions => _client.auth.onAuthStateChange
      .where(
        (etat) =>
            etat.session != null &&
            (etat.event == AuthChangeEvent.initialSession ||
                etat.event == AuthChangeEvent.signedIn ||
                // Connecté par le code de « Mot de passe oublié ».
                etat.event == AuthChangeEvent.passwordRecovery),
      )
      .map((_) {});

  @override
  Future<Locale?> lire() async {
    final ligne = await _client
        .from('preferences')
        .select('langue')
        .eq('profil_id', id!)
        .maybeSingle();
    return langueDepuisCode(ligne?['langue'] as String?);
  }

  @override
  Future<void> ecrire(Locale? langue) => _client.from('preferences').upsert({
    'profil_id': id!,
    'langue': langue?.languageCode,
  });
}
