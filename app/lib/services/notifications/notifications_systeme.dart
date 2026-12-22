import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../souvenirs/rappels_brouillons.dart';

import '../../l10n/textes.dart';

/// Les notifications du téléphone, sur l'écran verrouillé : l'autorisation,
/// cet appareil enregistré pour le compte connecté, et les notifications
/// touchées. L'envoi vit côté serveur (fonction `notifier`, voir
/// [prevenir]).
abstract interface class NotificationsSysteme {
  /// Demande l'autorisation (iOS ne la demande qu'une fois, puis s'en
  /// souvient) et enregistre cet appareil pour le compte connecté.
  Future<void> activer();

  /// Les notifications touchées.
  Stream<NotificationTouchee> get touchees;
}

/// Une notification touchée : son [type] (« demande_suivi »,
/// « brouillon »…) et, pour le rappel d'un brouillon, lequel.
typedef NotificationTouchee = ({String type, String? brouillonId});

/// Sur iPhone, par le canal `tabl/notifications` (`AppDelegate.swift`) ;
/// ailleurs, rien pour l'instant.
class NotificationsSystemeSupabase implements NotificationsSysteme {
  NotificationsSystemeSupabase(this._client) {
    _canal.setMethodCallHandler(_recevoir);
  }

  static const _canal = MethodChannel('tabl/notifications');

  final SupabaseClient _client;
  final _touchees = StreamController<NotificationTouchee>.broadcast();

  @override
  Stream<NotificationTouchee> get touchees => _touchees.stream;

  @override
  Future<void> activer() async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await _canal.invokeMethod<bool>('activer');
      // Dart écoute : une notification touchée pour ouvrir l'app arrive
      // maintenant.
      await _canal.invokeMethod<void>('pret');
    } on PlatformException catch (e) {
      debugPrint('NotificationsSysteme: activer : $e');
    } on MissingPluginException catch (e) {
      // Une app construite avant le canal natif : pas de notifications.
      debugPrint('NotificationsSysteme: activer : $e');
    }
  }

  /// Ce téléphone pour le compte connecté, avec la langue de l'app : ses
  /// notifications s'écrivent dans cette langue (fonction `notifier`).
  /// Tant que la base n'a pas la langue (migration
  /// 20261210000000_langue_des_appareils), sans elle.
  Future<void> _enregistrer(String jeton) async {
    final params = {'p_jeton': jeton, 'p_plateforme': 'ios'};
    try {
      await _client.rpc(
        'enregistrer_appareil',
        params: {...params, 'p_langue': tr.localeName},
      );
    } on PostgrestException catch (e) {
      if (e.code != 'PGRST202') rethrow;
      await _client.rpc('enregistrer_appareil', params: params);
    }
  }

  Future<void> _recevoir(MethodCall appel) async {
    switch (appel.method) {
      case 'jeton':
        final jeton = appel.arguments as String;
        try {
          await _enregistrer(jeton);
          final preferences = await SharedPreferences.getInstance();
          await preferences.setString(_cleJeton, jeton);
        } catch (e) {
          debugPrint('NotificationsSysteme: enregistrer : $e');
        }
      case 'touchee':
        final donnees = Map<Object?, Object?>.from(appel.arguments as Map);
        _touchees.add((
          type: donnees['type'] as String? ?? '',
          brouillonId: donnees['brouillon_id'] as String?,
        ));
      case 'erreur':
        // Typiquement : l'app n'a pas le droit aux notifications (signée
        // sans le compte Apple Developer).
        debugPrint('NotificationsSysteme: ${appel.arguments}');
    }
  }
}

const _cleJeton = 'notifications_jeton_appareil';

/// Les rappels de brouillon, en notifications locales de l'iPhone, par le
/// même canal `tabl/notifications` ; ailleurs, rien pour l'instant.
/// L'autorisation est celle des notifications ([NotificationsSysteme.activer]).
class RappelsSystemeIos implements RappelsSysteme {
  static const _canal = MethodChannel('tabl/notifications');

  @override
  Future<void> remplacer(List<RappelBrouillon> rappels) =>
      _appeler('remplacerRappels', [
        for (final r in rappels)
          {
            'id': r.identifiant,
            'brouillonId': r.brouillonId,
            'secondes': r.dans.inSeconds,
            'titre': r.titre,
            'corps': r.corps,
          },
      ]);

  @override
  Future<void> annuler(String brouillonId) =>
      _appeler('annulerRappels', identifiantsRappels(brouillonId));

  Future<void> _appeler(String methode, Object arguments) async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await _canal.invokeMethod<void>(methode, arguments);
    } on PlatformException catch (e) {
      debugPrint('RappelsSysteme: $methode : $e');
    } on MissingPluginException catch (e) {
      // Une app construite avant ces commandes natives : pas de rappels.
      debugPrint('RappelsSysteme: $methode : $e');
    }
  }
}

/// Retire cet appareil du compte connecté, juste avant la déconnexion :
/// ses notifications ne suivent ni le compte parti, ni le suivant avant
/// qu'il ne l'enregistre.
Future<void> oublierCetAppareil(SupabaseClient client) async {
  try {
    final preferences = await SharedPreferences.getInstance();
    final jeton = preferences.getString(_cleJeton);
    if (jeton == null) return;
    await client.from('appareils').delete().eq('jeton', jeton);
    await preferences.remove(_cleJeton);
  } catch (e) {
    debugPrint('NotificationsSysteme: oublier : $e');
  }
}

/// Prévient la fonction `notifier` qu'une action vient d'avoir lieu, sans
/// faire attendre : elle la relit en base et notifie qui de droit sur son
/// téléphone. Une notification qui ne part pas ne bloque rien — l'action
/// est déjà faite, et la cloche la montrera.
void prevenir(SupabaseClient client, Map<String, Object?> evenement) {
  unawaited(
    client.functions
        .invoke('notifier', body: evenement)
        .then<void>(
          (reponse) => debugPrint('notifier : ${reponse.data}'),
          onError: (Object e) => debugPrint('notifier : $e'),
        ),
  );
}
