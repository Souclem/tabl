import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'identification_ia.dart';
import 'publication_partagee.dart';

/// [IdentificationIA] par la fonction Edge `identifier-restaurant`
/// (Claude Haiku, sa clé dans les secrets de Supabase).
class IdentificationIASupabase implements IdentificationIA {
  IdentificationIASupabase(this._client);

  final SupabaseClient _client;

  /// Au-delà, on cherche sans elle : la feuille ne reste pas en attente.
  static const attente = Duration(seconds: 15);

  @override
  Future<LectureIA?> identifier(
    PublicationPartagee publication, {
    List<String> dejaEssayes = const [],
    List<String> aProximite = const [],
  }) async {
    try {
      final reponse = await _client.functions
          .invoke(
            'identifier-restaurant',
            body: corpsIdentification(
              publication,
              dejaEssayes: dejaEssayes,
              aProximite: aProximite,
            ),
          )
          .timeout(attente);
      return lectureDepuis(reponse.data);
    } catch (e) {
      // Limite du jour, IA non configurée, hors ligne : sans elle.
      debugPrint('IdentificationIA : $e');
      return null;
    }
  }
}

/// La réponse de la fonction (`{"noms": […], "ville": …}`), ou `null`.
LectureIA? lectureDepuis(Object? donnees) {
  if (donnees is! Map) return null;
  final noms = donnees['noms'];
  if (noms is! List) return null;
  final ville = donnees['ville'];
  return (
    noms: [
      for (final n in noms)
        if (n is String && n.trim().length >= 2) n.trim(),
    ],
    ville: ville is String && ville.trim().isNotEmpty ? ville.trim() : null,
  );
}
