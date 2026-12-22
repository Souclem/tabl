// Les miniatures des photos déjà publiées (scripts/miniatures_photos.py) :
// chaque JPEG de <entrée> devient, dans <sortie>, sa miniature de 600 px
// sur son petit côté, comme celles de l'app (`allegerPhoto`,
// app/lib/services/stockage/photos_legeres.dart) : redressée selon son
// orientation, en JPEG de qualité 72, sans aucune métadonnée (l'image est
// refaite de ses pixels). Écrit le chemin relatif de chaque miniature faite.
//   swift scripts/miniatures_photos.swift <entrée> <sortie>
import Foundation
import ImageIO
import UniformTypeIdentifiers

let cote = 600.0
let qualite = 0.72
let entree = URL(fileURLWithPath: CommandLine.arguments[1])
let sortie = URL(fileURLWithPath: CommandLine.arguments[2])
var echecs = 0

let fichiers = FileManager.default.enumerator(at: entree, includingPropertiesForKeys: nil)!
for case let url as URL in fichiers where ["jpg", "jpeg"].contains(url.pathExtension.lowercased()) {
  let relatif = String(url.path.dropFirst(entree.path.count + 1))
  guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
    let proprietes = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
    let largeur = proprietes[kCGImagePropertyPixelWidth] as? Double,
    let hauteur = proprietes[kCGImagePropertyPixelHeight] as? Double
  else {
    FileHandle.standardError.write("illisible : \(relatif)\n".data(using: .utf8)!)
    echecs += 1
    continue
  }
  // Le petit côté à 600 px, jamais agrandi.
  let petit = min(largeur, hauteur)
  let grand = max(largeur, hauteur)
  let maxPixels = petit <= cote ? grand : (grand * cote / petit).rounded()
  let options: [CFString: Any] = [
    kCGImageSourceCreateThumbnailFromImageAlways: true,
    kCGImageSourceCreateThumbnailWithTransform: true,
    kCGImageSourceThumbnailMaxPixelSize: maxPixels,
  ]
  let cible = sortie.appendingPathComponent(relatif + "-vignette.jpg")
  try? FileManager.default.createDirectory(
    at: cible.deletingLastPathComponent(), withIntermediateDirectories: true)
  guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
    let destination = CGImageDestinationCreateWithURL(
      cible as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
  else {
    FileHandle.standardError.write("non réduite : \(relatif)\n".data(using: .utf8)!)
    echecs += 1
    continue
  }
  CGImageDestinationAddImage(
    destination, image,
    [kCGImageDestinationLossyCompressionQuality: qualite] as CFDictionary)
  if CGImageDestinationFinalize(destination) {
    print(relatif + "-vignette.jpg")
  } else {
    echecs += 1
  }
}
exit(echecs == 0 ? 0 : 1)
