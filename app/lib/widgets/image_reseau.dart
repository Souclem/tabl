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
/// - **Gardée sur le téléphone** quand c'est la photo d'un moment ou
///   d'un Instant (un lien signé, voir `liensSignes`) : un nouveau
///   lancement ne la retélécharge pas. Le lien change à chaque lancement (sa signature),
///   le chemin de la photo jamais : c'est lui qui la retrouve. Ces photos
///   ne changent pas une fois envoyées ; une photo de profil, elle, peut
///   changer sous la même adresse : elle est toujours relue, et sa
///   dernière version gardée ne sert que sans réseau (l'app hors ligne
///   montre encore les visages).
class TablImageReseau extends StatelessWidget {
  const TablImageReseau(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.erreur,
    this.attente,
    this.largeurMax,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;

  /// Montré si la photo ne se charge pas ; `null` : rien.
  final Widget? erreur;

  /// Montré tant que la photo n'est pas arrivée ; elle arrive alors comme
  /// dans la maquette de l'étiquette (2026-12-07) : un fondu, un
  /// défloutage, un léger zoom. Arrivée tout de suite (déjà sur le
  /// téléphone), elle s'affiche simplement. `null` : rien en attendant,
  /// la photo apparaît d'un coup.
  final Widget? attente;

  /// Décodée à cette largeur, en pixels, quelle que soit sa place : une
  /// photo qu'on floute (le halo d'une publication) n'a pas besoin de
  /// détails.
  final int? largeurMax;

  /// Charge d'avance la photo de [url] qui sera affichée à la [taille]
  /// donnée (les publications suivantes du Fil) : à l'écran, elle est
  /// déjà là. La même clé que l'affichage, sinon elle serait chargée deux
  /// fois.
  static Future<void> precharger(
    BuildContext context,
    String url,
    Size taille,
  ) {
    final densite = MediaQuery.maybeDevicePixelRatioOf(context) ?? 3;
    return precacheImage(
      _fournisseur(
        url,
        _plusGrand(_fini(taille.width), _fini(taille.height)),
        densite,
      ),
      context,
      onError: (_, _) {},
    );
  }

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
    if (width != null || height != null || largeurMax != null) {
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
    final largeurMax = this.largeurMax;
    final attente = this.attente;
    return Image(
      image: largeurMax != null
          ? ResizeImage(
              ImageEnCache(url),
              width: largeurMax,
              allowUpscaling: false,
            )
          : _fournisseur(url, cote, densite),
      fit: fit,
      width: width,
      height: height,
      // Un palier franchi : l'ancienne image reste là jusqu'à la nouvelle.
      gaplessPlayback: true,
      // Sans attente : un fondu court, pour qu'aucune photo n'apparaisse
      // d'un coup (2026-12-17).
      frameBuilder: attente == null
          ? (context, enfant, image, synchrone) => _Fondu(
              arrivee: image != null,
              synchrone: synchrone,
              child: enfant,
            )
          : (context, enfant, image, synchrone) => _Arrivee(
              arrivee: image != null,
              synchrone: synchrone,
              attente: attente,
              child: enfant,
            ),
      errorBuilder: (_, _, _) => erreur ?? const SizedBox.shrink(),
    );
  }

  /// La photo de [url] décodée au palier qui couvre [cote] points.
  static ImageProvider _fournisseur(String url, double? cote, double densite) {
    final image = ImageEnCache(url);
    final voulu = cote == null ? null : cote * densite * _marge;
    final palier = voulu == null
        ? null
        : _paliers.where((p) => p >= voulu).firstOrNull;
    return palier == null
        ? image
        : ResizeImage(image, width: palier, allowUpscaling: false);
  }

  static double? _plusGrand(double? a, double? b) => switch ((a, b)) {
    (final a?, final b?) => a > b ? a : b,
    (final a?, null) => a,
    (null, final b?) => b,
    (null, null) => null,
  };

  static double? _fini(double v) => v.isFinite && v > 0 ? v : null;
}

/// La photo qui arrive, sans attente derrière : en fondu (0,25 s), sauf
/// si elle était déjà là (sous 150 ms, ou du cache de la mémoire) — une
/// liste qu'on fait défiler ne clignote pas.
class _Fondu extends StatefulWidget {
  const _Fondu({
    required this.arrivee,
    required this.synchrone,
    required this.child,
  });

  final bool arrivee;
  final bool synchrone;
  final Widget child;

  @override
  State<_Fondu> createState() => _FonduState();
}

class _FonduState extends State<_Fondu> {
  final _depuis = Stopwatch()..start();
  late bool _sansEffet = widget.synchrone;

  @override
  void didUpdateWidget(_Fondu avant) {
    super.didUpdateWidget(avant);
    if (widget.arrivee && !avant.arrivee) {
      _depuis.stop();
      _sansEffet =
          widget.synchrone ||
          _depuis.elapsed < const Duration(milliseconds: 150) ||
          MediaQuery.disableAnimationsOf(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sansEffet) return widget.child;
    return AnimatedOpacity(
      opacity: widget.arrivee ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: widget.child,
    );
  }
}

/// L'attente, puis la photo qui arrive : sous [_rapide], elle s'affiche
/// simplement ; plus tard, en fondu (0,55 s), en se défloutant (0,8 s) et
/// en reculant à peine (zoom de 1,04 à 1, en 1 s).
class _Arrivee extends StatefulWidget {
  const _Arrivee({
    required this.arrivee,
    required this.synchrone,
    required this.attente,
    required this.child,
  });

