import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:app/services/services.dart';

import '../navigation/fournisseur_services.dart';

import 'ecran_camera.dart';
import 'ecran_finalisation.dart';
import 'feuille_brouillons.dart';

/// Le parcours de création d'un moment : la caméra et la finalisation, en
/// un seul écran (la finalisation posée sur la caméra, voir
/// [EcranFinalisation.camera]), puis la cloche (ouverte par la
/// finalisation).
///
/// « + » ouvre toujours directement la caméra ; les brouillons en cours
/// s'y reprennent (« Brouillons » à la place de « Publier », tant que le
/// nouveau moment n'a pas de photo).
///
/// [ouvrir] rend le [ResultatCloche] quand la cloche s'est refermée, ou
/// `null` si l'on est sorti avant (caméra fermée, « Plus tard ») : le moment est alors gardé sur le téléphone.
///
/// Tant qu'on est dans la caméra ou la finalisation d'un brouillon, il est
/// retenu comme « ouvert » ([BrouillonsLocaux.marquerOuvert]) : l'app,
/// fermée en plein parcours, le rouvre là ([reprendre]). En sortir le
/// ferme : il redevient un brouillon comme les autres.
class ParcoursCreation {
  ParcoursCreation._({
    required this.navigateur,
    required this.souvenirService,
    required this.abonnementService,
    required this.camera,
    required this.envois,
    this.tableService,
    this.rechercheLieuService,
    this.positionService,
    this.maintenant,
    this.lieuPropose,
  });

  final NavigatorState navigateur;
  final SouvenirService souvenirService;
  final AbonnementService abonnementService;
  final CameraService camera;
  final EnvoiPublications envois;
  final TableService? tableService;
  final RechercheLieuService? rechercheLieuService;
  final PositionService? positionService;
  final DateTime Function()? maintenant;

  /// Le restaurant d'où l'on vient (sa fiche), déjà choisi pour un nouveau
  /// moment ; un brouillon repris garde le sien.
  final LieuRestaurant? lieuPropose;

  BrouillonsLocaux get _brouillons => envois.brouillons;

  final _fin = Completer<ResultatCloche?>();

  static Future<ResultatCloche?> ouvrir(
    BuildContext context, {
    required SouvenirService souvenirService,
    required AbonnementService abonnementService,
    required CameraService camera,
    required EnvoiPublications envois,
    TableService? tableService,
    RechercheLieuService? rechercheLieuService,
    PositionService? positionService,
    DateTime Function()? maintenant,
    LieuRestaurant? lieuPropose,
  }) {
    final parcours = ParcoursCreation._(
      navigateur: Navigator.of(context),
      souvenirService: souvenirService,
      abonnementService: abonnementService,
      camera: camera,
      envois: envois,
      tableService: tableService,
      rechercheLieuService: rechercheLieuService,
      positionService: positionService,
      maintenant: maintenant,
      lieuPropose: lieuPropose,
    );
    unawaited(parcours._commencer(context));
    return parcours._fin.future;
  }

  /// [ouvrir], avec les services de l'app ([FournisseurServices]) : le
  /// « + » de la barre, ou « Ajouter mon moment ici » sur la fiche d'un
  /// restaurant ([lieuPropose]).
  static Future<ResultatCloche?> avecLesServices(
    BuildContext context, {
    LieuRestaurant? lieuPropose,
  }) {
    final services = FournisseurServices.of(context);
    return ouvrir(
      context,
      souvenirService: services.souvenirs,
      abonnementService: services.abonnements,
      camera: services.nouvelleCamera(),
      envois: services.envois,
      tableService: services.tables,
      rechercheLieuService: services.rechercheLieu,
      positionService: services.position,
      lieuPropose: lieuPropose,
    );
  }

  /// Rouvre [brouillon] directement, sans passer par la liste des
  /// brouillons : l'app avait été fermée en plein parcours. La création
  /// tenant sur un seul écran, [etape] ne change plus où elle rouvre.
  static Future<ResultatCloche?> reprendre(
    BuildContext context, {
    required Brouillon brouillon,
    required EtapeCreation etape,
    required SouvenirService souvenirService,
    required AbonnementService abonnementService,
    required CameraService camera,
    required EnvoiPublications envois,
    TableService? tableService,
    RechercheLieuService? rechercheLieuService,
    PositionService? positionService,
    DateTime Function()? maintenant,
  }) {
    final parcours = ParcoursCreation._(
      navigateur: Navigator.of(context),
      souvenirService: souvenirService,
      abonnementService: abonnementService,
      camera: camera,
      envois: envois,
      tableService: tableService,
      rechercheLieuService: rechercheLieuService,
      positionService: positionService,
      maintenant: maintenant,
    );
    parcours._ouvrir(brouillon: brouillon);
    return parcours._fin.future;
  }

  /// Les brouillons qui attendent d'être envoyés (« Envoyer dès que
  /// possible ») : ni proposés, ni comptés. File illisible : aucun.
  Future<Set<String>> _enAttente() async {
    try {
      return {for (final e in await envois.enAttenteDEnvoi()) e.brouillonId};
    } catch (e) {
      debugPrint('ParcoursCreation: file d\'envoi : $e');
      return {};
    }
  }

