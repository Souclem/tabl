import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';
import 'ouvrir_profil.dart';

/// Une expérience à afficher dans le viewer — métadonnées déjà connues
/// (issues du Feed ou de la sheet "À table maintenant"), les Instants
/// eux-mêmes sont chargés à la demande (règle 40 : pas tout précharger
/// d'un coup).
class ContexteInstant {
  const ContexteInstant({
    required this.experienceId,
    required this.auteurPseudo,
    required this.restaurantNom,
    required this.ville,
    this.auteurId,
  });

  final String experienceId;
  final String auteurPseudo;

  /// Son compte : son pseudo touché ouvre son profil.
  final String? auteurId;
  final String restaurantNom;
  final String ville;
}

/// Viewer plein écran des Instants (megaprompt Bloc 2, règle 15-19,
/// 61-64) : propriétaire Tabl., une seule instance active, jamais de
/// chaîne infinie automatique — après la dernière expérience de
/// [contextes], on ferme ou on propose "Ensuite" volontairement.
class EcranViewerInstants extends StatefulWidget {
  const EcranViewerInstants({
    super.key,
    required this.instantService,
    required this.contextes,
    required this.indexInitial,
    required this.onVoirExperience,
  });

  final InstantService instantService;
  final List<ContexteInstant> contextes;
  final int indexInitial;
  final ValueChanged<String> onVoirExperience;

  @override
  State<EcranViewerInstants> createState() => _EcranViewerInstantsState();
}

enum _Mode { chargement, media, ensuite, indisponible }

class _EcranViewerInstantsState extends State<EcranViewerInstants> {
  late int _indexContexte = widget.indexInitial;
  int _indexMedia = 0;
  _Mode _mode = _Mode.chargement;

  final Map<int, List<InstantAffichable>> _cache = {};
  VideoPlayerController? _controleurVideo;
  Timer? _minuteurVu;

  ContexteInstant get _contexte => widget.contextes[_indexContexte];
  List<InstantAffichable>? get _instants => _cache[_indexContexte];

  @override
  void initState() {
    super.initState();
    _chargerContexte();
  }

  @override
  void dispose() {
    _minuteurVu?.cancel();
    _controleurVideo?.dispose();
    super.dispose();
  }

  Future<void> _chargerContexte() async {
    setState(() => _mode = _Mode.chargement);
    try {
      final instants = await widget.instantService.instantsDe(
        _contexte.experienceId,
      );
      if (!mounted) return;
      if (instants.isEmpty) {
        setState(() => _mode = _Mode.indisponible);
        return;
      }
      setState(() {
        _cache[_indexContexte] = instants;
        _indexMedia = 0;
        _mode = _Mode.media;
      });
      _apresChangementMedia();
    } catch (_) {
      if (!mounted) return;
      setState(() => _mode = _Mode.indisponible);
    }
  }

  /// Règle 9 : marquer vu seulement quand le média a réellement été
  /// présenté un temps suffisant — jamais au simple affichage.
  void _apresChangementMedia() {
    _minuteurVu?.cancel();
    _controleurVideo?.dispose();
    _controleurVideo = null;

    final instant = _instants?[_indexMedia];
    if (instant == null) return;

    if (instant.type == TypeMediaInstant.video) {
      final controleur =
          VideoPlayerController.networkUrl(Uri.parse(instant.mediaUrl))
            ..initialize().then((_) {
              if (!mounted) return;
              setState(() {});
              _controleurVideo?.setLooping(true);
              _controleurVideo?.play();
            });
      _controleurVideo = controleur;
    }

    _minuteurVu = Timer(const Duration(milliseconds: 1200), () {
      widget.instantService.marquerVu(instant.id);
    });

    // La photo suivante se charge pendant qu'on regarde celle-ci : elle
    // est là au toucher (elle arrivait sur du noir).
    final suivant = _instants?.elementAtOrNull(_indexMedia + 1);
    if (suivant != null && suivant.type == TypeMediaInstant.photo) {
      unawaited(
        TablImageReseau.precharger(
          context,
          suivant.mediaUrl,
          MediaQuery.sizeOf(context),
        ),
      );
    }
  }

  void _media(int delta) {
    final instants = _instants;
    if (instants == null) return;
    final nouvel = _indexMedia + delta;
    if (nouvel < 0) return;
    if (nouvel >= instants.length) {
      _passerAEnsuite();
      return;
    }
    setState(() => _indexMedia = nouvel);
    _apresChangementMedia();
  }

