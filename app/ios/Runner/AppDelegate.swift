import Flutter
import StoreKit
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Les notifications affichées ou touchées passent par ici, puis par
    // les plugins (dont NotificationsTabl ci-dessous).
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NotificationsTabl") {
      NotificationsTabl.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PartagesTabl") {
      PartagesTabl.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NoteTabl") {
      NoteTabl.register(with: registrar)
    }
  }
}

/// La fenêtre d'Apple qui propose de noter Tabl, pour Dart (`DemandeDeNote`,
/// canal `tabl/note`) : iOS décide seul s'il la montre (trois fois par an
/// au plus, jamais pendant les essais de TestFlight).
final class NoteTabl: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let canal = FlutterMethodChannel(
      name: "tabl/note", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(NoteTabl(), channel: canal)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "demander" else {
      result(FlutterMethodNotImplemented)
      return
    }
    Task { @MainActor in
      let scene = UIApplication.shared.connectedScenes
        .first { $0.activationState == .foregroundActive } as? UIWindowScene
      if let scene {
        if #available(iOS 16.0, *) {
          AppStore.requestReview(in: scene)
        } else {
          SKStoreReviewController.requestReview(in: scene)
        }
      }
      result(nil)
    }
  }
}

/// Les publications partagées vers Tabl (TikTok, Instagram…), pour Dart
/// (`PartageServiceSupabase`, canal `tabl/partages`) : l'extension de
/// partage (ios/Partage/) les range dans le groupe d'apps commun ;
/// `prendre` les rend et les oublie, chacune n'arrive qu'une fois.
final class PartagesTabl: NSObject, FlutterPlugin {
  private static let groupe = "group.be.tabl.app"
  private static let cle = "partages_en_attente"

  static func register(with registrar: FlutterPluginRegistrar) {
    let canal = FlutterMethodChannel(
      name: "tabl/partages", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(PartagesTabl(), channel: canal)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "prendre" else {
      result(FlutterMethodNotImplemented)
      return
    }
    let commun = UserDefaults(suiteName: Self.groupe)
    let recus = commun?.stringArray(forKey: Self.cle) ?? []
    commun?.removeObject(forKey: Self.cle)
    result(recus)
  }
}

/// Les notifications du téléphone, pour Dart (`NotificationsSystemeSupabase`,
/// canal `tabl/notifications`) : l'autorisation, le jeton de l'appareil
/// pour APNs, et la notification touchée.
final class NotificationsTabl: NSObject, FlutterPlugin {
  private let canal: FlutterMethodChannel
  /// Dart écoute-t-il déjà ? Sinon, la notification qui a ouvert l'app
  /// attend qu'il soit prêt.
  private var dartPret = false
  private var toucheeEnAttente: [String: Any]?

  init(canal: FlutterMethodChannel) {
    self.canal = canal
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let canal = FlutterMethodChannel(
      name: "tabl/notifications", binaryMessenger: registrar.messenger())
    let instance = NotificationsTabl(canal: canal)
    registrar.addMethodCallDelegate(instance, channel: canal)
    registrar.addApplicationDelegate(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "activer":
      // iOS ne pose la question qu'une fois ; ensuite il répond seul.
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) {
        accordee, _ in
        DispatchQueue.main.async {
          if accordee { UIApplication.shared.registerForRemoteNotifications() }
          result(accordee)
        }
      }
    case "remplacerRappels":
      // Les rappels de brouillon (« Votre moment vous attend ») : tous ceux
      // programmés sont remplacés par la liste reçue, vide pour les retirer.
      let rappels = call.arguments as? [[String: Any]] ?? []
      let centre = UNUserNotificationCenter.current()
      centre.getPendingNotificationRequests { demandes in
        centre.removePendingNotificationRequests(
          withIdentifiers: demandes.map(\.identifier).filter { $0.hasPrefix("brouillon-") })
        for rappel in rappels {
          guard let id = rappel["id"] as? String,
            let secondes = (rappel["secondes"] as? NSNumber)?.doubleValue, secondes > 0
          else { continue }
          let contenu = UNMutableNotificationContent()
          contenu.title = rappel["titre"] as? String ?? ""
          contenu.body = rappel["corps"] as? String ?? ""
          contenu.sound = .default
          contenu.userInfo = [
            "type": "brouillon",
            "brouillon_id": rappel["brouillonId"] as? String ?? "",
          ]
          centre.add(
            UNNotificationRequest(
              identifier: id, content: contenu,
              trigger: UNTimeIntervalNotificationTrigger(timeInterval: secondes, repeats: false)))
        }
        DispatchQueue.main.async { result(nil) }
      }
    case "annulerRappels":
      // Un brouillon publié ou supprimé : ses rappels, à venir ou affichés,
      // disparaissent.
      let ids = call.arguments as? [String] ?? []
      let centre = UNUserNotificationCenter.current()
      centre.removePendingNotificationRequests(withIdentifiers: ids)
      centre.removeDeliveredNotifications(withIdentifiers: ids)
      result(nil)
    case "pret":
      dartPret = true
      if let enAttente = toucheeEnAttente {
        toucheeEnAttente = nil
        canal.invokeMethod("touchee", arguments: enAttente)
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    let jeton = deviceToken.map { String(format: "%02x", $0) }.joined()
    canal.invokeMethod("jeton", arguments: jeton)
  }

  func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    canal.invokeMethod("erreur", arguments: error.localizedDescription)
  }

  // App ouverte : la notification s'affiche quand même, en bannière.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler:
      @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .list, .sound])
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    var donnees: [String: Any] = [:]
    for (cle, valeur) in response.notification.request.content.userInfo {
      if let cle = cle as? String, cle != "aps", let texte = valeur as? String {
        donnees[cle] = texte
      }
    }
    if dartPret {
      canal.invokeMethod("touchee", arguments: donnees)
    } else {
      toucheeEnAttente = donnees
    }
    completionHandler()
  }
}
