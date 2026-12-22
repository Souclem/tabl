import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'creation_moment.dart';
import 'ecran_ajouter_souvenir.dart';
import 'ecran_camera.dart';
import 'ecran_cloche.dart';
import 'feuille_audience.dart';
import 'feuille_avec_qui.dart';
import 'feuille_emotion.dart';
import 'feuille_ou_et_quand.dart';

import '../l10n/textes.dart';

/// La finalisation d'un moment, dernière étape de la création : les photos
/// en grand, le lieu, la date et la légende en haut, à droite le rail
/// (« Ajouter un mot », « Ce qui ressort », « Avec qui »), puis comment
/// c'était — obligatoire —, qui peut voir, et le bouton principal.
///
/// Un moment en création vient d'un [brouillon] : chaque choix y est écrit
/// aussitôt, le retour n'a donc rien à sauvegarder. « Publier » écrit le
/// brouillon puis ouvre la cloche ([EcranCloche]) ; l'écran se ferme alors
/// sur le [ResultatCloche] (`null` : fermé par la flèche de retour). « Modifier »
/// dans la cloche ramène ici.
///
/// Elle tient sur un seul écran avec [camera] : la finalisation se pose
/// sur la caméra — la flèche de retour à gauche, qui peut voir en haut à
/// droite, le lieu, le rail, les emojis en petit au-dessus du déclencheur
/// et « Publier » à sa droite (voir [PiecesCamera]). Le brouillon naît
/// alors à la première photo ; ce qui est choisi avant y est écrit à ce
/// moment-là.
///
/// Avec [aModifier], exactement le même écran modifie un moment déjà
/// publié (un souvenir aussi, décision du 2026-12-07) : ses photos
/// reviennent dans la pile de la caméra (voir [PhotosEnModification]),
/// on en prend, en importe, en retire, les range comme à la création ;
/// sa date se change en la touchant. Pas de cloche : « Enregistrer » à
/// la place de « Publier ». Se ferme sur `true` une fois enregistré.
///
/// Toujours sombre, quelle que soit l'apparence de l'app.
class EcranFinalisation extends StatelessWidget {
  const EcranFinalisation({
    super.key,
    required this.souvenirService,
    required this.abonnementService,
    required this.brouillons,
    required this.camera,
    this.brouillon,
    this.lieuPropose,
    this.envois,
    this.aModifier,
    this.tableService,
    this.rechercheLieuService,
    this.positionService,
    this.nombreBrouillons = 0,
    this.onBrouillons,
    this.maintenant = DateTime.now,
  }) : assert(
         (envois != null) != (aModifier != null),
         'Les envois (un nouveau moment), ou un moment à modifier.',
       );

  final SouvenirService souvenirService;
  final AbonnementService abonnementService;

  /// Les brouillons du téléphone. En modification, les photos du moment
  /// vont dans leur rangement à part ([BrouillonsLocaux.modification]).
  final BrouillonsLocaux brouillons;

  /// Ce qui publie un brouillon (la cloche) ; `null` en modification.
  final EnvoiPublications? envois;

  /// Le moment à finaliser, tel qu'il est sur le téléphone ; `null` avec
  /// [camera] : un nouveau moment, pas encore de photo.
  final Brouillon? brouillon;

  /// Un nouveau moment commencé depuis la fiche d'un restaurant : ce
  /// restaurant, déjà choisi.
  final LieuRestaurant? lieuPropose;

  /// Le moment à modifier (l'un des siens) ; `null` : en publier un.
  final SouvenirFeed? aModifier;

  /// `null` : la feuille « Qui peut voir ? » ne propose pas de Tables.
  final TableService? tableService;

  /// `null` : ni restaurant proposé, ni recherche (saisie à la main).
  final RechercheLieuService? rechercheLieuService;

  /// `null` : pas de restaurant proposé d'après l'endroit où l'on est.
  final PositionService? positionService;

  /// La caméra, sur laquelle se pose la finalisation.
  final CameraFinalisation camera;

  /// Les autres moments en cours. Sur la caméra, tant que le nouveau
  /// moment n'a pas de photo, « Publier » laisse sa place à « Brouillons »
  /// (et leur nombre), qui appelle [onBrouillons] : « + » ouvre ainsi
  /// toujours directement la caméra.
  final int nombreBrouillons;
  final VoidCallback? onBrouillons;

  /// L'heure d'aujourd'hui, pour dire « Hier » ou « Aujourd'hui ».
  final DateTime Function() maintenant;

  @override
  Widget build(BuildContext context) =>
      TablNuit(ecranEntier: true, child: _CorpsFinalisation(parent: this));
}

/// La caméra sur laquelle se pose la finalisation : elle reçoit ses
/// [PiecesCamera] et les photos du moment — [brouillon] dans
/// [brouillons] ; `null` pour un nouveau moment, créé à la première photo,
/// et alors signalé à [surBrouillon].
typedef CameraFinalisation =
    Widget Function(
      PiecesCamera pieces,
      BrouillonsLocaux brouillons,
      Brouillon? brouillon,
      ValueChanged<Brouillon> surBrouillon,
    );

class _CorpsFinalisation extends StatefulWidget {
  const _CorpsFinalisation({required this.parent});

  final EcranFinalisation parent;

  @override
  State<_CorpsFinalisation> createState() => _CorpsFinalisationState();
}

