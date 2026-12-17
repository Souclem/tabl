import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import 'sans_metadonnees.dart';

/// Les photos envoyées sont allégées (2026-12-17 : « quand les photos sont
/// plus petites, il ne faut pas charger la photo entière ») : la photo
/// elle-même, au plus [cote] pixels sur son petit côté (une photo de
/// l'appareil faisait 700 Ko et plus), et sa miniature, au plus
/// [coteVignette], déposée à côté sous [cheminVignette] : l'album d'un
/// profil, les listes, les petites vignettes la chargent à la place de la
/// grande. Les deux passent par [sansMetadonnees].
abstract final class TaillesPhotos {
  static const cote = 1440;
  static const qualite = 82;
  static const coteVignette = 600;
  static const qualiteVignette = 72;
}

/// La photo allégée, et sa miniature ; `null` : l'allègement a échoué
/// (format inconnu, appareil), la photo part comme avant, sans miniature.
typedef PhotoAllegee = ({Uint8List photo, Uint8List? vignette});

/// Réduit une photo à [cote] pixels au plus sur son petit côté, en JPEG de
/// [qualite] ; injectable pour les tests (le paquet passe par l'appareil).
typedef Reduire =
    Future<Uint8List> Function(
      Uint8List octets, {
      required int cote,
      required int qualite,
    });

/// Où se range la miniature d'une photo : à côté d'elle, même dossier,
/// son nom entier suivi de « -vignette.jpg » — la base retrouve ainsi la
/// photo d'origine (`photo_d_origine`, migration 20261217060000) et la
/// miniature se voit exactement comme elle.
String cheminVignette(String chemin) => '$chemin$suffixeVignette';

const suffixeVignette = '-vignette.jpg';

/// La photo prête à partir : allégée, sa miniature à côté (avec
/// [avecVignette]), sans métadonnées. Si l'appareil ne sait pas la
/// réduire, elle part comme avant.
Future<PhotoAllegee> allegerPhoto(
  Uint8List octets, {
  bool avecVignette = true,
  Reduire? reduire,
}) async {
  final reduction = reduire ?? _reduireSurLAppareil;
  try {
    final photo = await reduction(
      octets,
      cote: TaillesPhotos.cote,
      qualite: TaillesPhotos.qualite,
    );
    final vignette = avecVignette
        ? await reduction(
            photo,
            cote: TaillesPhotos.coteVignette,
            qualite: TaillesPhotos.qualiteVignette,
          )
        : null;
    // Plus lourde qu'avant (une photo déjà petite) : on garde l'originale.
    final legere = photo.length < octets.length ? photo : octets;
    return (
      photo: sansMetadonnees(legere),
      vignette: vignette == null ? null : sansMetadonnees(vignette),
    );
  } catch (e) {
    debugPrint('allegerPhoto : $e');
    return (photo: sansMetadonnees(octets), vignette: null);
  }
}

Future<Uint8List> _reduireSurLAppareil(
  Uint8List octets, {
  required int cote,
  required int qualite,
}) => FlutterImageCompress.compressWithList(
  octets,
  // Le petit côté descend à [cote] (le paquet ne l'agrandit jamais).
  minWidth: cote,
  minHeight: cote,
  quality: qualite,
  format: CompressFormat.jpeg,
  keepExif: false,
);

/// Ces photos, et leur miniature (qui part avec elles ; une photo sans
/// miniature, d'avant l'allègement, n'en a pas : le stockage l'ignore).
List<String> avecVignettes(Iterable<String> chemins) => [
  for (final c in chemins) ...[c, cheminVignette(c)],
];

/// Le lien d'une photo montrée en petit, parmi des [liens] signés avec
/// leurs miniatures ([avecVignettes]) : la miniature, sinon la photo.
String? lienPetit(Map<String, String> liens, String chemin) =>
    liens[cheminVignette(chemin)] ?? liens[chemin];
