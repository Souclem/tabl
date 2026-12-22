import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Les personnes que je suis (demande acceptée). Gardées pour la
/// session : le Feed et la fiche d'un restaurant en ont besoin avant leur
/// requête principale, et elles changent rarement. Déjà connues, elles
/// sont rendues tout de suite et relues en arrière-plan (une demande
/// acceptée entre-temps compte au chargement suivant) ; la première fois,
/// ou pour un autre compte, on attend la lecture.
Future<Set<String>> mesSuivis(SupabaseClient client, String monId) {
  final lecture = _lireSuivis(client, monId).then((suivis) {
    _suivis = (de: monId, ids: suivis);
    return suivis;
  });
  final connus = _suivis;
  if (connus == null || connus.de != monId) return lecture;
  unawaited(
    lecture.then<void>(
      (_) {},
      onError: (Object e) => debugPrint('mesSuivis : $e'),
    ),
  );
  return Future.value(connus.ids);
}

/// À appeler quand je suis ou ne suis plus quelqu'un : la lecture
/// suivante attend la liste à jour.
void oublierMesSuivis() => _suivis = null;

({String de, Set<String> ids})? _suivis;

Future<Set<String>> _lireSuivis(SupabaseClient client, String monId) async {
  final lignes = await client
      .from('abonnements')
      .select('suivi_id')
      .eq('suiveur_id', monId)
      .eq('statut', 'accepte');
  return {for (final l in lignes) l['suivi_id'] as String};
}

/// Condition PostgREST (pour `.or()`) qui limite des souvenirs à « mon
/// réseau » : les miens, ceux des personnes que je suis ([suivis]), et
/// ceux qui m'ont été adressés nommément ou via une Table
/// ("Seulement…"). La RLS laisse aussi lire les posts de tous les profils
/// publics : sans ce filtre, ceux d'inconnus apparaîtraient. Sert aux
/// moments d'un restaurant et aux moments partagés avec quelqu'un ; le
/// Feed, lui, est choisi par la base (`fil_du_reseau`), qui applique la
/// même règle sans examiner les « Seulement… » des autres.
String conditionSouvenirsDuReseau(String monId, Set<String> suivis) {
  final auteurs = [monId, ...suivis];
  return 'auteur_id.in.(${auteurs.join(',')}),visibilite.eq.seulement';
}
