import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'creation_moment.dart';
import 'ecran_camera.dart';
import 'ecran_cloche.dart';
import 'feuille_audience.dart';
import 'feuille_avec_qui.dart';
import 'feuille_ou_et_quand.dart';

/// La finalisation d'un moment, dernière étape de la création : les photos
/// en grand, le lieu, la date et la légende en haut, à droite le rail
/// (« Ajouter un mot », « Ce qui ressort », « Avec qui »), puis comment
/// c'était — obligatoire —, qui peut voir, et le bouton principal.
///
/// Un moment en création vient d'un [brouillon] : chaque choix y est écrit
/// aussitôt, « Plus tard » n'a donc rien à sauvegarder. « Publier » écrit le
/// brouillon puis ouvre la cloche ([EcranCloche]) ; l'écran se ferme alors
/// sur le [ResultatCloche] (`null` : fermé par « Plus tard »). « Modifier »
/// dans la cloche ramène ici.
///
/// Avec [aModifier], le même écran modifie un moment déjà publié : ses
/// photos et sa date sont figées, pas de cloche, le bouton devient
/// « Enregistrer ». Se ferme sur `true` une fois enregistré.
///
/// À la création, elle tient sur un seul écran avec [camera] : la
/// finalisation se pose sur la caméra — « Plus tard » à gauche, qui
/// peut voir en haut à droite, le lieu, le rail, les emojis en petit au-
/// dessus du déclencheur et « Publier » à sa droite (voir [PiecesCamera]).
/// Le brouillon naît alors à la première photo ; ce qui est choisi avant y
/// est écrit à ce moment-là.
///
/// Toujours sombre, quelle que soit l'apparence de l'app.
class EcranFinalisation extends StatelessWidget {
  const EcranFinalisation({
    super.key,
    required this.souvenirService,
    required this.abonnementService,
    this.brouillons,
    this.brouillon,
    this.lieuPropose,
    this.envois,
    this.aModifier,
    this.tableService,
    this.rechercheLieuService,
    this.positionService,
    this.camera,
    this.nombreBrouillons = 0,
    this.onBrouillons,
    this.maintenant = DateTime.now,
  }) : assert(
         (brouillons != null && envois != null && camera != null) !=
             (aModifier != null),
         'La caméra (avec les BrouillonsLocaux et les envois), ou un moment '
         'à modifier.',
       );

  final SouvenirService souvenirService;
  final AbonnementService abonnementService;

  /// Les brouillons du téléphone ; avec [brouillon].
  final BrouillonsLocaux? brouillons;

  /// Ce qui publie un brouillon (la cloche) ; avec [brouillon].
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

  /// La caméra, sur laquelle se pose la finalisation d'un nouveau moment :
  /// elle reçoit ses [PiecesCamera] et appelle `surBrouillon` quand sa
  /// première photo crée le brouillon. `null` en modification : la
  /// finalisation seule, sur les photos du moment.
  final Widget Function(
    PiecesCamera pieces,
    ValueChanged<Brouillon> surBrouillon,
  )?
  camera;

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

class _CorpsFinalisation extends StatefulWidget {
  const _CorpsFinalisation({required this.parent});

  final EcranFinalisation parent;

