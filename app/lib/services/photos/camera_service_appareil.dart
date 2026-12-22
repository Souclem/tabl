import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

import 'camera.dart';

/// La caméra du téléphone, via le paquet `camera`. Sans micro
/// (`enableAudio: false`) : l'app ne filme pas et ne demande pas le micro.
///
/// Le grand angle : sur iPhone, l'ultra grand angle est une caméra à part ;
/// sur Android, c'est l'objectif principal dézoomé, quand son zoom descend
/// sous 1.
class CameraServiceAppareil extends CameraDeBase {
  CameraController? _controleur;
  List<CameraDescription> _cameras = const [];

  /// Le zoom le plus faible de l'objectif principal (sous 1 : un grand
  /// angle sans caméra à part).
  double _zoomMinPrincipal = 1;

  CameraDescription? get _principale {
    final arriere = [
      for (final c in _cameras)
        if (c.lensDirection == CameraLensDirection.back) c,
    ];
    if (arriere.isEmpty) return _cameras.firstOrNull;
    return arriere.firstWhere(
      (c) => c.lensType == CameraLensType.wide,
      orElse: () => arriere.first,
    );
  }

  CameraDescription? get _ultraGrandAngle => _cameras
      .where(
        (c) =>
            c.lensDirection == CameraLensDirection.back &&
            c.lensType == CameraLensType.ultraWide,
      )
      .firstOrNull;

  CameraDescription? get _devant => _cameras
      .where((c) => c.lensDirection == CameraLensDirection.front)
      .firstOrNull;

  @override
  Set<ObjectifCamera> get objectifs {
    final principale = _principale;
    final devant = _devant;
    return {
      if (principale != null) ObjectifCamera.principal,
      if (_ultraGrandAngle != null || _zoomMinPrincipal < 1)
        ObjectifCamera.grandAngle,
      if (devant != null && devant != principale) ObjectifCamera.selfie,
    };
  }

  @override
  Future<EtatCamera> ouvrirMateriel(
    ModeFlash flash,
    ObjectifCamera objectif,
  ) async {
    try {
      _cameras = await availableCameras();
      final principale = _principale;
      if (principale == null) return EtatCamera.indisponible;
      final ultra = _ultraGrandAngle;
      final choisie = switch (objectif) {
        ObjectifCamera.principal => principale,
        ObjectifCamera.grandAngle => ultra ?? principale,
        ObjectifCamera.selfie => _devant ?? principale,
      };
      final controleur = CameraController(
        choisie,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _controleur = controleur;
      await controleur.initialize();
      if (choisie == principale) {
        _zoomMinPrincipal = await _zoomMin(controleur);
        if (objectif == ObjectifCamera.grandAngle && ultra == null) {
          await controleur.setZoomLevel(_zoomMinPrincipal);
        }
      }
      await _flashSansEchec(controleur, flash);
      return EtatCamera.prete;
    } on CameraException catch (e) {
      await fermerMateriel();
      return _refus.contains(e.code)
          ? EtatCamera.refusee
          : EtatCamera.indisponible;
    }
  }

  @override
  Future<void> fermerMateriel() async {
    final controleur = _controleur;
    _controleur = null;
    await controleur?.dispose();
  }

  @override
  Future<void> appliquerFlash(ModeFlash mode) async {
    final controleur = _controleur;
    if (controleur != null) await _flashSansEchec(controleur, mode);
  }

  @override
  Future<PhotoPrise?> declencherMateriel() async {
    final controleur = _controleur;
    if (controleur == null ||
        !controleur.value.isInitialized ||
        controleur.value.isTakingPicture) {
      return null;
    }
    final fichier = await controleur.takePicture();
    return (octets: await fichier.readAsBytes(), priseLe: DateTime.now());
  }

  @override
  Widget apercu() {
    final controleur = _controleur;
    if (etat.value != EtatCamera.prete ||
        controleur == null ||
        !controleur.value.isInitialized) {
      return const SizedBox.shrink();
    }
    // Le viseur couvre toute sa place, comme la photo qu'il annonce
    // (`previewSize` est donné couché : on le redresse).
    final taille = controleur.value.previewSize;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: taille?.height ?? 1080,
          height: taille?.width ?? 1920,
          child: CameraPreview(controleur),
        ),
      ),
    );
  }

  /// Le zoom le plus faible de [c] ; 1 s'il ne peut pas être lu.
  Future<double> _zoomMin(CameraController c) async {
    try {
      return await c.getMinZoomLevel();
    } on CameraException {
      return 1;
    }
  }

  // Une caméra sans flash (ou un flash indisponible) ne doit pas
  // empêcher de prendre la photo.
  Future<void> _flashSansEchec(CameraController c, ModeFlash mode) async {
    try {
      await c.setFlashMode(switch (mode) {
        ModeFlash.auto => FlashMode.auto,
        ModeFlash.active => FlashMode.always,
        ModeFlash.desactive => FlashMode.off,
      });
    } on CameraException {
      // Pas de flash sur cette caméra.
    }
  }

  static const _refus = {
    'CameraAccessDenied',
    'CameraAccessDeniedWithoutPrompt',
    'CameraAccessRestricted',
  };
}
