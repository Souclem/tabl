import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'creation_moment.dart';
import 'premiers_pas.dart';

import '../l10n/textes.dart';

/// La caméra de la création d'un moment : plein écran, toujours sombre
/// (quelle que soit l'apparence de l'app). Elle travaille sur un seul
/// brouillon — [brouillon], choisi dans « Brouillons », ou un nouveau —
/// et chaque photo prise ou importée s'y ajoute à la suite, dès qu'elle est
/// prise ; fermer l'écran ne perd rien.
///
/// Toucher la pile déploie l'éventail des photos, dans l'ordre de
/// publication : agrandir une photo, la retirer (×, ou en la glissant vers
/// la corbeille), ou la déplacer (appui long, puis la glisser à sa nouvelle
/// place). Une photo retirée reste 30 jours dans la corbeille du téléphone ;
/// « Annuler » la remet aussitôt.
///
/// La création tient sur ce seul écran : la finalisation y pose ses
/// [pieces] (la flèche de retour, qui peut voir, le lieu, le rail, les emojis et
/// « Publier »), sur le viseur. Voir [EcranFinalisation.camera].
class EcranCamera extends StatefulWidget {
  const EcranCamera({
    super.key,
    required this.camera,
    required this.brouillons,
    required this.pieces,
    this.brouillon,
    this.surBrouillon,
    this.positionService,
    this.choisirPhotos = photosDuTelephone,
    this.maintenant,
  });

  /// La vraie caméra en production, [FausseCamera] dans les tests.
  final CameraService camera;
  final BrouillonsLocaux brouillons;

  /// Le brouillon repris ; `null` : un nouveau moment, créé à la première
  /// photo.
  final Brouillon? brouillon;

  /// Le brouillon en cours a été créé (à la première photo d'un nouveau
  /// moment) : le parcours le retient comme ouvert.
  final ValueChanged<Brouillon>? surBrouillon;

  /// Ce que la finalisation pose sur la caméra.
  final PiecesCamera pieces;

  /// Pour dater et situer les photos prises ; sans lui, elles n'ont pas de
  /// position.
  final PositionService? positionService;

  /// Ouvre la photothèque ; déjà réduites, les photos gardent leur date et
  /// leur position.
  final ChoisirPhotos choisirPhotos;

  final DateTime Function()? maintenant;

  @override
  State<EcranCamera> createState() => _EcranCameraState();
}

/// Ce que la finalisation pose sur la caméra, quand les deux ne font qu'un
/// écran.
typedef PiecesCamera = ({
  /// En haut à gauche : la flèche de retour.
  Widget enHautAGauche,

  /// En haut à droite, après le flash : qui peut voir (un `Flexible`, pour
  /// se réduire si la place manque).
  Widget enHautADroite,

  /// Sur le viseur, sous les commandes de la caméra : le lieu, le rail, les
  /// emojis. Posé sur tout l'écran ; ses vides laissent passer le doigt.
  Widget dessus,

  /// À droite du déclencheur : « Publier ». [photos] : combien le moment en
  /// a ; [terminer] attend que les photos en cours soient rangées et rend
  /// le brouillon.
  Widget Function(int photos, Future<Brouillon?> Function() terminer)
  boutonPrincipal,
});

/// Où se posent les pièces de la caméra. [viseur] : l'image, arrondie, du
/// haut de l'écran jusqu'à la bande noire du dessous (le grand angle, le
/// selfie), comme sur Instagram ; [haut] : le haut de la rangée « Plus
/// tard » ; [centreBas] : le centre de la rangée du déclencheur, depuis le
/// bas de l'écran — ce qui est posé sur la caméra se range au-dessus.
typedef DispositionCamera = ({Rect viseur, double haut, double centreBas});

/// La forme des photos prises (1080 × 1920, debout) : celle du viseur.
const _rapportViseur = 16 / 9;

/// La bande noire sous le viseur, au moins.
const _bandeMin = 60.0;

/// L'arrondi du viseur.
const _arrondiViseur = TablTokens.arrondiL;