  @override
  State<_CorpsFinalisation> createState() => _CorpsFinalisationState();
}

class _CorpsFinalisationState extends State<_CorpsFinalisation>
    with PropositionLieu<_CorpsFinalisation> {
  EcranFinalisation get _ecran => widget.parent;

  @override
  RechercheLieuService? get rechercheLieuService => _ecran.rechercheLieuService;

  @override
  PositionService? get positionService => _ecran.positionService;

  bool get _modification => _ecran.aModifier != null;

  /// Le brouillon tel qu'il est écrit sur le téléphone (création).
  Brouillon? _brouillon;

  /// Le moment à modifier tel qu'il était ; `null` tant qu'il se charge.
  MomentModifiable? _initial;

  int _page = 0;
  Emotion? _emotion;
  final _mot = TextEditingController();

  /// Le plat qu'on écrit dans « Ce qui ressort ».
  final _plat = TextEditingController();

  /// Le texte de « La recette ».
  final _recette = TextEditingController();
  String? _erreurPlat;
  final Map<String, int> _etoiles = {};
  final Set<String> _amisTaguesIds = {};
  AudienceSouvenir _audience = AudienceSouvenir.toutLeMonde;
  bool _enCours = false;

  /// La rangée d'émotions, ou la ligne du lieu, « respire » : on rappelle
  /// qu'un choix manque.
  bool _rappelEmotion = false;
  bool _rappelLieu = false;
  Timer? _finRappel;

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
    _finRappel?.cancel();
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
      final m = await _ecran.souvenirService.momentModifiable(
        _ecran.aModifier!.id,
      );
      if (!mounted) return;
      setState(() {
        _initial = m;
        lieu = m.lieu;
        lieuChoisi = true;
        _emotion = m.emotion;
        _mot.text = m.legende ?? '';
        _amisTaguesIds.addAll(m.amisTaguesIds);
        _audience = m.audience;
      });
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
    setState(() => _brouillon = b);
    _persister(
      (actuel) => actuel.copieAvec(
        lieu: choisi == null ? null : () => choisi,
        emotion: emotion == null ? null : () => emotion,
        legende: mot.isEmpty ? null : () => mot,
        etoiles: Map.of(_etoiles),
        avecQuiIds: Set.of(_amisTaguesIds),
        audience: _audience,
        recetteTexte: recette.isEmpty ? null : () => recette,
      ),
    );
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
    if (b == null || brouillons == null) return;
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
    return lieu?.restaurantId != i.lieu.restaurantId ||
        lieu?.nom != i.lieu.nom ||
        _emotion != i.emotion ||
        _mot.text.trim() != (i.legende ?? '').trim() ||
        !setEquals(_amisTaguesIds, i.amisTaguesIds) ||
        _audience.mode != i.audience.mode ||
        !setEquals(_audience.tableIds, i.audience.tableIds) ||
        !setEquals(_audience.personneIds, i.audience.personneIds);
  }

  Map<String, String> get _pseudos => {
    for (final r in _donnees?.relations ?? const <ProfilPublic>[])
      r.id: r.pseudo,
  };