  final bool arrivee;
  final bool synchrone;
  final Widget attente;
  final Widget child;

  @override
  State<_Arrivee> createState() => _ArriveeState();
}

class _ArriveeState extends State<_Arrivee>
    with SingleTickerProviderStateMixin {
  /// Arrivée avant ce délai : pas d'effet, elle était presque là.
  static const _rapide = Duration(milliseconds: 150);
  static const _flou = 14.0;
  static const _zoom = 1.04;
  static const _courbe = Cubic(0.2, 0.7, 0.2, 1);

  final _depuis = Stopwatch()..start();
  late final _effet = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    if (widget.arrivee) _arriver();
  }

  @override
  void didUpdateWidget(_Arrivee avant) {
    super.didUpdateWidget(avant);
    if (widget.arrivee && !avant.arrivee) _arriver();
  }

  void _arriver() {
    _depuis.stop();
    if (widget.synchrone ||
        _depuis.elapsed < _rapide ||
        MediaQuery.disableAnimationsOf(context)) {
      _effet.value = 1;
    } else {
      _effet.forward();
    }
  }

  @override
  void dispose() {
    _effet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.arrivee) {
      return Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: widget.attente),
          widget.child,
        ],
      );
    }
    return AnimatedBuilder(
      animation: _effet,
      child: widget.child,
      builder: (context, photo) {
        final t = _effet.value;
        if (t >= 1) return photo!;
        final flou =
            _flou * (1 - const Interval(0, 0.8, curve: _courbe).transform(t));
        Widget vue = Transform.scale(
          scale: _zoom - (_zoom - 1) * _courbe.transform(t),
          child: photo,
        );
        if (flou > 0.1) {
          vue = ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: flou, sigmaY: flou),
            child: vue,
          );
        }
        return Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(child: widget.attente),
            Opacity(
              opacity: const Interval(0, 0.55, curve: Curves.ease).transform(t),
              child: vue,
            ),
          ],
        );
      },
    );
  }
}

/// L'app essayée sans réseau (`--dart-define=TABL_SANS_RESEAU=true`, en
/// debug seulement, voir `ClientAvecDelai`).
const _essaiSansReseau = kDebugMode && bool.fromEnvironment('TABL_SANS_RESEAU');

/// La photo de [url], cherchée d'abord sur le téléphone quand c'est un
/// lien signé (voir [TablImageReseau]), sinon téléchargée — et alors
/// gardée.
@immutable
class ImageEnCache extends ImageProvider<ImageEnCache> {
  const ImageEnCache(this.url);

  final String url;

  /// Un lien signé du stockage : la photo d'un moment ou d'un Instant.
  bool get _signe => url.contains('/storage/v1/object/sign/');

  /// Gardée sur le téléphone : la photo d'un moment ou d'un Instant, qui
  /// ne change pas une fois envoyée.
  bool get _aGarder => _signe;

  /// Une autre photo de notre stockage (une photo de profil) : gardée
  /// aussi, mais seulement montrée de là quand le réseau manque.
  bool get _deSecours => !_aGarder && url.contains('/storage/v1/object/');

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
    final fichier = _aGarder || _deSecours ? await _fichier() : null;
    if (_aGarder && fichier != null) {
      final gardee = await _lireGardee(fichier);
      if (gardee != null) {
        return decode(await ui.ImmutableBuffer.fromUint8List(gardee));
      }
    }
    // Une seule fois à la fois, même demandée à deux tailles (la photo et
    // son halo) : le second attend le téléchargement du premier.
    // (Le rappel ne rend rien : rendre le téléchargement retiré ferait
    // attendre ce téléchargement par lui-même, sans fin.)
    try {
      final octets = await (_enCours[cle] ??= _telechargerEtGarder(fichier)
          .whenComplete(() {
            _enCours.remove(cle);
          }));
      return await decode(await ui.ImmutableBuffer.fromUint8List(octets));
    } catch (e) {
      // Sans réseau : la dernière version gardée d'une photo de profil.
      final gardee = _deSecours && fichier != null
          ? await _lireGardee(fichier)
          : null;
      if (gardee == null) rethrow;
      return decode(await ui.ImmutableBuffer.fromUint8List(gardee));
    }
  }

  static Future<Uint8List?> _lireGardee(File fichier) async {
    try {
      if (!await fichier.exists()) return null;
      final octets = await fichier.readAsBytes();
      return octets.isEmpty ? null : octets;
    } catch (e) {
      debugPrint('ImageEnCache: lecture : $e');
      return null;
    }
  }

  /// Les téléchargements en cours, par [cle].
  static final _enCours = <String, Future<Uint8List>>{};

  Future<Uint8List> _telechargerEtGarder(File? fichier) async {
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
    return octets;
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
    if (_essaiSansReseau) {
      throw const SocketException('essai sans réseau');
    }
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
