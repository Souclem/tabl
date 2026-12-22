import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'avatar.dart';

import '../l10n/textes.dart';

/// Une photo qu'on agrandit à deux doigts, comme sur Instagram : elle se
/// lève au-dessus de tout l'écran, suit les doigts (agrandie et déplacée)
/// sur un fond qui s'assombrit, et revient à sa place quand on les lève.
///
/// Un seul doigt ne fait rien : la page défile, les photos d'un carrousel
/// glissent, un toucher reste un toucher.
class TablZoomPhoto extends StatefulWidget {
  const TablZoomPhoto({super.key, required this.child, this.arrondi = 0});

  /// La photo, telle qu'elle est affichée (la même, levée, pendant le
  /// zoom).
  final Widget child;

  /// L'arrondi des coins de la photo, gardé pendant le zoom.
  final double arrondi;

  /// Jusqu'où on peut agrandir.
  static const double echelleMax = 4;

  @override
  State<TablZoomPhoto> createState() => _TablZoomPhotoState();
}

class _TablZoomPhotoState extends State<TablZoomPhoto>
    with SingleTickerProviderStateMixin {
  OverlayEntry? _calque;

  /// Où est la photo à l'écran, et où les doigts se sont posés.
  Rect _place = Rect.zero;
  Offset _focaleDepart = Offset.zero;

  /// Agrandie de [echelle] autour de [focale] (dans la photo), déplacée de
  /// [decalage].
  final _vue = ValueNotifier<({double echelle, Offset decalage})>((
    echelle: 1,
    decalage: Offset.zero,
  ));
  Offset _focale = Offset.zero;

  /// Le retour à sa place, doigts levés.
  late final _retour = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  ({double echelle, Offset decalage})? _depuis;

  bool get _leve => _calque != null;

  @override
  void initState() {
    super.initState();
    _retour.addListener(() {
      final depuis = _depuis;
      if (depuis == null) return;
      final t = Curves.easeOutCubic.transform(_retour.value);
      _vue.value = (
        echelle: lerpDouble(depuis.echelle, 1, t)!,
        decalage: Offset.lerp(depuis.decalage, Offset.zero, t)!,
      );
    });
    _retour.addStatusListener((statut) {
      if (statut == AnimationStatus.completed) _reposer();
    });
  }

  void _debut(ScaleStartDetails details) {
    final boite = context.findRenderObject();
    if (boite is! RenderBox || !boite.hasSize) return;
    _retour.stop();
    _depuis = null;
    _place = boite.localToGlobal(Offset.zero) & boite.size;
    _focaleDepart = details.focalPoint;
    _focale = details.focalPoint - _place.topLeft;
    _vue.value = (echelle: 1, decalage: Offset.zero);
    if (_calque == null) {
      _calque = OverlayEntry(builder: _calqueLeve);
      Overlay.of(context, rootOverlay: true).insert(_calque!);
      setState(() {});
    }
  }

  void _suivre(ScaleUpdateDetails details) {
    if (!_leve || _depuis != null) return;
    _vue.value = (
      echelle: details.scale.clamp(1.0, TablZoomPhoto.echelleMax),
      decalage: details.focalPoint - _focaleDepart,
    );
  }

  void _fin(ScaleEndDetails _) {
    if (!_leve) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _reposer();
      return;
    }
    _depuis = _vue.value;
    _retour.forward(from: 0);
  }

  void _reposer() {
    _depuis = null;
    _calque?.remove();
    _calque = null;
    if (mounted) setState(() {});
  }

  Widget _calqueLeve(BuildContext context) {
    return IgnorePointer(
      child: ValueListenableBuilder(
        valueListenable: _vue,
        builder: (context, vue, photo) {
          // Le fond s'assombrit à mesure qu'on agrandit.
          final voile = ((vue.echelle - 1) / 1.2).clamp(0.0, 1.0) * 0.72;
          return Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: TablSurPhoto.encre.withValues(alpha: voile),
                ),
              ),
              Positioned.fromRect(
                rect: _place,
                child: Transform.translate(
                  offset: vue.decalage,
                  child: Transform.scale(
                    scale: vue.echelle,
                    origin: _focale - _place.size.center(Offset.zero),
                    child: photo,
                  ),
                ),
              ),
            ],
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.arrondi),
          child: widget.child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _calque?.remove();
    _retour.dispose();
    _vue.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      gestures: {
        _Pincement: GestureRecognizerFactoryWithHandlers<_Pincement>(
          _Pincement.new,
          (r) => r
            ..onStart = _debut
            ..onUpdate = _suivre
            ..onEnd = _fin,
        ),
      },
      // Levée, la photo n'est plus ici : sa place reste, vide.
      child: Opacity(opacity: _leve ? 0 : 1, child: widget.child),
    );
  }
}

