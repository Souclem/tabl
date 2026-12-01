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

  /// Combien de nouvelles depuis la dernière visite, compté jusqu'à
  /// [nombreMaxNouveautesComptees] + 1 (« 9+ ») ? Pour le nombre sur la
  /// cloche, vérifié chaque minute : bien plus léger que
  /// [mesNotifications] (les plus récentes seulement, sans photos).
  Future<int> nombreDeNouveautes();
}

/// [NotificationService.nombreDeNouveautes] tiré de la liste complète,
/// pour un service qui n'a rien de plus léger (les faux des tests).
mixin NouveautesParLaListe implements NotificationService {
  @override
  Future<int> nombreDeNouveautes() async {
    final (:notifications, :vuesLe) = await mesNotifications();
    return nombreDeNouvelles(notifications, vuesLe: vuesLe);
  }
}