class _CorpsFinalisationState extends State<_CorpsFinalisation>
    with PropositionLieu<_CorpsFinalisation> {
  @override
  bool get prendreLeProche => false;

  EcranFinalisation get _ecran => widget.parent;

  @override
  RechercheLieuService? get rechercheLieuService => _ecran.rechercheLieuService;

  @override
  PositionService? get positionService => _ecran.positionService;

  bool get _modification => _ecran.aModifier != null;

  /// Le brouillon tel qu'il est écrit sur le téléphone (création).
  Brouillon? _brouillon;

  /// Avant la première photo, pas encore de brouillon : la date choisie
  /// et les photos de la recette attendent ici, et y sont écrites à sa
  /// naissance ([_brouillonCree]). Elles partaient sans un mot.
  DateTime? _priseLeAvant;
  final List<Uint8List> _recettePhotosAvant = [];

  /// Le moment à modifier tel qu'il était ; `null` tant qu'il se charge.
  MomentModifiable? _initial;

  /// En modification : ses photos, dans la caméra ; `null` tant qu'elles
  /// se chargent.
  PhotosEnModification? _photos;

  /// En modification : le jour du repas et le moment de la journée.
  ({DateSouvenir date, String? moment})? _quand;

  Emotion? _emotion;
  final _mot = TextEditingController();

  /// Le plat qu'on écrit dans « Ce qui ressort ».
  final _plat = TextEditingController();

  /// Le texte de « La recette ».
  final _recette = TextEditingController();

  /// Les photos de la recette d'un moment qu'on modifie, dans l'ordre,
  /// et de quoi les montrer (celles d'un brouillon sont dans le brouillon).
  final _recetteEnModification =
      <({PhotoModifiable photo, ImageProvider image})>[];
  String? _erreurPlat;
  final Map<String, int> _etoiles = {};
  final Set<String> _amisTaguesIds = {};
  AudienceSouvenir _audience = AudienceSouvenir.toutLeMonde;
  bool _enCours = false;

  /// La rangée d'émotions, ou la ligne du lieu, « respire » : on rappelle
  /// qu'un choix manque.

  /// L'hôte coché d'office dans « Avec qui » quand on l'a choisi (« Chez
  /// Emma ») : décoché s'il cesse d'être l'hôte.
  String? _hoteTague;

  /// Les personnes que je suis : chez qui l'on peut avoir mangé. Chargées
  /// la première fois qu'on ouvre « Où et quand ».
  Future<List<ProfilPublic>>? _futurSuivis;

  late final Future<DonneesAudience> _futurAudience = chargerDonneesAudience(
    _ecran.abonnementService,
    _ecran.tableService,
  );
  DonneesAudience? _donnees;

  @override
  void initState() {
    super.initState();
    final brouillon = _ecran.brouillon;
    if (brouillon != null) {
      _appliquer(brouillon);
      if (brouillon.lieu == null) _chercherLieu();
    } else if (_modification) {
      _chargerMoment();
    } else if (_ecran.lieuPropose case final propose?) {
      lieu = propose;
      lieuChoisi = true;
    } else {
      _chercherLieu();
    }
    _futurAudience.then((donnees) {
      if (mounted) setState(() => _donnees = donnees);
    }, onError: (Object e) => debugPrint('EcranFinalisation: audience : $e'));
  }

  @override
  void dispose() {
    unawaited(
      _photos?.effacer().catchError((Object e) {
        debugPrint('EcranFinalisation: photos à modifier : $e');
      }),
    );
    _mot.dispose();
    _plat.dispose();
    _recette.dispose();
    super.dispose();
  }

  void _appliquer(Brouillon b) {
    _brouillon = b;
    lieu = b.lieu;
    lieuChoisi = b.lieu != null;
    _emotion = b.emotion;
    _mot.text = b.legende ?? '';
    _recette.text = b.recetteTexte ?? '';
    _etoiles
      ..clear()
      ..addAll(b.etoiles);
    _amisTaguesIds
      ..clear()
      ..addAll(b.avecQuiIds);
    _audience = b.audience;
  }

  Future<void> _chargerMoment() async {
    try {
      final publie = _ecran.aModifier!;
      final service = _ecran.souvenirService;
      final m = await service.momentModifiable(publie.id);
      final (photos, photosRecette) = await (
        PhotosEnModification.preparer(
          _ecran.brouillons,
          photos: m.photos ?? const [],
          telecharger: service.octetsPhoto,
          priseLe: publie.dateVisite,
        ),
        Future.wait([
          for (final p in m.recette?.photos ?? const <PhotoModifiable>[])
            switch (p) {
              PhotoPubliee(:final chemin) =>
                service
                    .octetsPhoto(chemin)
                    .then((o) => (photo: p, image: MemoryImage(o))),
              PhotoAjoutee(:final octets) => Future.value((
                photo: p,
                image: MemoryImage(octets),
              )),
            },
        ]),
      ).wait;
      if (!mounted) {
        unawaited(photos.effacer());
        return;
      }
      setState(() {
        _initial = m;
        lieu = m.lieu;
        lieuChoisi = true;
        _emotion = m.emotion;
        _mot.text = m.legende ?? '';
        _amisTaguesIds.addAll(m.amisTaguesIds);
        _audience = m.audience;
        _etoiles.addAll(m.notes ?? const {});
        _quand = m.quand;
        _photos = photos;
        _recette.text = m.recette?.texte ?? '';
        _recetteEnModification.addAll(photosRecette);
      });
      // Publié sans restaurant : les restaurants proches attendent dans
      // sa feuille (« Où était-ce ? », 2026-12-22), sans être choisis.
      if (m.lieu == null) _chercherLieu();
    } catch (e) {
      debugPrint('EcranFinalisation: moment à modifier : $e');
      if (!mounted) return;
      afficherErreur(context);
      Navigator.of(context).pop();
    }
  }

  /// Le restaurant proposé : là où les photos ont été prises, sinon là où
  /// l'on est.
  Future<void> _chercherLieu() async {
    final b = _brouillon;
    final prises = [
      for (final p in b?.photos ?? const <PhotoBrouillon>[])
        MetadonneesPhoto(
          prisLe: p.priseLe,
          latitude: p.position?.latitude,
          longitude: p.position?.longitude,
        ),
    ];
    final suggestion = precompleter(prises, maintenant: _ecran.maintenant());
    final position = suggestion.position;
    if (position != null) {
      chercherAutour([
        position,
        ...suggestion.autresEndroits.take(2),
      ], repere: RepereDistance.photo);
      return;
    }
    try {
      // Seulement pour trier les restaurants proches : jamais enregistrée.
      final ici = await _ecran.positionService?.positionActuelle();
      if (!mounted || ici == null) return;
      chercherAutour([ici], repere: RepereDistance.vous);
    } catch (e) {
      debugPrint('EcranFinalisation: position : $e');
    }
  }

  /// La première photo a créé le brouillon : tout ce qui a été choisi
  /// avant y est écrit ; le restaurant proposé l'est d'après où elle a été
  /// prise (une photo importée vient peut-être d'ailleurs).
  void _brouillonCree(Brouillon b) {
    if (_brouillon?.id == b.id) return;
    final choisi = lieuChoisi ? lieu : null;
    final emotion = _emotion;
    final mot = _mot.text.trim();
    final recette = _recette.text.trim();
    final priseLe = _priseLeAvant;
    final photosRecette = List.of(_recettePhotosAvant);
    setState(() {
      _brouillon = b;
      _priseLeAvant = null;
      _recettePhotosAvant.clear();
    });
    _persister(
      (actuel) => actuel.copieAvec(
        priseLe: priseLe,
        lieu: choisi == null ? null : () => choisi,
        emotion: emotion == null ? null : () => emotion,
        legende: mot.isEmpty ? null : () => mot,
        etoiles: Map.of(_etoiles),
        avecQuiIds: Set.of(_amisTaguesIds),
        audience: _audience,
        recetteTexte: recette.isEmpty ? null : () => recette,
      ),
    );
    if (photosRecette.isNotEmpty) _ajouterPhotosRecette(photosRecette);
    if (!lieuChoisi && b.photos.any((p) => p.position != null)) {
      _chercherLieu();
    }
  }

  /// Écrit un changement dans le brouillon, sans attendre.
  Future<void> _persister(
    Brouillon Function(Brouillon actuel) transformation,
  ) async {
    final b = _brouillon;
    final brouillons = _ecran.brouillons;
    if (b == null) return;
    try {
      final maj = await brouillons.mettreAJour(b.id, transformation);
      if (maj == null || !mounted) return;
      setState(() => _brouillon = maj);
    } catch (e) {
      debugPrint('EcranFinalisation: brouillon : $e');
    }
  }

  /// Quelque chose a changé depuis l'ouverture du moment à modifier.
  bool get _aChange {
    final i = _initial;
    if (i == null) return false;
    return lieu?.restaurantId != i.lieu?.restaurantId ||
        lieu?.nom != i.lieu?.nom ||
        _emotion != i.emotion ||
        _mot.text.trim() != (i.legende ?? '').trim() ||
        !setEquals(_amisTaguesIds, i.amisTaguesIds) ||
        _audience.mode != i.audience.mode ||
        !setEquals(_audience.tableIds, i.audience.tableIds) ||
        !setEquals(_audience.personneIds, i.audience.personneIds) ||
        !memeQuand(_quand, i.quand) ||
        !mapEquals(_etoiles, i.notes ?? const {}) ||
        _recetteAEnregistrer(i) != null;
  }

  /// La recette à enregistrer en modifiant ; `null` si elle n'a pas
  /// changé. Pour un restaurant, elle part (seul un repas fait chez soi
  /// ou chez quelqu'un en a une).
  RecetteModifiable? _recetteAEnregistrer(MomentModifiable initial) {
    final texte = _recette.text.trim();
    final recette = (lieu?.accueilleUneRecette ?? false)
        ? RecetteModifiable(
            texte: texte.isEmpty ? null : texte,
            photos: [for (final p in _recetteEnModification) p.photo],
          )
        : const RecetteModifiable();
    return recette == (initial.recette ?? const RecetteModifiable())
        ? null
        : recette;
  }

  Map<String, String> get _pseudos => {
    for (final r in _donnees?.relations ?? const <ProfilPublic>[])
      r.id: r.pseudo,
  };

  /// La date d'un moment qu'on modifie : le jour (ou seulement le mois)
  /// et le moment de la journée.
  Future<void> _choisirQuand() async {
    final actuel = _quand;
    final choisi = await ouvrirFeuilleQuand(
      context,
      date: actuel?.date,
      moment: actuel?.moment,
    );
    if (choisi == null || !mounted) return;
    setState(() => _quand = choisi);
  }

  /// La date d'un moment en création, touchée en haut : le jour et le
  /// repas (2026-12-07 ; plus dans « Où et quand »).
  Future<void> _choisirQuandBrouillon() async {
    // Avant la première photo : maintenant, ou ce qui a déjà été choisi.
    final priseLe = _brouillon?.priseLe ?? _priseLeAvant ?? _ecran.maintenant();
    final choisi = await ouvrirFeuilleQuand(
      context,
      date: DateSouvenir(
        annee: priseLe.year,
        mois: priseLe.month,
        jour: priseLe.day,
      ),
      moment: momentDuBrouillon(priseLe),
      pourUnMoment: true,
    );
    if (choisi == null || !mounted) return;
    final d = choisi.date;
    final nouvelle = priseLePourMoment(
      DateTime(
        d.annee,
        d.mois,
        d.jour ?? priseLe.day,
        priseLe.hour,
        priseLe.minute,
      ),
      choisi.moment ?? momentDuBrouillon(priseLe),
    );
    if (_brouillon == null) {
      setState(() => _priseLeAvant = nouvelle);
      return;
    }
    _persister((actuel) => actuel.copieAvec(priseLe: nouvelle));
  }

  EtapeFinalisation get _etape =>
      etapeFinalisation(modification: _modification);

  // --- Les gestes du rail et des commandes -----------------------------

  Future<void> _ajouterUnMot() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: TablSurPhoto.voileFeuille,
      elevation: 0,
      builder: (contexteFeuille) => StatefulBuilder(
        builder: (contexteFeuille, redessiner) {
          final media = MediaQuery.of(contexteFeuille);
          return Padding(
            padding: EdgeInsets.only(
              bottom: media.viewInsets.bottom > 0
                  ? media.viewInsets.bottom
                  : media.padding.bottom,
            ),
            child: TablBarreMot(
              controleur: _mot,
              indication: tr.decrivezVotreExperience,
              compteur: compteurMot(_mot.text.characters.length),
              erreur: ValidationSouvenir.mot(_mot.text.trim()),
              onChanged: (_) {
                setState(() {});
                redessiner(() {});
              },
              onValider: () => Navigator.of(contexteFeuille).pop(),
            ),
          );
        },
      ),
    );
    final texte = _mot.text.trim();
    _persister((b) => b.copieAvec(legende: () => texte.isEmpty ? null : texte));
  }

  /// « La recette » : seulement pour un repas fait chez soi ou chez
  /// quelqu'un, à la création comme en modifiant.
  bool get _recetteProposee => lieu?.accueilleUneRecette ?? false;

  /// Les photos de la recette, dans l'ordre.
  List<ImageProvider> get _photosRecette {
    if (_modification) return [for (final p in _recetteEnModification) p.image];
    final b = _brouillon;
    if (b == null) return [for (final o in _recettePhotosAvant) MemoryImage(o)];
    return [
      for (final id in b.recettePhotosIds)
        _ecran.brouillons.imagePhoto(b.id, id),
    ];
  }

  Future<void> _laRecette() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: TablSurPhoto.voileFeuille,
      elevation: 0,
      builder: (contexteFeuille) => StatefulBuilder(
        builder: (contexteFeuille, redessiner) {
          Future<void> photos(
            Future<List<Uint8List>> Function(int restantes) source,
          ) async {
            final restantes = nombreMaxPhotosRecette - _photosRecette.length;
            if (restantes <= 0) return;
            final octets = await source(restantes);
            if (octets.isEmpty) return;
            await _ajouterPhotosRecette(octets.take(restantes).toList());
            redessiner(() {});
          }

          return TablFeuilleRecette(
            controleur: _recette,
            longueurMax: longueurMaxRecette,
            compteur: compteurRecette(_recette.text.characters.length),
            photos: _photosRecette,
            photosMax: nombreMaxPhotosRecette,
            onChanged: (_) {
              setState(() {});
              redessiner(() {});
            },
            onPrendrePhoto: () =>
                photos((_) async => [?await photoDeLAppareil()]),
            onChoisirPhoto: () => photos(photosDuTelephone),
            onRetirerPhoto: (rang) async {
              await _retirerPhotoRecette(rang);
              redessiner(() {});
            },
            onValider: () => Navigator.of(contexteFeuille).pop(),
          );
        },
      ),
    );
    // En modifiant, tout part à « Enregistrer ».
    if (_modification) return;
    final texte = _recette.text.trim();
    _persister(
      (b) => b.copieAvec(recetteTexte: () => texte.isEmpty ? null : texte),
    );
  }

  /// Ajoute des photos à la recette, après les autres.
  Future<void> _ajouterPhotosRecette(List<Uint8List> octets) async {
    if (_modification) {
      setState(
        () => _recetteEnModification.addAll([
          for (final o in octets)
            (photo: PhotoAjoutee(o), image: MemoryImage(o)),
        ]),
      );
      return;
    }
    final b = _brouillon;
    if (b == null) {
      setState(() => _recettePhotosAvant.addAll(octets));
      return;
    }
    try {
      for (final o in octets) {
        final maj = await _ecran.brouillons.ajouterPhotoRecette(b.id, o);
        if (maj == null || !mounted) return;
        setState(() => _brouillon = maj);
      }
    } catch (e) {
      debugPrint('EcranFinalisation: photo de la recette : $e');
      if (mounted) afficherErreur(context);
    }
  }

  /// Retire la photo de la recette à ce [rang].
  Future<void> _retirerPhotoRecette(int rang) async {
    if (_modification) {
      if (rang < _recetteEnModification.length) {
        setState(() => _recetteEnModification.removeAt(rang));
      }
      return;
    }
    final b = _brouillon;
    if (b == null) {
      if (rang < _recettePhotosAvant.length) {
        setState(() => _recettePhotosAvant.removeAt(rang));
      }
      return;
    }
    if (rang >= b.recettePhotosIds.length) return;
    try {
      final maj = await _ecran.brouillons.retirerPhotoRecette(
        b.id,
        b.recettePhotosIds[rang],
      );
      if (maj == null || !mounted) return;
      setState(() => _brouillon = maj);
    } catch (e) {
      debugPrint('EcranFinalisation: photo de la recette : $e');
      if (mounted) afficherErreur(context);
    }
  }

  Future<void> _ceQuiRessort() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: TablSurPhoto.voileFeuille,
      builder: (contexteFeuille) => StatefulBuilder(
        builder: (contexteFeuille, redessiner) {
          void noter(VoidCallback changement) {
            changement();
            setState(() {});
            redessiner(() {});
          }

          void ajouterPlat(String nom) {
            if (nom.trim().isEmpty) return;
            final erreur = validationPlat(nom, _etoiles);
            noter(() {
              _erreurPlat = erreur;
              if (erreur == null) {
                _etoiles[clePlat(nom)] = 0;
                _plat.clear();
              }
            });
          }

          return TablCadreFeuilleCreation(
            titre: tr.noter,
            note: tr.facultatifMinuscule,
            libelleAction: _etoiles.isEmpty ? tr.passer : tr.valider,
            onAction: () => Navigator.of(contexteFeuille).pop(),
            contenu: TablNotesEtoiles(
              lignes: [
                for (final categorie in categoriesEtoilesPour(lieu))
                  (
                    cle: categorie.cle,
                    libelle: categorie.libelle,
                    note: _etoiles[categorie.cle] ?? 0,
                  ),
              ],
              note: noteEtoiles,
              onNote: (cle, note) {
                HapticFeedback.selectionClick();
                noter(() => _etoiles[cle] = note);
              },
              onEffacer: (cle) => noter(() => _etoiles.remove(cle)),
              rubriqueEcrites: tr.plats,
              lignesEcrites: [
                for (final cle in clesPlats(_etoiles))
                  (cle: cle, libelle: nomPlat(cle), note: _etoiles[cle]!),
              ],
              onRetirer: (cle) => noter(() => _etoiles.remove(cle)),
              controleurAjout: _plat,
              indicationAjout: tr.noterUnPlatUnVin,
              onAjouter: ajouterPlat,
              erreurAjout: _erreurPlat,
              limiteAjout: peutAjouterPlat(_etoiles)
                  ? null
                  : libelleLimitePlats,
            ),
          );
        },
      ),
    );
    // Un plat écrit sans toucher « Ajouter » n'est pas perdu.
    if (validationPlat(_plat.text, _etoiles) == null) {
      _etoiles[clePlat(_plat.text)] = 0;
    }
    _plat.clear();
    _erreurPlat = null;
    if (mounted) setState(() {});
    final notes = Map.of(_etoiles);
    _persister((b) => b.copieAvec(etoiles: notes));
  }

  Future<void> _avecQui() => ouvrirFeuilleAvecQui(
    context,
    personnes: _donnees?.relations ?? const <ProfilPublic>[],
    selection: _amisTaguesIds,
    onChange: (ids) {
      setState(() {
        _amisTaguesIds
          ..clear()
          ..addAll(ids);
      });
      _persister((b) => b.copieAvec(avecQuiIds: ids));
    },
  );

  Future<void> _choisirAudience() async {
    final choisie = await ouvrirFeuilleAudience(
      context,
      audienceInitiale: _audience,
      abonnementService: _ecran.abonnementService,
      tableService: _ecran.tableService,
      donnees: _futurAudience,
      amisTaguesIds: _amisTaguesIds,
    );
    if (choisie == null || !mounted) return;
    setState(() => _audience = choisie);
    _persister((b) => b.copieAvec(audience: choisie));
  }

  /// « Où » : le lieu. Se change en touchant le lieu en haut ; « Publier »
  /// touché sans lieu ouvre la même feuille, pour publier
  /// ([_demanderCeQuiManque]).
  Future<void> _choisirLieu() async {
    final choisi = await ouvrirFeuilleOuEtQuand(
      context,
      lieu: lieu,
      endroits: endroits,
      prochesParEndroit: prochesParEndroit,
      repere: repere,
      rechercheLieuService: rechercheLieuService,
      positionService: positionService,
      personnesSuivies: _futurSuivis ??= _chargerSuivis(),
      prioritairesIds: _amisTaguesIds,
    );
    if (choisi == null || !mounted) return;
    _appliquerLieu(choisi);
  }

  void _appliquerLieu(LieuRestaurant choisi) {
    final tagues = _taguerHote(choisi.hoteId);
    setState(() {
      lieu = choisi;
      lieuChoisi = true;
    });
    _persister(
      (actuel) => actuel.copieAvec(lieu: () => choisi, avecQuiIds: tagues),
    );
  }

  /// « Publier » touché : ce qui manque se demande, une chose à la fois,
  /// chacune dans sa feuille (2026-12-22) : l'émoji, puis le restaurant.
  /// « Publier quand même » s'en passe ; glisser une feuille vers le bas
  /// ramène à la photo, sans publier. `true` : on publie.
  Future<bool> _demanderCeQuiManque() async {
    if (_emotion == null) {
      final reponse = await ouvrirFeuilleEmotionAvantDePublier(context);
      if (!mounted) return false;
      if (reponse.emotion case final emotion?) _choisirEmotion(emotion.emoji);
      if (!reponse.publier) return false;
    }
    if (lieu == null) {
      final reponse = await ouvrirFeuilleRestaurantAvantDePublier(
        context,
        endroits: endroits,
        prochesParEndroit: prochesParEndroit,
        repere: repere,
        rechercheLieuService: rechercheLieuService,
        positionService: positionService,
        personnesSuivies: _futurSuivis ??= _chargerSuivis(),
        prioritairesIds: _amisTaguesIds,
      );
      if (!mounted) return false;
      if (reponse.lieu case final choisi?) _appliquerLieu(choisi);
      if (!reponse.publier) return false;
    }
    return true;
  }

  /// Une erreur (même immédiate) ne bloque pas la feuille : elle propose
  /// alors Chez moi et le reste, sans personne.
  Future<List<ProfilPublic>> _chargerSuivis() async =>
      (await _ecran.abonnementService.abonnesEtAbonnements()).abonnements;

  /// Chez quelqu'un de Tabl : il était à table, coché d'office dans « Avec
  /// qui » (décochable, comme un tag : l'audience ne change pas). L'hôte
  /// d'avant, coché d'office, est décoché. Renvoie la sélection si elle a
  /// changé.
  Set<String>? _taguerHote(String? hoteId) {
    final avant = _hoteTague;
    if (hoteId == avant) return null;
    setState(() {
      if (avant != null) _amisTaguesIds.remove(avant);
      _hoteTague = hoteId != null && _amisTaguesIds.add(hoteId) ? hoteId : null;
    });
    return Set.of(_amisTaguesIds);
  }

  void _choisirEmotion(String emoji) {
    final choisie = Emotion.depuisEmoji(emoji);
    if (choisie == null) return;
    HapticFeedback.selectionClick();
    setState(() => _emotion = choisie);
    _persister((b) => b.copieAvec(emotion: () => choisie));
  }

  Future<void> _publier() async {
    if (_enCours) return;
    final b = _brouillon;
    final brouillons = _ecran.brouillons;
    final envois = _ecran.envois;
    // Le lieu et l'émotion peuvent manquer (« Publier quand même »).
    final choisi = lieu;
    final emotion = _emotion;
    if (b == null || envois == null) return;
    final legende = _mot.text.trim();
    final erreur = ValidationSouvenir.mot(legende);
    if (erreur != null) {
      afficherErreur(context, erreur);
      return;
    }

    setState(() => _enCours = true);
    try {
      // La cloche publie le brouillon tel qu'il est écrit : tout ce qui est
      // à l'écran (même un lieu seulement proposé) y passe d'abord.
      final ecrit = await brouillons.mettreAJour(
        b.id,
        (actuel) => actuel.copieAvec(
          lieu: () => choisi,
          emotion: () => emotion,
          legende: () => legende.isEmpty ? null : legende,
          etoiles: Map.of(_etoiles),
          avecQuiIds: Set.of(_amisTaguesIds),
          audience: _audience,
        ),
      );
      if (ecrit == null) throw StateError('Brouillon ${b.id} introuvable.');
      if (!mounted) return;
      final resultat = await Navigator.of(context).push<ResultatCloche>(
        MaterialPageRoute(
          builder: (_) => EcranCloche(brouillonId: b.id, envois: envois),
        ),
      );
      if (!mounted) return;
      if (resultat != null) {
        Navigator.of(context).pop(resultat);
      }
    } catch (e) {
      debugPrint('EcranFinalisation: $e');
      if (!mounted) return;
      afficherErreur(context);
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  /// « Enregistrer », à droite du déclencheur : comme « Publier », une
  /// photo au moins (dix au plus) ; le lieu et l'émoji peuvent manquer.
  Future<void> _enregistrer(
    int photos,
    Future<Brouillon?> Function() terminer,
  ) async {
    if (!_peutTerminer(photos)) return;
    final initial = _initial;
    final enModification = _photos;
    final lieu = this.lieu;
    final emotion = _emotion;
    if (initial == null || enModification == null) return;
    final legende = _mot.text.trim();
    final erreur = ValidationSouvenir.mot(legende);
    if (erreur != null) {
      afficherErreur(context, erreur);
      return;
    }

    setState(() => _enCours = true);
    try {
      // Les photos en cours de rangement d'abord.
      await terminer();
      final photosChangees = await enModification.photosChangees();
      final tablesEnEchec = await _ecran.souvenirService.modifier(
        _ecran.aModifier!.id,
        MomentModifiable(
          lieu: lieu,
          emotion: emotion,
          legende: legende.isEmpty ? null : legende,
          amisTaguesIds: Set.of(_amisTaguesIds),
          impressions: initial.impressions,
          boissonTexte: initial.boissonTexte,
          notes: mapEquals(_etoiles, initial.notes ?? const {})
              ? initial.notes
              : Map.of(_etoiles),
          audience: _audience,
          // Seulement ce qui a changé : rien n'est renvoyé pour rien.
          photos: photosChangees,
          quand: memeQuand(_quand, initial.quand) ? null : _quand,
          recette: _recetteAEnregistrer(initial),
        ),
      );
      if (!mounted) return;
      if (tablesEnEchec.isNotEmpty) {
        afficherMessage(
          context,
          tr.modifieMaisImpossibleDeLe(tr.nbTables(tablesEnEchec.length)),
        );
      }
      Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('EcranFinalisation: modification : $e');
      if (!mounted) return;
      afficherErreur(context);
      setState(() => _enCours = false);
    }
  }

  /// Fermer. Un moment en création est déjà gardé sur le téléphone ; un
  /// moment modifié ne perd pas ses changements sans le vouloir.
  /// En modification : fermer sans changement, ou confirmer l'abandon.
  Future<void> _fermer() async {
    var photosChangees = false;
    try {
      photosChangees = await _photos?.ontChange() ?? false;
    } catch (e) {
      debugPrint('EcranFinalisation: photos à modifier : $e');
    }
    if (!mounted) return;
    if (!_aChange && !photosChangees) {
      Navigator.of(context).pop();
      return;
    }
    final abandonner = await demanderConfirmation(
      context,
      titre: tr.abandonnerLesModifications,
      action: tr.abandonner,
      annuler: tr.continuer,
      destructive: true,
    );
    if (abandonner == true && mounted) Navigator.of(context).pop();
  }

  // --- L'écran -----------------------------------------------------------

  /// Le lieu, la date et le mot, en haut à gauche, sous la flèche de retour.
  Widget _entete() {
    final choisi = lieu;
    // Le moment à modifier, le temps qu'il se charge (rien s'il a été
    // publié sans restaurant : « Où étiez-vous ? »).
    final enAttente = _modification && _initial == null
        ? _ecran.aModifier!.restaurantNom
        : '';
    return TablEnteteFinalisation(
      // « Chez vous », « Chez Emma », « Bibo ».
      lieu: choisi?.libelle ?? (enAttente.isEmpty ? null : enAttente),
      lieuPrive: choisi?.personnel ?? false,
      hotePseudo: choisi?.hotePseudo,
      hotePhotoUrl: choisi?.hotePhotoUrl,
      dateLisible: _dateLisible,
      legende: legendeAffichee(_mot.text),
      onPresseLieu: _choisirLieu,
      onPresseLegende: _ajouterUnMot,
      // Sa date se change en la touchant : celle d'un moment qu'on
      // modifie, une fois chargé ; celle d'un moment en création, même
      // avant sa première photo.
      onPresseDate: _modification
          ? (_quand != null ? _choisirQuand : null)
          : _choisirQuandBrouillon,
    );
  }

  /// Le rail, à droite : le mot, ce qui ressort, avec qui, la recette.
  List<ActionRail> get _actionsRail => [
    (
      libelle: tr.ajouterUnMot,
      icone: const IconeMot(taille: 25),
      renseigne: _mot.text.trim().isNotEmpty,
      onPresse: _ajouterUnMot,
    ),
    (
      libelle: tr.noter,
      icone: const IconeEtincelle(taille: 25),
      renseigne: _etoiles.isNotEmpty,
      onPresse: _ceQuiRessort,
    ),
    (
      libelle: tr.avecQui,
      icone: const IconeAvecQui(taille: 26),
      renseigne: _amisTaguesIds.isNotEmpty,
      onPresse: _avecQui,
    ),
    if (_recetteProposee)
      (
        libelle: tr.laRecette,
        icone: const IconeRecette(taille: 25),
        renseigne: _recette.text.trim().isNotEmpty || _photosRecette.isNotEmpty,
        onPresse: _laRecette,
      ),
  ];

  String get _libelleAudience => libelleAudience(
    _audience,
    nomsTables: {
      for (final t in _donnees?.tables ?? const <ResumeTable>[]) t.id: t.nom,
    },
    pseudos: _pseudos,
  );

  /// La flèche de retour, sur la caméra : le brouillon (s'il a une photo)
  /// est gardé, on le retrouve avec « + ».
  void _revenir() => Navigator.of(context).maybePop();

  /// Un moment déjà publié sans photo (un souvenir) peut le rester ;
  /// sinon, il en faut une au moins, dix au plus.
  bool _nombrePhotosPermis(int photos) =>
      peutPublierPhotos(photos) ||
      (photos == 0 && (_photos?.brouillon.photos.isEmpty ?? false));

  /// Une photo au moins (dix au plus), un lieu et un emoji ; sinon, on
  /// dit ce qui manque.
  bool _peutTerminer(int photos) {
    if (photos == 0 && !_nombrePhotosPermis(0)) {
      HapticFeedback.lightImpact();
      afficherMessage(context, tr.prenezAuMoinsUnePhoto);
      return false;
    }
    if (!_nombrePhotosPermis(photos)) {
      HapticFeedback.lightImpact();
      afficherErreur(context, libelleTropDePhotos(photos));
      return false;
    }
    return true;
  }

  /// « Publier », à droite du déclencheur : une photo au moins (dix au
  /// plus) ; s'il manque l'émoji ou le lieu, il se demande d'abord.
  Future<void> _publierDepuisCamera(
    int photos,
    Future<Brouillon?> Function() terminer,
  ) async {
    // Une seule fois : écrire les photos importées peut prendre un moment,
    // un second toucher lançait une seconde cloche.
    if (_enCours || !_peutTerminer(photos)) return;
    if (!await _demanderCeQuiManque() || !mounted || _enCours) return;
    setState(() => _enCours = true);
    Brouillon? b;
    try {
      b = await terminer();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
    if (!mounted || b == null) return;
    setState(() => _brouillon = b);
    await _publier();
  }

  /// Un seul écran : la finalisation posée sur la caméra, à la création
  /// comme en modification.
  Widget _surCamera() {
    final disposition = dispositionCamera(
      MediaQuery.sizeOf(context),
      MediaQuery.paddingOf(context),
    );
    final centreBas = disposition.centreBas;
    final enModification = _photos;
    return PopScope(
      // En modification : fermer demande confirmation s'il y a un changement.
      canPop: !_enCours && !_modification,
      onPopInvokedWithResult: (aQuitte, publie) {
        if (!aQuitte && _modification && !_enCours) _fermer();
        // Revenu en arrière (la flèche, le glissement depuis le bord, le
        // retour d'Android), pas après « Publier ».
        if (aQuitte && publie == null && !_modification && _brouillon != null) {
          afficherMessage(context, tr.brouillonGardeRetrouvezLeAvec);
        }
      },
      child: _ecran.camera(
        (
          // Une flèche, pas « Plus tard » (2026-12-06) : on revient en
          // arrière, le brouillon reste ; un moment modifié demande avant
          // de perdre ses changements.
          enHautAGauche: BoutonIconeCamera(
            icone: Icons.arrow_back_ios_new_rounded,
            libelle: tr.retour,
            onPresse: _enCours
                ? () {}
                : _modification
                ? _fermer
                : _revenir,
          ),
          enHautADroite: Flexible(
            child: TablCible(
              id: 'camera-audience',
              rayon: 24,
              marge: 4,
              child: TablBoutonAudience(
                libelle: _libelleAudience,
                restreinte: _audience.mode != ModeAudience.toutLeMonde,
                onPresse: _choisirAudience,
              ),
            ),
          ),
          dessus: Stack(
            children: [
              // Sous la rangée de la flèche, avec un peu d'air.
              Positioned(
                left: 20,
                right: 20,
                top: disposition.haut + hauteurHautCamera + 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TablCible(
                      id: 'camera-lieu',
                      rayon: 14,
                      marge: 8,
                      child: _entete(),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: TablTokens.margeFeuille,
                bottom: centreBas + 148,
                child: TablCible(
                  id: 'camera-rail',
                  rayon: 16,
                  marge: 4,
                  child: TablRailFinalisation(actions: _actionsRail),
                ),
              ),
              // Les emojis, en petit au-dessus du déclencheur ; ils
              // grossissent sous le doigt.
              Positioned(
                left: 0,
                right: 0,
                bottom: centreBas + 46,
                child: TablCible(
                  id: 'camera-emojis',
                  rayon: 26,
                  marge: 6,
                  child: TablSelecteurEmotion(
                    emojis: [for (final e in Emotion.proposees) e.emoji],
                    libelles: [for (final e in Emotion.proposees) e.libelle],
                    selection: _emotion?.emoji,
                    enLoupe: true,
                    onSelection: _choisirEmotion,
                  ),
                ),
              ),
            ],
          ),
          boutonPrincipal: (photos, terminer) {
            if (_modification) {
              return TablBoutonPrincipalFinalisation(
                libelle: _etape.libelle,
                grise: !_nombrePhotosPermis(photos),
                enCours: _enCours,
                onPresse: () => _enregistrer(photos, terminer),
              );
            }
            final versBrouillons = _ecran.onBrouillons;
            if (photos == 0 &&
                _brouillon == null &&
                _ecran.nombreBrouillons > 0 &&
                versBrouillons != null) {
              return TablBoutonPrincipalFinalisation(
                libelle: tr.brouillons,
                pastille: '${_ecran.nombreBrouillons}',
                vitre: true,
                onPresse: versBrouillons,
              );
            }
            return TablCible(
              id: 'publier',
              rayon: 28,
              marge: 5,
              child: TablBoutonPrincipalFinalisation(
                libelle: tr.publier,
                grise: !peutPublierPhotos(photos),
                enCours: _enCours,
                onPresse: () => _publierDepuisCamera(photos, terminer),
              ),
            );
          },
        ),
        enModification?.brouillons ?? _ecran.brouillons,
        enModification?.brouillon ?? _ecran.brouillon,
        // En modification, le brouillon à part existe déjà.
        _modification ? (_) {} : _brouillonCree,
      ),
    );
  }

  String get _dateLisible {
    final maintenant = _ecran.maintenant();
    final m = _ecran.aModifier;
    if (m != null) {
      final quand = _quand;
      if (quand != null) {
        return dateLisibleModification(quand, maintenant: maintenant);
      }
      return m.jourConnu
          ? dateLisibleMomentPublie(
              m.dateVisite,
              m.moment,
              maintenant: maintenant,
            )
          : dateLisibleSouvenir(m.dateVisite, jourConnu: false);
    }
    final b = _brouillon;
    if (b == null) {
      // Avant la première photo : c'est maintenant, sauf date choisie.
      return dateLisibleBrouillon(
        _priseLeAvant ?? maintenant,
        maintenant: maintenant,
      );
    }
    return dateLisibleBrouillon(b.priseLe, maintenant: maintenant);
  }

  @override
  Widget build(BuildContext context) {
    if (_modification && _photos == null) return _enChargement();
    return _surCamera();
  }

  /// Le moment à modifier et ses photos se chargent ; la flèche de retour
  /// reste là, au cas où le réseau traîne.
  Widget _enChargement() => ColoredBox(
    color: TablCouleurs.nuit.fond,
    child: Stack(
      children: [
        const Center(child: TablChargementLune()),
        Positioned(
          left: 14,
          top: dispositionCamera(
            MediaQuery.sizeOf(context),
            MediaQuery.paddingOf(context),
          ).haut,
          child: BoutonIconeCamera(
            icone: Icons.arrow_back_ios_new_rounded,
            libelle: tr.retour,
            onPresse: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    ),
  );
}