/// La rangée de la flèche de retour, du flash, qui peut voir : sa hauteur.
const hauteurHautCamera = 44.0;

DispositionCamera dispositionCamera(Size ecran, EdgeInsets marges) {
  final place = ecran.height - marges.top - marges.bottom - _bandeMin;
  final hauteur = math.max(0.0, math.min(ecran.width * _rapportViseur, place));
  final viseur = Rect.fromLTWH(0, marges.top, ecran.width, hauteur);
  return (
    viseur: viseur,
    // Assez bas pour s'éloigner de l'arrondi.
    haut: viseur.top + 10,
    // Le déclencheur dans l'image, au-dessus de son bord.
    centreBas: ecran.height - viseur.bottom + 60,
  );
}

/// Une photo prise : visible dans la pile dès qu'elle a atterri, « mouillée »
/// tant qu'elle n'est pas enregistrée.
class _PhotoEnAttente {
  _PhotoEnAttente(this.octets);

  final Uint8List octets;

  /// Connu une fois la photo enregistrée dans le brouillon.
  String? photoId;

  /// Elle s'envole encore du viseur vers la pile.
  var enVol = true;

  bool get terminee => photoId != null && !enVol;
}

class _EcranCameraState extends State<EcranCamera>
    with SingleTickerProviderStateMixin, PremiersPasDeLEcran<EcranCamera> {
  @override
  EcranGuide get ecranGuide => EcranGuide.camera;

  /// Les bulles attendent la caméra prête (après la question d'iOS).
  @override
  SituationGuide? get situationGuide =>
      widget.camera.etat.value == EtatCamera.prete
      ? const SituationGuide()
      : null;

  late final SessionCamera _session = SessionCamera(
    widget.brouillons,
    actif: widget.brouillon,
    positionService: widget.positionService,
    maintenant: widget.maintenant,
  );
  late final AnimationController _eclair = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 80),
    value: 1,
  );

  final _enAttente = <_PhotoEnAttente>[];
  Timer? _delaiCompteur;
  var _compteurVisible = false;
  var _importEnCours = false;
  var _eventailOuvert = false;
  var _indiceEventailVu = false;
  int? _visionneuse;
  late ModeFlash _flash = widget.camera.flash;

  @override
  void initState() {
    super.initState();
    _brouillonSignale = widget.brouillon?.id;
    widget.camera.etat.addListener(essayerPremiersPas);
    unawaited(widget.camera.demarrer());
    unawaited(_session.actualiserPosition());
  }

  @override
  void dispose() {
    widget.camera.etat.removeListener(essayerPremiersPas);
    _delaiCompteur?.cancel();
    _eclair.dispose();
    unawaited(widget.camera.fermer());
    super.dispose();
  }

  Future<void> _declencher() async {
    HapticFeedback.lightImpact();
    _eclair.forward(from: 0);
    final photo = await widget.camera.prendrePhoto();
    if (photo == null || !mounted) return;
    final attente = _PhotoEnAttente(photo.octets);
    if (MediaQuery.disableAnimationsOf(context)) attente.enVol = false;
    setState(() => _enAttente.add(attente));
    if (!attente.enVol) _afficherCompteur();
    try {
      final brouillon = await _session.ajouter(
        octets: photo.octets,
        priseLe: photo.priseLe,
      );
      attente.photoId = brouillon.photos.last.id;
      HapticFeedback.selectionClick();
      _signalerBrouillon();
    } catch (_) {
      _enAttente.remove(attente);
      if (mounted) {
        setState(() {});
        afficherErreur(context, tr.laPhotoNAPas);
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      if (attente.terminee) _enAttente.remove(attente);
    });
  }

  String? _brouillonSignale;

  /// Une première photo crée le brouillon : on le dit une fois.
  void _signalerBrouillon() {
    final actif = _session.actif;
    if (actif == null || actif.id == _brouillonSignale) return;
    _brouillonSignale = actif.id;
    widget.surBrouillon?.call(actif);
    // La première photo d'un moment : la suite (le rail, qui peut voir,
    // publier).
    premiersPasApres(DeclencheurGuide.photo);
  }

  void _volTermine(_PhotoEnAttente attente) {
    if (!mounted) return;
    setState(() {
      attente.enVol = false;
      if (attente.terminee) _enAttente.remove(attente);
    });
    _afficherCompteur();
  }

  void _afficherCompteur() {
    _delaiCompteur?.cancel();
    setState(() => _compteurVisible = true);
    _delaiCompteur = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _compteurVisible = false);
    });
  }

  Future<void> _importer(int restant) async {
    if (_importEnCours || restant <= 0) return;
    _importEnCours = true;
    try {
      final octets = await widget.choisirPhotos(restant);
      if (octets.isEmpty || !mounted) return;
      final photos = await lirePhotos(octets);
      await _session.ajouterImportees(photos);
      _signalerBrouillon();
      if (!mounted) return;
      _afficherCompteur();
    } catch (_) {
      if (mounted) {
        afficherErreur(context, tr.lesPhotosNOntPas);
      }
    } finally {
      _importEnCours = false;
    }
  }

  void _ouvrirEventail() {
    setState(() => _eventailOuvert = true);
  }

  void _fermerEventail() {
    setState(() {
      _eventailOuvert = false;
      _indiceEventailVu = true;
    });
  }

  Future<void> _importerDepuisEventail() async {
    _fermerEventail();
    await _importer(nombreMaxPhotosSouvenir);
  }

  Future<void> _retirerPhoto(String photoId) async {
    PhotoCorbeille? retiree;
    try {
      retiree = await _session.retirer(photoId);
    } catch (_) {
      retiree = null;
    }
    if (!mounted) return;
    if (retiree == null) {
      afficherErreur(context, tr.laPhotoNAPasPu);
      return;
    }
    final reste = _session.actif?.photos.isNotEmpty ?? false;
    setState(() {
      if (!reste) {
        _eventailOuvert = false;
        _visionneuse = null;
      }
    });
    final id = retiree.photo.id;
    afficherMessage(
      context,
      tr.photoSupprimee,
      action: (libelle: tr.annulerUndo, onPresse: () => _restaurerPhoto(id)),
    );
  }

  /// L'éventail rend l'ordre de [visibles] (les dernières photos) : les
  /// autres gardent leur place, devant.
  Future<void> _reordonner(List<String> visibles) async {
    final photos = _session.actif?.photos ?? const <PhotoBrouillon>[];
    final avant = [
      for (final p in photos)
        if (!visibles.contains(p.id)) p.id,
    ];
    Brouillon? range;
    try {
      range = await _session.reordonner([...avant, ...visibles]);
    } catch (_) {
      range = null;
    }
    if (!mounted) return;
    setState(() {});
    if (range == null) {
      afficherErreur(context, tr.lesPhotosNOntPasPu);
    }
  }

  Future<void> _restaurerPhoto(String photoId) async {
    Brouillon? remis;
    try {
      remis = await _session.restaurer(photoId);
    } catch (_) {
      remis = null;
    }
    if (!mounted) return;
    if (remis == null) {
      afficherErreur(context, tr.laPhotoNEstPlus);
      return;
    }
    setState(() {});
  }

  Future<void> _changerFlash() async {
    final suivant =
        ModeFlash.values[(_flash.index + 1) % ModeFlash.values.length];
    setState(() => _flash = suivant);
    await widget.camera.definirFlash(suivant);
    if (mounted) {
      afficherMessage(context, tr.flashValeur(_libelleFlash(suivant)));
    }
  }

  /// Le grand angle, l'objectif principal ou le selfie : la caméra se
  /// rouvre dessus.
  void _choisirObjectif(ObjectifCamera objectif) {
    HapticFeedback.selectionClick();
    unawaited(widget.camera.choisirObjectif(objectif));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final marges = MediaQuery.paddingOf(context);
    final actif = _session.actif;
    final enregistrees = actif?.photos ?? const <PhotoBrouillon>[];
    final enVol = {
      for (final e in _enAttente)
        if (e.enVol && e.photoId != null) e.photoId,
    };
    final nonEnregistrees = [
      for (final e in _enAttente)
        if (e.photoId == null) e,
    ];
    final photosEventail = [
      for (var i = 0; i < enregistrees.length; i++)
        VignetteEventail(
          id: enregistrees[i].id,
          image: FileImage(
            widget.brouillons.fichierPhoto(actif!.id, enregistrees[i].id),
          ),
          libelle: tr.photoValeurSurEnregistreesNombre(
            i + 1,
            enregistrees.length,
          ),
        ),
    ];
    final vignettes = [
      for (final p in enregistrees)
        if (!enVol.contains(p.id))
          VignettePile(
            image: FileImage(widget.brouillons.fichierPhoto(actif!.id, p.id)),
          ),
      for (final e in nonEnregistrees)
        if (!e.enVol)
          VignettePile(image: MemoryImage(e.octets), mouillee: true),
    ];
    final total = enregistrees.length + nonEnregistrees.length;

    return PopScope(
      canPop: !_eventailOuvert && _visionneuse == null,
      onPopInvokedWithResult: (retire, _) {
        if (retire) return;
        if (_visionneuse != null) {
          setState(() => _visionneuse = null);
        } else {
          _fermerEventail();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: TablSurPhoto.fondVisionneuse,
          body: LayoutBuilder(
            builder: (context, contrainte) {
              final taille = contrainte.biggest;
              final disposition = dispositionCamera(taille, marges);
              final viseur = disposition.viseur;
              final centreBas = disposition.centreBas;
              final arrivee = Rect.fromCenter(
                center: Offset(56, taille.height - centreBas),
                width: 52,
                height: 52,
              );
              final cote = taille.width * 0.82;
              final depart = Rect.fromCenter(
                center: Offset(
                  viseur.center.dx,
                  viseur.top + viseur.height * 0.45,
                ),
                width: cote,
                height: cote,
              );
              final enTri = _eventailOuvert || _visionneuse != null;
              return Stack(
                children: [
                  // Le viseur arrondi, son voile, l'éclair de la prise.
                  Positioned.fromRect(
                    rect: viseur,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(_arrondiViseur),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _viseur(),
                          IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    TablSurPhoto.voile.withValues(alpha: 0.35),
                                    Colors.transparent,
                                    Colors.transparent,
                                    TablSurPhoto.voile.withValues(alpha: 0.45),
                                  ],
                                  stops: const [0, 0.18, 0.72, 1],
                                ),
                              ),
                            ),
                          ),
                          IgnorePointer(
                            child: AnimatedBuilder(
                              animation: _eclair,
                              builder: (context, _) => ColoredBox(
                                color: TablCouleurs.nuit.fond.withValues(
                                  alpha: 0.15 * (1 - _eclair.value),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // L'éventail ou une photo agrandie prend la place : ce que
                  // la finalisation pose sur la caméra s'efface le temps du
                  // tri, comme la bande du dessous.
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: enTri,
                      child: AnimatedOpacity(
                        opacity: enTri ? 0 : 1,
                        duration: const Duration(milliseconds: 180),
                        child: widget.pieces.dessus,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: viseur.bottom,
                    bottom: marges.bottom,
                    child: IgnorePointer(
                      ignoring: enTri,
                      child: AnimatedOpacity(
                        opacity: enTri ? 0 : 1,
                        duration: const Duration(milliseconds: 180),
                        child: _bande(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    top: disposition.haut,
                    height: hauteurHautCamera,
                    // Le flash (pas en selfie) au milieu, comme l'appareil
                    // photo de l'iPhone ; la flèche de retour à gauche, qui peut
                    // voir à droite (il se réduit si la place manque).
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Row(
                          children: [
                            widget.pieces.enHautAGauche,
                            const SizedBox(width: 12),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [widget.pieces.enHautADroite],
                              ),
                            ),
                          ],
                        ),
                        ValueListenableBuilder<EtatCamera>(
                          valueListenable: widget.camera.etat,
                          builder: (context, _, _) =>
                              widget.camera.objectif.aUnFlash
                              ? BoutonIconeCamera(
                                  icone: switch (_flash) {
                                    ModeFlash.auto => Icons.flash_auto_rounded,
                                    ModeFlash.active => Icons.flash_on_rounded,
                                    ModeFlash.desactive =>
                                      Icons.flash_off_rounded,
                                  },
                                  libelle: tr.flashValeurVariante(
                                    _libelleFlash(_flash),
                                  ),
                                  enAccent: _flash == ModeFlash.active,
                                  onPresse: _changerFlash,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                  // Au-dessus des emojis que la finalisation pose sur la
                  // caméra (36 px, à 46 px du centre du déclencheur).
                  Positioned(
                    left: 16,
                    bottom: centreBas + 94,
                    child: CompteurPhotosCamera(
                      nombre: vignettes.length,
                      libelle: libelleCompteurPhotos(vignettes.length),
                      visible: _compteurVisible && vignettes.isNotEmpty,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: centreBas - 48,
                    height: 96,
                    child: TablCible(
                      id: 'camera-bas',
                      rayon: 40,
                      marge: 4,
                      child: Stack(
                        children: [
                          // Vos photos sont sous le viseur, face au selfie
                          // (2026-12-07) : ici, la pile seulement.
                          if (total > 0)
                            Positioned(
                              left: 20,
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: PilePhotosCamera(
                                  vignettes: vignettes,
                                  nombre: vignettes.length,
                                  libelle: tr.voirLesVignettesNombrePhotos(
                                    vignettes.length,
                                  ),
                                  onTap: actif == null ? null : _ouvrirEventail,
                                ),
                              ),
                            ),
                          Center(
                            child: ValueListenableBuilder<EtatCamera>(
                              valueListenable: widget.camera.etat,
                              builder: (context, etat, _) => DeclencheurCamera(
                                nombrePhotos: vignettes.length,
                                actif: etat == EtatCamera.prete,
                                onDeclencher: _declencher,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 16,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              // Jamais sur le déclencheur, même avec un mot
                              // plus long que « Publier » ou un grand texte.
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: math.max(
                                    0,
                                    taille.width / 2 -
                                        DeclencheurCamera.taille / 2 -
                                        16 -
                                        4,
                                  ),
                                ),
                                child: widget.pieces.boutonPrincipal(
                                  total,
                                  _session.terminer,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  for (final e in _enAttente)
                    if (e.enVol)
                      PhotoEnVol(
                        key: ObjectKey(e),
                        image: MemoryImage(e.octets),
                        depart: depart,
                        arrivee: arrivee,
                        onTermine: () => _volTermine(e),
                      ),
                  if (_eventailOuvert && photosEventail.isNotEmpty)
                    Positioned.fill(
                      child: EventailPhotosCamera(
                        vignettes: photosEventail.sublist(
                          math.max(
                            0,
                            photosEventail.length - nombreMaxEventail,
                          ),
                        ),
                        ancre: Offset(56, taille.height - centreBas),
                        bas: centreBas,
                        libelleImporter: tr.vosPhotos,
                        libelleSupprimer: tr.supprimerCettePhoto,
                        libelleCorbeille: tr.supprimer,
                        indice: _indiceEventailVu
                            ? null
                            : tr.glissezPourDeplacerPourSupprimer,
                        onOuvrir: (id) => setState(
                          () => _visionneuse = photosEventail.indexWhere(
                            (v) => v.id == id,
                          ),
                        ),
                        onSupprimer: _retirerPhoto,
                        onReordonner: _reordonner,
                        onImporter: _importerDepuisEventail,
                        onFermer: _fermerEventail,
                      ),
                    ),
                  if (_visionneuse != null && photosEventail.isNotEmpty)
                    Positioned.fill(
                      child: VisionneusePhotosCamera(
                        vignettes: photosEventail,
                        indexInitial: _visionneuse!,
                        textes: _textesVisionneuse,
                        onFermer: () => setState(() => _visionneuse = null),
                        onSupprimer: _retirerPhoto,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Sous le viseur, sur le noir : le grand angle au centre (« 0,5 »,
  /// « 1× »), retourner la caméra à droite, comme sur Instagram, et vos
  /// photos à gauche, en symétrie — elles restent quand la caméra est
  /// refusée ou absente.
  Widget _bande() {
    return ValueListenableBuilder<EtatCamera>(
      valueListenable: widget.camera.etat,
      builder: (context, etat, _) {
        final filme =
            etat != EtatCamera.refusee && etat != EtatCamera.indisponible;
        final camera = widget.camera;
        final actuel = camera.objectif;
        final selecteur = filme
            ? objectifsDuSelecteur(camera.objectifs, actuel)
            : const <ObjectifCamera>[];
        return Stack(
          children: [
            Positioned(
              left: 20,
              top: 0,
              bottom: 0,
              child: Center(
                child: BoutonRondCamera(
                  icone: Icons.photo_library_outlined,
                  libelle: tr.vosPhotos,
                  onPresse: () => _importer(nombreMaxPhotosSouvenir),
                ),
              ),
            ),
            if (selecteur.isNotEmpty)
              Center(
                child: SelecteurObjectifCamera(
                  libelles: [
                    for (final o in selecteur)
                      libelleObjectif(o, choisi: o == actuel),
                  ],
                  libellesLecteur: [
                    for (final o in selecteur)
                      o == ObjectifCamera.grandAngle
                          ? tr.grandAngle
                          : tr.objectifPrincipal,
                  ],
                  choisi: selecteur.indexOf(actuel),
                  onChoisir: (i) => _choisirObjectif(selecteur[i]),
                ),
              ),
            if (filme && camera.objectifs.contains(ObjectifCamera.selfie))
              Positioned(
                right: 20,
                top: 0,
                bottom: 0,
                child: Center(
                  child: BoutonRondCamera(
                    icone: Icons.flip_camera_ios_outlined,
                    libelle: tr.retournerLaCamera,
                    onPresse: () => _choisirObjectif(objectifRetourne(actuel)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _viseur() {
    return ColoredBox(
      color: TablSurPhoto.fondVisionneuse,
      child: ValueListenableBuilder<EtatCamera>(
        valueListenable: widget.camera.etat,
        builder: (context, etat, _) => switch (etat) {
          EtatCamera.prete => widget.camera.apercu(),
          EtatCamera.refusee => Center(
            child: MessageViseurCamera(
              titre: tr.lAccesALaCamera,
              detail: tr.autorisezLaDansLesReglages,
              action: (
                libelle: tr.ouvrirLesReglages,
                onPresse: ouvrirReglagesTelephone,
              ),
            ),
          ),
          EtatCamera.indisponible => Center(
            child: MessageViseurCamera(
              titre: tr.laCameraNEstPas,
              detail: tr.choisissezPlutotDansVosPhotos,
            ),
          ),
          EtatCamera.eteinte || EtatCamera.demarrage => const SizedBox.expand(),
        },
      ),
    );
  }
}

TextesVisionneusePhotos get _textesVisionneuse => TextesVisionneusePhotos(
  retour: tr.revenir,
  supprimer: tr.supprimerSuite,
  etat: tr.dansCeBrouillonPrivee,
  ok: tr.ok,
  titreConfirmation: tr.supprimerCettePhotoQuestion,
  detailConfirmation: tr.elleDisparaitDeCeMoment,
  confirmer: tr.supprimerLaPhoto,
  annuler: tr.annulerCancel,
);

String _libelleFlash(ModeFlash mode) => switch (mode) {
  ModeFlash.auto => tr.automatiqueMinuscule,
  ModeFlash.active => tr.active,
  ModeFlash.desactive => tr.desactive,
};
