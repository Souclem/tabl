import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/textes.dart';

/// Les familles de notifications qu'on peut couper dans les Réglages. Le
/// [code] est gardé en base (`preferences.notifications_coupees`) et lu
/// par la fonction `notifier`, qui n'envoie plus rien de cette famille.
enum FamilleNotification {
  abonnes('abonnes'),
  jaime('jaime'),
  commentaires('commentaires'),
  avis('avis'),
  sorties('sorties');

  const FamilleNotification(this.code);
  final String code;

  String get libelle => switch (this) {
    abonnes => tr.notifAbonnes,
    jaime => tr.notifJaime,
    commentaires => tr.notifCommentaires,
    avis => tr.notifAvis,
    sorties => tr.notifSorties,
  };

  String get detail => switch (this) {
    abonnes => tr.notifAbonnesDetail,
    jaime => tr.notifJaimeDetail,
    commentaires => tr.notifCommentairesDetail,
    avis => tr.notifAvisDetail,
    sorties => tr.notifSortiesDetail,
  };

  static Set<FamilleNotification> depuisCodes(Iterable<Object?> codes) => {
    for (final code in codes)
      for (final f in values)
        if (f.code == code) f,
  };
}

/// Les notifications que le compte a coupées : elles suivent le compte,
/// d'un téléphone à l'autre (la table `preferences`, lue par lui seul).
abstract interface class ChoixNotifications {
  Future<Set<FamilleNotification>> coupees();
  Future<void> couper(Set<FamilleNotification> familles);
}

class ChoixNotificationsSupabase implements ChoixNotifications {
  ChoixNotificationsSupabase(this._client);

  final SupabaseClient _client;

  String get _id => _client.auth.currentSession!.user.id;

  @override
  Future<Set<FamilleNotification>> coupees() async {
    final ligne = await _client
        .from('preferences')
        .select('notifications_coupees')
        .eq('profil_id', _id)
        .maybeSingle();
    return FamilleNotification.depuisCodes(
      (ligne?['notifications_coupees'] as List?) ?? const [],
    );
  }

  // Seulement ces colonnes : la langue de la même ligne reste telle quelle.
  @override
  Future<void> couper(Set<FamilleNotification> familles) =>
      _client.from('preferences').upsert({
        'profil_id': _id,
        'notifications_coupees': [for (final f in familles) f.code],
      });
}
