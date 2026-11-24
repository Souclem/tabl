import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

/// La création d'un moment, en un seul écran : la caméra, et sous elle la
/// finalisation. « Continuer » la fait monter par-dessus la caméra ;
/// l'appareil photo de la finalisation, ou sa poignée tirée vers le bas,
/// la fait redescendre vers la caméra, sur le même brouillon. Aucune page
/// ne s'ouvre ni ne se ferme entre les deux.
///
/// La caméra ne s'allume que tant qu'on la voit : cachée sous la
/// finalisation, elle s'éteint, et se rallume en redescendant.
///
/// Les deux étapes sont construites par l'appelant ([camera],
/// [finalisation]), qui leur donne leurs services ; cet écran ne fait que
/// passer de l'une à l'autre et dire où l'on en est ([surEtape]).
class EcranCreation extends StatefulWidget {
  const EcranCreation({
    super.key,
    required this.brouillons,
    required this.camera,
    required this.finalisation,
    required this.surEtape,
    this.brouillon,
    this.commencerParFinalisation = false,
  }) : assert(
         !commencerParFinalisation || brouillon != null,
         'La finalisation demande un brouillon.',
       );

  final BrouillonsLocaux brouillons;

  /// La caméra, sur [brouillon] (`null` : un nouveau moment). Elle appelle
  /// `surBrouillon` à la création du brouillon, `surContinuer` sur
  /// « Continuer ».
  final Widget Function({
    Brouillon? brouillon,
    required ValueChanged<Brouillon> surBrouillon,
    required ValueChanged<Brouillon> surContinuer,
  })
  camera;

  /// La finalisation de [brouillon] ; `reprendrePhotos` ramène à la caméra.
  final Widget Function({
    required Brouillon brouillon,
    required VoidCallback reprendrePhotos,
  })
  finalisation;

  /// Le brouillon en cours et l'étape où l'on est : l'app, fermée
  /// maintenant, le rouvrirait là.
  final void Function(Brouillon brouillon, EtapeCreation etape) surEtape;

  /// Le brouillon repris ; `null` : un nouveau moment.
  final Brouillon? brouillon;

  /// L'app avait été fermée pendant la finalisation : elle est déjà
  /// montée.
  final bool commencerParFinalisation;

  @override
  State<EcranCreation> createState() => _EcranCreationState();
}

class _EcranCreationState extends State<EcranCreation>
    with SingleTickerProviderStateMixin {
  late final _montee = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    reverseDuration: const Duration(milliseconds: 380),
    value: widget.commencerParFinalisation ? 1 : 0,
  )..addStatusListener((_) => setState(() {}));

  late Brouillon? _brouillon = widget.brouillon;

  /// Change à chaque montée : la finalisation repart du brouillon tel
  /// qu'il est sur le téléphone (des photos ont pu être ajoutées).
  var _versionFinalisation = 0;

  /// Sous ce seuil de la montée (en la tirant vers le bas), lâcher la
  /// finalisation la fait redescendre.
  static const _seuilDescente = 0.72;

  /// Tant qu'on la voit, même un peu.
  bool get _cameraMontee => _montee.status != AnimationStatus.completed;
  bool get _finalisationMontee =>
      _brouillon != null && _montee.status != AnimationStatus.dismissed;

  @override
  void dispose() {
    _montee.dispose();
    super.dispose();
  }

  Future<void> _continuer(Brouillon brouillon) async {
    // La première fois, la caméra a le brouillon à jour ; au retour de la
    // finalisation, il faut relire ce qu'elle y a écrit.
    final aJour = _versionFinalisation == 0
        ? brouillon
        : await _relire(brouillon);
    if (!mounted) return;
    setState(() {
      _brouillon = aJour;
      _versionFinalisation++;
    });
    widget.surEtape(aJour, EtapeCreation.finalisation);
    unawaited(_montee.animateTo(1, curve: Curves.easeOutCubic));
  }

  void _reprendrePhotos() {
    final b = _brouillon;
    if (b != null) widget.surEtape(b, EtapeCreation.camera);
    unawaited(_montee.animateBack(0, curve: Curves.easeInOutCubic));
  }

  /// Ce que la finalisation y a écrit (le lieu, le mot…) : la caméra ne
  /// garde que ses photos.
  Future<Brouillon> _relire(Brouillon brouillon) async {
    try {
      return await widget.brouillons.charger(brouillon.id) ?? brouillon;
    } catch (e) {
      debugPrint('EcranCreation: brouillon : $e');
      return brouillon;
    }
  }

  // --- La poignée ----------------------------------------------------------

  void _tirer(DragUpdateDetails details) {
    final hauteur = MediaQuery.sizeOf(context).height;
    _montee.value -= details.primaryDelta! / hauteur;
  }

  void _lacher(DragEndDetails details) {
    final vitesse = details.primaryVelocity ?? 0;
    if (vitesse > 700 || _montee.value < _seuilDescente) {
      _reprendrePhotos();
    } else {
      unawaited(_montee.animateTo(1, curve: Curves.easeOutCubic));
    }
  }

  @override
  Widget build(BuildContext context) {
    final brouillon = _brouillon;
    return ColoredBox(
      color: TablSurPhoto.fondVisionneuse,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_cameraMontee)
            widget.camera(
              brouillon: brouillon,
              surBrouillon: (b) {
                _brouillon = b;
                widget.surEtape(b, EtapeCreation.camera);
              },
              surContinuer: _continuer,
            ),
          if (_finalisationMontee && brouillon != null)
            AnimatedBuilder(
              animation: _montee,
              builder: (context, enfant) {
                final t = _montee.value;
                final hauteur = MediaQuery.sizeOf(context).height;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // La caméra s'assombrit à mesure que la finalisation
                    // la recouvre.
                    IgnorePointer(
                      child: ColoredBox(
                        color: TablSurPhoto.encre.withValues(alpha: 0.55 * t),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, (1 - t) * hauteur),
                      child: ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28 * (1 - t)),
                        ),
                        child: enfant,
                      ),
                    ),
                  ],
                );
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  KeyedSubtree(
                    key: ValueKey(_versionFinalisation),
                    child: widget.finalisation(
                      brouillon: brouillon,
                      reprendrePhotos: _reprendrePhotos,
                    ),
                  ),
                  _Poignee(onTirer: _tirer, onLacher: _lacher),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// En haut de la finalisation, au milieu : la tirer vers le bas ramène à
/// la caméra.
class _Poignee extends StatelessWidget {
  const _Poignee({required this.onTirer, required this.onLacher});

  final GestureDragUpdateCallback onTirer;
  final GestureDragEndCallback onLacher;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.paddingOf(context).top - 4,
      left: 0,
      right: 0,
      child: Center(
        child: Semantics(
          label: 'Revenir à la caméra',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: onTirer,
            onVerticalDragEnd: onLacher,
            child: SizedBox(
              width: 96,
              height: 22,
              child: Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: TablSurPhoto.ivoire50,
                    borderRadius: BorderRadius.circular(2),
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
