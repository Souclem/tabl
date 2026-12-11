import UIKit
import UniformTypeIdentifiers

/// « Partager » → Tabl, depuis TikTok, Instagram, YouTube… (2026-12-07).
///
/// Ce que l'app partage (un lien, parfois avec du texte) est rangé pour
/// Tabl dans le groupe d'apps commun, puis Tabl s'ouvre et demande le
/// restaurant (`PartagesTabl` dans AppDelegate.swift, canal
/// `tabl/partages`). Rien d'autre n'est lu, rien n'est envoyé d'ici.
final class ShareViewController: UIViewController {
  /// Le groupe d'apps partagé avec Tabl, et la liste qui attend.
  static let groupe = "group.be.tabl.app"
  static let cle = "partages_en_attente"

  /// Une publication n'a jamais besoin de plus ; dix au plus en attente.
  private static let longueurMax = 4000
  private static let attenteMax = 10

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .clear
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    Task { @MainActor in
      await ranger(await lire())
      ouvrirTabl()
      extensionContext?.completeRequest(returningItems: nil)
    }
  }

  /// Le texte et les liens partagés, sans doublon, dans l'ordre.
  private func lire() async -> String {
    var morceaux: [String] = []
    func garder(_ texte: String?) {
      guard let t = texte?.trimmingCharacters(in: .whitespacesAndNewlines),
        !t.isEmpty, !morceaux.contains(t)
      else { return }
      morceaux.append(t)
    }
    let elements = extensionContext?.inputItems as? [NSExtensionItem] ?? []
    for element in elements {
      garder(element.attributedContentText?.string)
      for fournisseur in element.attachments ?? [] {
        if fournisseur.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
          let lu = try? await fournisseur.loadItem(forTypeIdentifier: UTType.url.identifier)
          garder((lu as? URL)?.absoluteString ?? (lu as? String))
        } else if fournisseur.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
          let lu = try? await fournisseur.loadItem(forTypeIdentifier: UTType.plainText.identifier)
          garder(lu as? String)
        }
      }
    }
    return morceaux.joined(separator: "\n")
  }

  private func ranger(_ recu: String) async {
    guard !recu.isEmpty, let commun = UserDefaults(suiteName: Self.groupe) else { return }
    var attente = commun.stringArray(forKey: Self.cle) ?? []
    attente.append(String(recu.prefix(Self.longueurMax)))
    commun.set(Array(attente.suffix(Self.attenteMax)), forKey: Self.cle)
  }

  /// Ouvre Tabl (`tabl://partage`). S'il ne s'ouvre pas, le partage
  /// attend : Tabl le trouvera à sa prochaine ouverture.
  private func ouvrirTabl() {
    guard let lien = URL(string: "tabl://partage") else { return }
    var repondeur: UIResponder? = self
    while let r = repondeur {
      if let application = r as? UIApplication {
        if #available(iOS 18.0, *) {
          application.open(lien, options: [:], completionHandler: nil)
        } else {
          _ = application.perform(NSSelectorFromString("openURL:"), with: lien)
        }
        return
      }
      repondeur = r.next
    }
  }
}