  void _passerAEnsuite() {
    _minuteurVu?.cancel();
    if (_indexContexte + 1 < widget.contextes.length) {
      setState(() => _mode = _Mode.ensuite);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _continuerEnsuite() {
    setState(() => _indexContexte += 1);
    _chargerContexte();
  }

  Future<void> _supprimer(String instantId) async {
    final confirme = await TablFeuilleMenu.ouvrir<bool>(
      context,
      options: [
        OptionFeuilleMenu(
          valeur: true,
          icone: Icons.delete_outline_rounded,
          libelle: tr.supprimerCetInstant,
          destructive: true,
        ),
        OptionFeuilleMenu(
          valeur: false,
          icone: Icons.close_rounded,
          libelle: tr.annulerCancel,
        ),
      ],
    );
    if (confirme != true) return;

    try {
      await widget.instantService.supprimer(instantId);
    } catch (e) {
      // Il reste là, et on le dit (l'échec passait sans un mot).
      debugPrint('EcranViewerInstants: supprimer : $e');
      if (mounted) afficherErreur(context);
      return;
    }
    HapticFeedback.lightImpact();
    if (!mounted) return;

    final restants = [..._instants!]..removeWhere((i) => i.id == instantId);
    if (restants.isEmpty) {
      _passerAEnsuite();
      return;
    }
    setState(() {
      _cache[_indexContexte] = restants;
      if (_indexMedia >= restants.length) _indexMedia = restants.length - 1;
    });
    _apresChangementMedia();
  }

  void _onPanEnd(DragEndDetails details) {
    final v = details.velocity.pixelsPerSecond;
    if (v.dy.abs() > v.dx.abs() && v.dy > 300) {
      Navigator.of(context).pop();
      return;
    }
    if (v.dx < -300) _media(1);
    if (v.dx > 300) _media(-1);
  }

  void _onTapUp(TapUpDetails details, double largeur) {
    if (details.localPosition.dx < largeur / 2) {
      _media(-1);
    } else {
      _media(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Une visionneuse : la nuit, sur fond noir.
    return TablNuit(
      ecranEntier: true,
      child: Scaffold(
        backgroundColor: TablSurPhoto.fondVisionneuse,
        body: switch (_mode) {
          _Mode.chargement => Center(child: TablChargementLune()),
          _Mode.indisponible => _Indisponible(
            onFermer: () => Navigator.of(context).pop(),
          ),
          _Mode.ensuite => TablTransitionEnsuite(
            auteurPseudo: widget.contextes[_indexContexte + 1].auteurPseudo,
            restaurantNom: widget.contextes[_indexContexte + 1].restaurantNom,
            nombreInstants: 1,
            onContinuer: _continuerEnsuite,
            onFermer: () => Navigator.of(context).pop(),
          ),
          _Mode.media => _vueMedia(),
        },
      ),
    );
  }

  Widget _vueMedia() {
    final instants = _instants!;
    final instant = instants[_indexMedia];
    return LayoutBuilder(
      builder: (context, contraintes) {
        return GestureDetector(
          onTapUp: (d) => _onTapUp(d, contraintes.maxWidth),
          onPanEnd: _onPanEnd,
          behavior: HitTestBehavior.opaque,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: TablSurPhoto.fondVisionneuse),
              if (instant.type == TypeMediaInstant.photo)
                TablZoomPhoto(child: TablImageReseau(instant.mediaUrl))
              else if (_controleurVideo?.value.isInitialized ?? false)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controleurVideo!.value.size.width,
                    height: _controleurVideo!.value.size.height,
                    child: VideoPlayer(_controleurVideo!),
                  ),
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: TablEnteteViewerInstant(
                  auteurPseudo: _contexte.auteurPseudo,
                  onPresseAuteur: switch (_contexte.auteurId) {
                    final id? => () => ouvrirProfilDePersonne(
                      context,
                      id: id,
                      pseudo: _contexte.auteurPseudo,
                    ),
                    null => null,
                  },
                  sousLigne: tr.restaurantNomMaintenant(
                    _contexte.restaurantNom,
                  ),
                  position: _indexMedia + 1,
                  total: instants.length,
                  onFermer: () => Navigator.of(context).pop(),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: TablPiedViewerInstant(
                  restaurantNom: _contexte.restaurantNom,
                  ville: _contexte.ville,
                  onVoirExperience: () =>
                      widget.onVoirExperience(_contexte.experienceId),
                ),
              ),
              if (instant.estMoi)
                Positioned(
                  top: TablTokens.espaceXl,
                  right: TablTokens.espaceS,
                  child: Semantics(
                    label: tr.optionsDeLInstant,
                    child: IconButton(
                      onPressed: () => _supprimer(instant.id),
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        color: TablSurPhoto.ivoire,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Indisponible extends StatelessWidget {
  const _Indisponible({required this.onFermer});

  final VoidCallback onFermer;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr.cetteExperienceNEstPlus,
            style: c.corps.copyWith(color: c.texteDoux),
          ),
          const SizedBox(height: TablTokens.espaceM),
          TextButton(
            onPressed: onFermer,
            style: TextButton.styleFrom(foregroundColor: c.texte),
            child: Text(tr.fermer),
          ),
        ],
      ),
    );
  }
}
