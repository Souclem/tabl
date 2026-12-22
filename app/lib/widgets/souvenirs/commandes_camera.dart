import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/barre.dart';
import '../../theme/tabl_theme.dart';
import '../../theme/tokens.dart';
import '../boutons.dart';
import '../bulle_loupe.dart';
import 'verre_camera.dart';

/// Une icône posée sur le viseur, sans fond derrière (le flash, le
/// retour) : 44 px
/// pour le doigt, une ombre pour la lire.
class BoutonIconeCamera extends StatelessWidget {
  const BoutonIconeCamera({
    super.key,
    required this.icone,
    required this.libelle,
    required this.onPresse,
    this.enAccent = false,
  });

  final IconData icone;

  /// Lu par les lecteurs d'écran et affiché en info-bulle.
  final String libelle;
  final VoidCallback onPresse;

  /// L'icône en accent : le réglage est forcé (flash activé).
  final bool enAccent;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Tooltip(
      message: libelle,
      child: Semantics(
        button: true,
        label: libelle,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: SizedBox.square(
            dimension: TablTokens.tailleRond,
            child: Icon(
              icone,
              size: 26,
              color: enAccent ? c.accentTexte : c.texte,
              shadows: TablSurPhoto.ombreTexte,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sous le viseur, au centre : l'objectif, comme l'appareil photo de
/// l'iPhone (« 0,5 » et « 1× »). Les libellés arrivent prêts ; [choisi]
/// est le rang de celui qui filme. On touche un objectif, ou on glisse de
/// l'un à l'autre : la bulle de verre de la barre suit le doigt
/// ([TablBulleLoupe]) et l'objectif lâché est choisi (2026-12-07).
class SelecteurObjectifCamera extends StatefulWidget {
  const SelecteurObjectifCamera({
    super.key,
    required this.libelles,
    required this.libellesLecteur,
    required this.choisi,
    required this.onChoisir,
  });

  final List<String> libelles;

  /// Pour les lecteurs d'écran (« Grand angle », « Objectif principal »).
  final List<String> libellesLecteur;
  final int choisi;
  final ValueChanged<int> onChoisir;

  @override
  State<SelecteurObjectifCamera> createState() =>
      _SelecteurObjectifCameraState();
}

class _SelecteurObjectifCameraState extends State<SelecteurObjectifCamera>
    with SingleTickerProviderStateMixin {
  static const double _case = 36;
  static const double _marge = 4;
  static const double _ecart = 2;

  /// La bulle déborde un peu de la capsule, comme sur la barre.
  static const double _bulle = _case + 2 * _marge + 6;

  late final _apparition = AnimationController(
    vsync: this,
    duration: TablStyleBarre.dureeBulle,
  );

  /// D'où la bulle part (l'objectif choisi), et le doigt.
  double _ancre = 0;
  double _doigt = 0;
  int? _survole;
  bool _tient = false;

  bool get _sansMouvement => MediaQuery.disableAnimationsOf(context);

  double _centre(int i) =>
      _marge + i * (_case + 2 * _ecart) + _ecart + _case / 2;

  int _sous(double x) {
    var plusPres = 0;
    for (var i = 1; i < widget.libelles.length; i++) {
      if ((x - _centre(i)).abs() < (x - _centre(plusPres)).abs()) {
        plusPres = i;
      }
    }
    return plusPres;
  }

  void _poser(Offset local) {
    _tient = true;
    _ancre = _centre(widget.choisi);
    _suivre(local);
    if (_sansMouvement) {
      _apparition.value = 1;
    } else {
      _apparition.forward();
    }
  }

  void _suivre(Offset local) {
    if (!_tient) return;
    setState(() {
      _doigt = local.dx.clamp(_centre(0), _centre(widget.libelles.length - 1));
    });
    final sous = _sous(_doigt);
    if (sous != _survole) {
      _survole = sous;
      HapticFeedback.selectionClick();
    }
  }

  void _lacher() {
    if (!_tient) return;
    final choisi = _sous(_doigt);
    _ancre = _centre(choisi);
    _rentrer();
    if (choisi != widget.choisi) widget.onChoisir(choisi);
  }

  void _rentrer() {
    _tient = false;
    _survole = null;
    if (_sansMouvement) {
      _apparition.value = 0;
    } else {
      _apparition.reverse();
    }
  }

  @override
  void dispose() {
    _apparition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return GestureDetector(
      onHorizontalDragStart: (d) => _poser(d.localPosition),
      onHorizontalDragUpdate: (d) => _suivre(d.localPosition),
      onHorizontalDragEnd: (_) => _lacher(),
      onHorizontalDragCancel: _rentrer,
      onLongPressStart: (d) => _poser(d.localPosition),
      onLongPressMoveUpdate: (d) => _suivre(d.localPosition),
      onLongPressEnd: (_) => _lacher(),
      onLongPressCancel: _rentrer,
      child: AnimatedBuilder(
        animation: _apparition,
        builder: (context, _) {
          final b = _apparition.value;
          // Une seule bulle : celle de verre efface le rond de l'objectif
          // choisi tant qu'elle est là.
          final rond = 1 - b;
          final x = lerpDouble(_ancre, _doigt, Curves.easeOut.transform(b))!;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: TablSurPhoto.ivoire08,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_marge),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < widget.libelles.length; i++)
                        _objectif(c, i, rond),
                    ],
                  ),
                ),
              ),
              if (b > 0)
                Positioned(
                  left: x - _bulle / 2,
                  top: (_case + 2 * _marge - _bulle) / 2,
                  width: _bulle,
                  height: _bulle,
                  child: TablBulleLoupe(
                    apparition: b,
                    matiere: TablStyleBarre.bulleDeNuit,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _objectif(TablCouleurs c, int i, double rond) {
    final choisi = i == widget.choisi;
    return Semantics(
      button: true,
      selected: choisi,
      label: widget.libellesLecteur[i],
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => widget.onChoisir(i),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _ecart),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: _case,
            height: _case,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: choisi
                  ? TablSurPhoto.ivoire18.withValues(
                      alpha: TablSurPhoto.ivoire18.a * rond,
                    )
                  : Colors.transparent,
            ),
            child: Text(
              widget.libelles[i],
              maxLines: 1,
              style: TablTokens.policeCreation.copyWith(
                fontSize: choisi ? 13 : 12,
                color: choisi ? c.accentTexte : c.texte,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sous le viseur, un rond discret sur le noir, pas sur la photo : à
/// droite, retourner la caméra (selfie), comme sur Instagram ; à gauche,
/// vos photos, en symétrie (2026-12-07).
class BoutonRondCamera extends StatelessWidget {
  const BoutonRondCamera({
    super.key,
    required this.icone,
    required this.libelle,
    required this.onPresse,
  });

  final IconData icone;

  /// Lu par les lecteurs d'écran et affiché en info-bulle.
  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Tooltip(
      message: libelle,
      child: Semantics(
        button: true,
        label: libelle,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: TablTokens.tailleRond,
            height: TablTokens.tailleRond,
            decoration: const BoxDecoration(
              color: TablSurPhoto.ivoire12,
              shape: BoxShape.circle,
            ),
            child: Icon(icone, size: 23, color: c.texte),
          ),
        ),
      ),
    );
  }
}

/// Le bouton clair de la caméra : « OK » de la visionneuse.
class BoutonClairCamera extends StatelessWidget {
  const BoutonClairCamera({
    super.key,
    required this.libelle,
    required this.onPresse,
  });

  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) => _pilule(TablCouleurs.nuit);

  Widget _pilule(TablCouleurs c) {
    return Material(
      color: c.texte,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onPresse,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: 44,
            child: Center(
              widthFactor: 1,
              child: Text(
                libelle,
                maxLines: 1,
                style: TablTokens.policeCreation.copyWith(
                  color: c.fond,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ce qui apparaît un instant au-dessus de la pile après chaque photo :
/// « 3 photos gardées ».
class CompteurPhotosCamera extends StatelessWidget {
  const CompteurPhotosCamera({
    super.key,
    required this.nombre,
    required this.libelle,
    required this.visible,
  });

  final int nombre;
  final String libelle;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.3),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutBack,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 220),
          child: VerreCamera(
            arrondi: 15,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: 30,
              child: Center(
                widthFactor: 1,
                child: Text(
                  '$nombre $libelle',
                  maxLines: 1,
                  style: TablTokens.policeCreation.copyWith(
                    fontSize: 13.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Au centre du viseur, quand il n'y a pas d'image à montrer : caméra
/// refusée ou absente.
class MessageViseurCamera extends StatelessWidget {
  const MessageViseurCamera({
    super.key,
    required this.titre,
    required this.detail,
    this.action,
  });

  final String titre;
  final String detail;

  /// Un bouton sous le message (« Ouvrir les Réglages ») ; `null` : aucun.
  final ({String libelle, VoidCallback onPresse})? action;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.no_photography_outlined, size: 34, color: c.texteDetail),
          const SizedBox(height: 12),
          Text(
            titre,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: c.texte,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: c.texteDetail,
              fontSize: 13.5,
              height: 1.35,
            ),
          ),
          if (action case final action?) ...[
            const SizedBox(height: 14),
            // Sur le viseur, toujours la nuit.
            Theme(
              data: TablTheme.nuit(),
              child: TablPetitBouton(
                libelle: action.libelle,
                onPresse: action.onPresse,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
