import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

/// Une photo venue du réseau, à la place d'`Image.network`, pour deux
/// raisons :
///
/// - **Décodée à la taille où elle est affichée**, jamais en pleine
///   résolution : une case de l'album fait 130 points, inutile d'y
///   décoder une photo de 1 600 pixels. Quarante cases en pleine
///   résolution remplissaient la mémoire des images, qui en jetait :
///   des photos restaient vides en remontant.
/// - **Gardée sur le téléphone** quand c'est une photo d'un moment ou d'un
///   Instant (un lien signé, voir `liensSignes`) : un nouveau lancement ne
///   la retélécharge pas. Le lien change à chaque lancement (sa signature),
///   le chemin de la photo jamais : c'est lui qui la retrouve. Ces photos
///   ne changent pas une fois envoyées ; une photo de profil, elle, peut
///   changer sous la même adresse : elle n'est gardée qu'en mémoire.
class TablImageReseau extends StatelessWidget {
  const TablImageReseau(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.erreur,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;

  /// Montré si la photo ne se charge pas ; `null` : rien.
  final Widget? erreur;

  /// De la marge pour une photo plus large que sa place (posée en
  /// [BoxFit.cover], elle déborde des côtés).
  static const _marge = 1.4;

  /// Les largeurs de décodage : une photo qui grandit (le vol de l'album
  /// vers le moment en grand) n'est redécodée qu'en passant un palier,
  /// pas à chaque image de l'animation.
  static const _paliers = [256, 512, 1024, 2048];

  @override
  Widget build(BuildContext context) {
    final densite = MediaQuery.maybeDevicePixelRatioOf(context) ?? 3;
    // Taille donnée (un avatar) : pas besoin de mesurer sa place — et une
    // mesure (LayoutBuilder) serait refusée dans une rangée qui calcule sa
    // hauteur d'après son contenu (IntrinsicHeight).
    if (width != null || height != null) {
      return _image(_plusGrand(width, height), densite);
    }
    return LayoutBuilder(
      builder: (context, contraintes) => _image(
        _plusGrand(_fini(contraintes.maxWidth), _fini(contraintes.maxHeight)),
        densite,
      ),
    );
  }

  Widget _image(double? cote, double densite) {
    ImageProvider image = ImageEnCache(url);
    final voulu = cote == null ? null : cote * densite * _marge;
    final palier = voulu == null
        ? null
        : _paliers.where((p) => p >= voulu).firstOrNull;
    if (palier != null) {
      image = ResizeImage(image, width: palier, allowUpscaling: false);
    }
    return Image(
      image: image,
      fit: fit,
      width: width,
      height: height,
      // Un palier franchi : l'ancienne image reste là jusqu'à la nouvelle.
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => erreur ?? const SizedBox.shrink(),
    );
  }

  static double? _plusGrand(double? a, double? b) => switch ((a, b)) {
    (final a?, final b?) => a > b ? a : b,
    (final a?, null) => a,
    (null, final b?) => b,
    (null, null) => null,
  };

  static double? _fini(double v) => v.isFinite && v > 0 ? v : null;
}

/// La photo de [url], cherchée d'abord sur le téléphone quand c'est un
/// lien signé (voir [TablImageReseau]), sinon téléchargée — et alors
/// gardée.
@immutable
class ImageEnCache extends ImageProvider<ImageEnCache> {
  const ImageEnCache(this.url);

  final String url;

  /// Un lien signé du stockage : la photo d'un moment ou d'un Instant.
  bool get _signe => url.contains('/storage/v1/object/sign/');

  /// Ce qui reconnaît la photo d'un chargement à l'autre : son chemin
  /// pour un lien signé (la signature change), l'adresse sinon.
  String get cle => _signe ? url.split('?').first : url;

  @override
  Future<ImageEnCache> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    ImageEnCache key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _charger(decode),
    scale: 1,
    debugLabel: url,
  );

  Future<ui.Codec> _charger(ImageDecoderCallback decode) async {
    final fichier = _signe ? await _fichier() : null;
    if (fichier != null && await fichier.exists()) {
      try {
        final octets = await fichier.readAsBytes();
        if (octets.isNotEmpty) {
          return await decode(await ui.ImmutableBuffer.fromUint8List(octets));
        }
      } catch (e) {
        debugPrint('ImageEnCache: lecture : $e');
      }
    }
    final octets = await _telecharger();
    if (fichier != null) {
      // Pas d'attente : la photo s'affiche sans attendre l'écriture.
      unawaited(
        fichier
            .create(recursive: true)
            .then((f) => f.writeAsBytes(octets, flush: true))
            .catchError((Object e) {
              debugPrint('ImageEnCache: écriture : $e');
              return fichier;
            }),
      );
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(octets));
  }

  // Un seul client pour toutes les photos, comme NetworkImage : la
  // connexion au serveur se réutilise au lieu de refaire la poignée de
  // main TCP + TLS à chaque photo. Recréé seulement si les surcharges
  // HTTP changent (les tests en posent une par zone).
  static HttpClient? _client;
  static HttpOverrides? _clientPour;

  static HttpClient get _clientPartage {
    final surcharge = HttpOverrides.current;
    if (_client == null || !identical(surcharge, _clientPour)) {
      _client = HttpClient()..autoUncompress = false;
      _clientPour = surcharge;
    }
    return _client!;
  }

  Future<Uint8List> _telecharger() async {
    final requete = await _clientPartage.getUrl(Uri.parse(url));
    final reponse = await requete.close();
    if (reponse.statusCode != HttpStatus.ok) {
      await reponse.drain<void>();
      throw HttpException(
        'Photo indisponible (${reponse.statusCode})',
        uri: Uri.parse(url),
      );
    }
    final octets = await consolidateHttpClientResponseBytes(reponse);
    if (octets.isEmpty) {
      throw HttpException('Photo vide', uri: Uri.parse(url));
    }
    return octets;
  }

  static Future<Directory?>? _dossier;

  /// Efface les photos gardées sur le téléphone, et celles décodées en
  /// mémoire : à la déconnexion, rien ne reste pour le compte suivant.
  static Future<void> toutEffacer() async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    try {
      final dossier = await (_dossier ??= _dossierCache());
      if (dossier != null && await dossier.exists()) {
        await dossier.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('ImageEnCache : effacer : $e');
    }
  }

  /// Le fichier de cette photo dans le cache de l'app (que le système
  /// peut vider s'il manque de place) ; `null` sans dossier (les tests).
  Future<File?> _fichier() async {
    final dossier = await (_dossier ??= _dossierCache());
    if (dossier == null) return null;
    return File('${dossier.path}/${empreinte(cle)}');
  }

  static Future<Directory?> _dossierCache() async {
    try {
      final racine = await getApplicationCacheDirectory();
      return Directory('${racine.path}/photos_tabl');
    } catch (e) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) => other is ImageEnCache && other.cle == cle;

  @override
  int get hashCode => cle.hashCode;

  @override
  String toString() => 'ImageEnCache("$cle")';
}

/// Un nom de fichier stable pour [texte] (FNV-1a sur 64 bits, en
/// hexadécimal) : le même chemin donne toujours le même fichier.
@visibleForTesting
String empreinte(String texte) {
  var h = 0xcbf29ce484222325;
  for (final unite in texte.codeUnits) {
    h ^= unite;
    // Les entiers font 64 bits : le produit déborde et boucle, comme voulu.
    h *= 0x100000001b3;
  }
  return h.toUnsigned(64).toRadixString(16).padLeft(16, '0');
}