/// Le zoom à deux doigts : ne prend la main qu'avec deux doigts posés,
/// avant que la page ne commence à défiler. Un doigt seul (défiler, faire
/// glisser un carrousel, toucher) reste aux autres gestes.
class _Pincement extends ScaleGestureRecognizer {
  final _doigts = <int>{};

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _doigts.add(event.pointer);
    if (_doigts.length >= 2) resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _doigts.remove(event.pointer);
    }
    super.handleEvent(event);
  }

  @override
  void resolve(GestureDisposition disposition) {
    // Un doigt qui glisse ne zoome pas : il fait défiler.
    if (disposition == GestureDisposition.accepted && _doigts.length < 2) {
      return;
    }
    super.resolve(disposition);
  }

  @override
  void rejectGesture(int pointer) {
    _doigts.remove(pointer);
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _doigts.clear();
    super.didStopTrackingLastPointer(pointer);
  }
}

/// La photo de profil qu'on touche pour la voir en grand : elle grandit
/// jusqu'au milieu de l'écran, sur un fond flouté ; toucher n'importe où la
/// referme. Sans photo (l'initiale seule), rien ne s'ouvre.
class TablAvatarAgrandissable extends StatelessWidget {
  const TablAvatarAgrandissable({
    super.key,
    required this.pseudo,
    required this.photoUrl,
    required this.rayon,
  });

  final String pseudo;
  final String? photoUrl;
  final double rayon;

  @override
  Widget build(BuildContext context) {
    // Profil : l'en-tête de son profil, on y est déjà ; elle s'agrandit.
    final avatar = TablAvatar(pseudo: pseudo, photoUrl: photoUrl, rayon: rayon);
    final url = photoUrl;
    if (url == null) return avatar;
    final tag = _CleAvatar(url, context.hashCode);
    return Semantics(
      button: true,
      label: tr.voirLaPhotoDeProfil,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context, rootNavigator: true).push(
          PageRouteBuilder<void>(
            opaque: false,
            barrierDismissible: true,
            barrierLabel: tr.fermer,
            transitionDuration: const Duration(milliseconds: 320),
            reverseTransitionDuration: const Duration(milliseconds: 240),
            pageBuilder: (_, _, _) =>
                _AvatarEnGrand(tag: tag, pseudo: pseudo, photoUrl: url),
          ),
        ),
        child: Hero(tag: tag, child: avatar),
      ),
    );
  }
}

/// La clé du vol de la photo de profil : la même photo, au même endroit.
class _CleAvatar {
  const _CleAvatar(this.url, this.place);

  final String url;
  final int place;

  @override
  bool operator ==(Object other) =>
      other is _CleAvatar && other.url == url && other.place == place;

  @override
  int get hashCode => Object.hash(url, place);
}

class _AvatarEnGrand extends StatelessWidget {
  const _AvatarEnGrand({
    required this.tag,
    required this.pseudo,
    required this.photoUrl,
  });

  final Object tag;
  final String pseudo;
  final String photoUrl;

  @override
  Widget build(BuildContext context) {
    final arrivee = ModalRoute.of(context)!.animation!;
    // Sur un iPad, pas plus grande que la colonne du contenu.
    final largeur = math.min(
      MediaQuery.sizeOf(context).width,
      TablTokens.largeurColonne,
    );
    final rayon = (largeur - 2 * TablTokens.espaceXl) / 2;
    return Semantics(
      button: true,
      label: tr.fermerLaPhoto,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).pop(),
        onVerticalDragEnd: (_) => Navigator.of(context).pop(),
        child: AnimatedBuilder(
          animation: arrivee,
          builder: (context, enfant) {
            final t = Curves.easeOut.transform(arrivee.value);
            return BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18 * t, sigmaY: 18 * t),
              child: ColoredBox(
                color: TablSurPhoto.encre.withValues(alpha: 0.45 * t),
                child: enfant,
              ),
            );
          },
          child: Center(
            child: Hero(
              tag: tag,
              // Profil : sa photo agrandie, sur son profil.
              child: TablAvatar(
                pseudo: pseudo,
                photoUrl: photoUrl,
                rayon: rayon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