  /// « + » : la caméra, tout de suite, toujours ; les brouillons s'y
  /// retrouvent (« Brouillons · 2 » à la place de « Publier »). Pas de
  /// page entre deux, même avec plusieurs brouillons (décision du
  /// 2026-12-02) : on peut toujours commencer un moment.
  Future<void> _commencer(BuildContext context) async {
    var aReprendre = const <Brouillon>[];
    try {
      aReprendre = brouillonsAReprendre(
        await _brouillons.lister(),
        enAttente: await _enAttente(),
      );
    } catch (e) {
      // Sans eux, la caméra s'ouvre quand même : ils restent sur le
      // téléphone, « + » les retrouvera.
      debugPrint('ParcoursCreation: brouillons : $e');
    }
    if (!context.mounted) {
      _terminer(null);
      return;
    }
    _ouvrir(aReprendre: aReprendre);
  }

  void _terminer(ResultatCloche? resultat) {
    if (_fin.isCompleted) return;
    _fin.complete(resultat);
    // Sorti du parcours : plus de brouillon ouvert. Les écritures sont en
    // file : un parcours rouvert juste après marquera le sien ensuite.
    unawaited(
      _brouillons.fermerBrouillonOuvert().catchError((Object e) {
        debugPrint('ParcoursCreation: brouillon ouvert : $e');
      }),
    );
  }

  /// Si l'app est fermée maintenant, elle rouvrira ce brouillon là.
  void _marquer(Brouillon brouillon, EtapeCreation etape) => unawaited(
    _brouillons.marquerOuvert(brouillon.id, etape).catchError((Object e) {
      debugPrint('ParcoursCreation: brouillon ouvert : $e');
    }),
  );

  /// La caméra et la finalisation, en un seul écran. [brouillon] : celui
  /// que les photos rejoignent ; `null`, un nouveau moment, et
  /// [aReprendre] les autres moments en cours, à rouvrir sans quitter la
  /// caméra.
  void _ouvrir({Brouillon? brouillon, List<Brouillon> aReprendre = const []}) {
    if (brouillon != null) _marquer(brouillon, EtapeCreation.camera);
    final ecran = _EcranCreation(brouillon, aReprendre);
    navigateur
        .push<ResultatCloche>(
          // Le geste de l'iPhone (2026-12-07) : la caméra arrive de la
          // droite, et un glissement depuis le bord gauche revient en
          // arrière, comme la flèche. Seulement depuis le bord : ailleurs,
          // glisser reste aux emojis, à l'objectif, à l'éventail.
          CupertinoPageRoute<ResultatCloche>(
            builder: (_) => ListenableBuilder(
              listenable: ecran,
              builder: (_, _) => _finalisation(ecran),
            ),
          ),
        )
        .then((resultat) {
          ecran.dispose();
          _terminer(resultat);
        });
  }

  Widget _finalisation(_EcranCreation ecran) {
    final brouillon = ecran.brouillon;
    return EcranFinalisation(
      // Un autre brouillon repris : un écran neuf, sur la même caméra
      // (qui reste ouverte, voir [CameraService.fermer]).
      key: ValueKey(brouillon?.id),
      souvenirService: souvenirService,
      abonnementService: abonnementService,
      brouillons: _brouillons,
      brouillon: brouillon,
      lieuPropose: brouillon == null ? lieuPropose : null,
      envois: envois,
      tableService: tableService,
      rechercheLieuService: rechercheLieuService,
      positionService: positionService,
      maintenant: maintenant ?? DateTime.now,
      nombreBrouillons: brouillon == null ? ecran.aReprendre.length : 0,
      onBrouillons: () => _choisirBrouillon(ecran),
      camera: (pieces, brouillons, brouillon, surBrouillon) => EcranCamera(
        camera: camera,
        brouillons: brouillons,
        brouillon: brouillon,
        pieces: pieces,
        surBrouillon: (b) {
          surBrouillon(b);
          _marquer(b, EtapeCreation.camera);
        },
        positionService: positionService,
        maintenant: maintenant,
      ),
    );
  }

  /// « Brouillons · 2 » sur la caméra : la liste, par-dessus ; un
  /// brouillon choisi remplace le nouveau moment (encore sans photo).
  Future<void> _choisirBrouillon(_EcranCreation ecran) async {
    final choix = await ouvrirFeuilleBrouillons(
      navigateur.context,
      brouillons: _brouillons,
      aReprendre: ecran.aReprendre,
      maintenant: maintenant,
    );
    if (ecran.ferme) return;
    final brouillon = choix?.brouillon;
    if (brouillon != null) {
      _marquer(brouillon, EtapeCreation.camera);
      ecran.reprendre(brouillon);
      return;
    }
    // La corbeille a pu en supprimer : le compte suit.
    try {
      final restants = brouillonsAReprendre(
        await _brouillons.lister(),
        enAttente: await _enAttente(),
      );
      if (!ecran.ferme) ecran.aReprendre = restants;
    } catch (e) {
      debugPrint('ParcoursCreation: brouillons : $e');
    }
  }
}

/// Ce que montre l'écran de création : le brouillon ouvert (`null`, un
/// nouveau moment) et les autres moments en cours.
class _EcranCreation extends ChangeNotifier {
  _EcranCreation(this._brouillon, this._aReprendre);

  Brouillon? _brouillon;
  List<Brouillon> _aReprendre;
  var ferme = false;

  Brouillon? get brouillon => _brouillon;
  List<Brouillon> get aReprendre => _aReprendre;

  set aReprendre(List<Brouillon> liste) {
    _aReprendre = liste;
    notifyListeners();
  }

  void reprendre(Brouillon brouillon) {
    _brouillon = brouillon;
    _aReprendre = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    ferme = true;
    super.dispose();
  }
}
