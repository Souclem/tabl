import 'notification.dart';

/// Mes notifications : ce qui arrive à mes souvenirs (j'aime,
/// commentaires) et à mes abonnements (demandes, suivis acceptés).
abstract interface class NotificationService {
  /// Les plus récentes d'abord, et jusqu'où je les ai déjà vues.
  Future<({List<NotificationTabl> notifications, DateTime? vuesLe})>
  mesNotifications();

  /// Tout ce qui est arrivé jusqu'à [moment] est vu : la pastille de la
  /// cloche s'éteint.
  Future<void> marquerVues(DateTime moment);

  /// Y a-t-il du nouveau depuis la dernière visite ? Pour la pastille de
  /// la cloche, vérifiée chaque minute : bien plus léger que
  /// [mesNotifications].
  Future<bool> aDesNouveautes();
}

/// [NotificationService.aDesNouveautes] tiré de la liste complète, pour
/// un service qui n'a rien de plus léger (les faux des tests).
mixin NouveautesParLaListe implements NotificationService {
  @override
  Future<bool> aDesNouveautes() async {
    final (:notifications, :vuesLe) = await mesNotifications();
    return aDesNouvelles(notifications, vuesLe: vuesLe);
  }
}