  /// Les photos du moment à modifier (à la création, c'est la caméra).
  List<ImageProvider> get _images {
    final m = _ecran.aModifier;
    if (m == null) return const [];
    return [
      for (final url in [?m.photoUrl, ...m.autresPhotosUrls]) ImageEnCache(url),
    ];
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
              indication: 'Une anecdote, un mot, un souvenir…',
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
  /// quelqu'un, à la création.
  bool get _recetteProposee =>
      !_modification && (lieu?.accueilleUneRecette ?? false);

  ImageProvider? get _photoRecette {
    final b = _brouillon;
    final brouillons = _ecran.brouillons;
    final photoId = b?.recettePhotoId;
    if (b == null || brouillons == null || photoId == null) return null;
    return brouillons.imagePhoto(b.id, photoId);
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
          Future<void> photo(Future<Uint8List?> Function() source) async {
            final octets = await source();
            if (octets == null) return;
            await _changerPhotoRecette(octets);
            redessiner(() {});
          }

          return TablFeuilleRecette(
            controleur: _recette,
            longueurMax: longueurMaxRecette,
            compteur: compteurRecette(_recette.text.characters.length),
            photo: _photoRecette,
            onChanged: (_) {
              setState(() {});
              redessiner(() {});
            },
            onPrendrePhoto: () => photo(photoDeLAppareil),
            onChoisirPhoto: () =>
                photo(() async => (await photosDuTelephone(1)).firstOrNull),
            onRetirerPhoto: () async {
              await _changerPhotoRecette(null);
              redessiner(() {});
            },
            onValider: () => Navigator.of(contexteFeuille).pop(),
          );
        },
      ),
    );
    final texte = _recette.text.trim();
    _persister(
      (b) => b.copieAvec(recetteTexte: () => texte.isEmpty ? null : texte),
    );
  }

  /// Remplace la photo de la recette ([octets]) ou la retire (`null`).
  Future<void> _changerPhotoRecette(Uint8List? octets) async {
    final b = _brouillon;
    final brouillons = _ecran.brouillons;
    if (b == null || brouillons == null) return;
    try {
      final maj = await brouillons.photoRecette(b.id, octets);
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
            titre: 'Ce qui ressort',
            note: 'facultatif',
            libelleAction: _etoiles.isEmpty ? 'Passer' : 'Valider',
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
              rubriqueEcrites: 'Plats',
              lignesEcrites: [
                for (final cle in clesPlats(_etoiles))
                  (cle: cle, libelle: nomPlat(cle), note: _etoiles[cle]!),
              ],
              onRetirer: (cle) => noter(() => _etoiles.remove(cle)),
              controleurAjout: _plat,
              indicationAjout: 'Noter un plat, un vin…',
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

  /// « Où et quand » : le lieu, et pour un moment en création le moment du
  /// repas. Se change en touchant le lieu en haut ; « Publier » ne l'ouvre
  /// jamais.
  Future<void> _choisirLieu() async {
    final b = _brouillon;
    final resultat = await ouvrirFeuilleOuEtQuand(
      context,
      lieu: lieu,
      moment: b == null ? null : momentDuBrouillon(b.priseLe),
      endroits: endroits,
      prochesParEndroit: prochesParEndroit,
      repere: repere,
      rechercheLieuService: rechercheLieuService,
      positionService: positionService,
      personnesSuivies: _futurSuivis ??= _chargerSuivis(),
      prioritairesIds: _amisTaguesIds,
    );
    if (resultat == null || !mounted) return;
    final choisi = resultat.lieu;
    final moment = resultat.moment;
    final tagues = _taguerHote(choisi?.hoteId);
    setState(() {
      lieu = choisi ?? lieu;
      lieuChoisi = choisi != null || lieuChoisi;
    });
    if (b == null) return;
    final priseLe = moment == null
        ? null
        : priseLePourMoment(b.priseLe, moment);
    _persister(
      (actuel) => actuel.copieAvec(
        lieu: choisi == null ? null : () => choisi,
        priseLe: priseLe,
        avecQuiIds: tagues,
      ),
    );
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

  /// Le bouton grisé a été touché : ce qui manque (le lieu, l'émotion)
  /// respire un instant.
  void _rappelerCeQuiManque() {
    HapticFeedback.lightImpact();
    _finRappel?.cancel();
    setState(() {
      _rappelLieu = lieu == null;
      _rappelEmotion = _emotion == null;
    });
    _finRappel = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) {
        setState(() {
          _rappelEmotion = false;
          _rappelLieu = false;
        });
      }
    });
  }

  Future<void> _actionPrincipale() async {
    if (_emotion == null || lieu == null) {
      _rappelerCeQuiManque();
      return;
    }
    switch (_etape) {
      case EtapeFinalisation.publier:
        await _publier();
      case EtapeFinalisation.enregistrer:
        await _enregistrer();
    }
  }

  Future<void> _publier() async {
    final b = _brouillon;
    final brouillons = _ecran.brouillons;
    final envois = _ecran.envois;
    final choisi = lieu;
    final emotion = _emotion;
    if (b == null ||
        brouillons == null ||
        envois == null ||
        choisi == null ||
        emotion == null) {
      return;
    }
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
      if (resultat != null && resultat.issue != IssueCloche.modifier) {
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

  Future<void> _enregistrer() async {
    final initial = _initial;
    final lieu = this.lieu;
    final emotion = _emotion;
    if (initial == null || lieu == null || emotion == null) return;
    final legende = _mot.text.trim();
    final erreur = ValidationSouvenir.mot(legende);
    if (erreur != null) {
      afficherErreur(context, erreur);
      return;
    }

    setState(() => _enCours = true);
    try {
      final tablesEnEchec = await _ecran.souvenirService.modifier(
        _ecran.aModifier!.id,
        MomentModifiable(
          lieu: lieu,
          emotion: emotion,
          legende: legende.isEmpty ? null : legende,
          amisTaguesIds: Set.of(_amisTaguesIds),
          impressions: initial.impressions,
          boissonTexte: initial.boissonTexte,
          notes: initial.notes,
          audience: _audience,
        ),
      );
      if (!mounted) return;
      if (tablesEnEchec.isNotEmpty) {
        afficherMessage(
          context,
          'Modifié, mais impossible de le partager avec '
          '${pluriel(tablesEnEchec.length, 'Table')}.',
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
    if (!_aChange) {
      Navigator.of(context).pop();
      return;
    }
    final abandonner = await demanderConfirmation(
      context,
      titre: 'Abandonner les modifications ?',
      action: 'Abandonner',
      annuler: 'Continuer',
      destructive: true,
    );
    if (abandonner == true && mounted) Navigator.of(context).pop();
  }

  // --- L'écran -----------------------------------------------------------

  /// Le lieu, la date et le mot, en haut à gauche, sous « Plus tard ».
  Widget _entete() {
    final choisi = lieu;
    return TablEnteteFinalisation(
      // « Chez vous », « Chez Emma », « Bibo ».
      lieu:
          choisi?.libelle ??
          // Le moment à modifier, le temps qu'il se charge.
          (_modification ? _ecran.aModifier!.restaurantNom : null),
      lieuPrive: choisi?.personnel ?? false,
      hotePseudo: choisi?.hotePseudo,
      hotePhotoUrl: choisi?.hotePhotoUrl,
      rappelLieu: _rappelLieu,
      dateLisible: _dateLisible,
      legende: legendeAffichee(_mot.text),
      onPresseLieu: _choisirLieu,
      onPresseLegende: _ajouterUnMot,
    );
  }

  /// Le rail, à droite : le mot, ce qui ressort, avec qui, la recette.
  List<ActionRail> get _actionsRail => [
    (
      libelle: 'Ajouter un mot',
      icone: const IconeMot(taille: 25),
      renseigne: _mot.text.trim().isNotEmpty,
      onPresse: _ajouterUnMot,
    ),
    if (!_modification)
      (
        libelle: 'Ce qui ressort',
        icone: const IconeEtincelle(taille: 25),
        renseigne: _etoiles.isNotEmpty,
        onPresse: _ceQuiRessort,
      ),
    (
      libelle: 'Avec qui',
      icone: const IconeAvecQui(taille: 26),
      renseigne: _amisTaguesIds.isNotEmpty,
      onPresse: _avecQui,
    ),
    if (_recetteProposee)
      (
        libelle: 'La recette',
        icone: const IconeRecette(taille: 25),
        renseigne:
            _recette.text.trim().isNotEmpty ||
            _brouillon?.recettePhotoId != null,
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

  /// Les personnes taguées qui ne verront pas le moment.
  List<Widget> _avertissements(Set<String> horsAudience) {
    const c = TablCouleurs.nuit;
    final pseudos = _pseudos;
    return [
      for (final id in horsAudience)
        Padding(
          padding: const EdgeInsets.only(top: TablTokens.espaceXs),
          child: Text(
            '${pseudos[id] ?? 'Une personne taguée'} ne verra pas ce moment.',
            style: c.detail.copyWith(
              color: c.accentTexte,
              shadows: TablSurPhoto.ombreTexte,
            ),
          ),
        ),
    ];
  }

  /// « Plus tard », sur la caméra : le brouillon (s'il a une photo) est
  /// gardé, on le retrouve avec « + ».
  void _plusTard() {
    if (_brouillon != null) {
      afficherMessage(context, 'Brouillon gardé · retrouvez-le avec « + »');
    }
    Navigator.of(context).maybePop();
  }

  /// « Publier », à droite du déclencheur : une photo au moins (dix au
  /// plus), un lieu et un emoji.
  Future<void> _publierDepuisCamera(
    int photos,
    Future<Brouillon?> Function() terminer,
  ) async {
    if (photos == 0) {
      HapticFeedback.lightImpact();
      afficherMessage(context, 'Prenez au moins une photo.');
      return;
    }
    if (!peutPublierPhotos(photos)) {
      HapticFeedback.lightImpact();
      afficherErreur(context, libelleTropDePhotos(photos));
      return;
    }
    if (_emotion == null || lieu == null) {
      _rappelerCeQuiManque();
      return;
    }
    final b = await terminer();
    if (!mounted || b == null) return;
    setState(() => _brouillon = b);
    await _publier();
  }

  /// La création sur un seul écran : la finalisation posée sur la caméra.
  Widget _surCamera(
    Widget Function(PiecesCamera, ValueChanged<Brouillon>) camera,
    Set<String> horsAudience,
  ) {
    final disposition = dispositionCamera(
      MediaQuery.sizeOf(context),
      MediaQuery.paddingOf(context),
    );
    final centreBas = disposition.centreBas;
    return PopScope(
      canPop: !_enCours,
      child: camera((
        enHautAGauche: TablBoutonTexteSurPhoto(
          libelle: 'Plus tard',
          onPresse: _enCours ? () {} : _plusTard,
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
            // Sous la rangée « Plus tard », avec un peu d'air.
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
                  ..._avertissements(horsAudience),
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
                  montrerNoms: _rappelEmotion,
                  enLoupe: true,
                  onSelection: _choisirEmotion,
                ),
              ),
            ),
          ],
        ),
        boutonPrincipal: (photos, terminer) {
          final versBrouillons = _ecran.onBrouillons;
          if (photos == 0 &&
              _brouillon == null &&
              _ecran.nombreBrouillons > 0 &&
              versBrouillons != null) {
            return TablBoutonPrincipalFinalisation(
              libelle: 'Brouillons',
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
              libelle: 'Publier',
              grise:
                  _emotion == null ||
                  lieu == null ||
                  !peutPublierPhotos(photos),
              enCours: _enCours,
              onPresse: () => _publierDepuisCamera(photos, terminer),
            ),
          );
        },
      ), _brouillonCree),
    );
  }

  String get _dateLisible {
    final maintenant = _ecran.maintenant();
    final m = _ecran.aModifier;
    if (m != null) {
      return dateLisibleMomentPublie(
        m.dateVisite,
        m.moment,
        maintenant: maintenant,
      );
    }
    final b = _brouillon;
    if (b == null) {
      // Sur la caméra, avant la première photo : c'est maintenant.
      return _ecran.camera == null
          ? ''
          : dateLisibleBrouillon(maintenant, maintenant: maintenant);
    }
    return dateLisibleBrouillon(b.priseLe, maintenant: maintenant);
  }

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final images = _images;
    final etape = _etape;
    final horsAudience =
        _donnees?.contexte.taguesHorsAudience(_audience, _amisTaguesIds) ??
        const <String>{};
    final grise = _emotion == null || lieu == null;
    final camera = _ecran.camera;
    if (camera != null) return _surCamera(camera, horsAudience);

    return PopScope(
      // En modification : fermer demande confirmation s'il y a un changement.
      canPop: false,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte && !_enCours) _fermer();
      },
      child: Scaffold(
        backgroundColor: c.fond,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            TablCarrouselFinalisation(
              images: images,
              page: _page.clamp(0, images.isEmpty ? 0 : images.length - 1),
              onPage: (p) => setState(() => _page = p),
            ),
            Positioned(
              left: TablTokens.espaceM,
              top: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: TablTokens.espaceL),
                  child: TablBoutonVerre(
                    icone: Icons.close_rounded,
                    libelle: 'Fermer',
                    onPresse: _enCours ? () {} : _fermer,
                  ),
                ),
              ),
            ),
            // Le lieu, la date et le mot, sous « Fermer ».
            Positioned(
              left: 20,
              right: 20,
              top: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  // « Fermer » : 40 px de haut, puis 14 px d'air.
                  padding: const EdgeInsets.only(
                    top: TablTokens.espaceL + 40 + 14,
                  ),
                  child: Align(alignment: Alignment.topLeft, child: _entete()),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeFeuille,
                    0,
                    TablTokens.margeFeuille,
                    TablTokens.espaceS,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: TablRailFinalisation(actions: _actionsRail),
                      ),
                      const SizedBox(height: TablTokens.espaceL),
                      Text(
                        'Comment c\'était ?',
                        textAlign: TextAlign.center,
                        style: c.titreSerif.copyWith(
                          fontSize: 16,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w400,
                          shadows: TablSurPhoto.ombreTexte,
                        ),
                      ),
                      const SizedBox(height: TablTokens.espaceS),
                      TablSelecteurEmotion(
                        emojis: [for (final e in Emotion.proposees) e.emoji],
                        libelles: [
                          for (final e in Emotion.proposees) e.libelle,
                        ],
                        selection: _emotion?.emoji,
                        montrerNoms: _rappelEmotion,
                        enCapsule: true,
                        onSelection: _choisirEmotion,
                      ),
                      ..._avertissements(horsAudience),
                      const SizedBox(height: TablTokens.espaceM),
                      LayoutBuilder(
                        builder: (context, rangee) => Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: TablBoutonAudience(
                                libelle: _libelleAudience,
                                restreinte:
                                    _audience.mode != ModeAudience.toutLeMonde,
                                onPresse: _choisirAudience,
                              ),
                            ),
                            const SizedBox(width: 10),
                            // L'audience (une icône) garde toujours sa place.
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: math.max(128, rangee.maxWidth - 130),
                              ),
                              child: TablBoutonPrincipalFinalisation(
                                libelle: etape.libelle,
                                grise: grise,
                                enCours: _enCours,
                                onPresse: _actionPrincipale,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
