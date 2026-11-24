import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'ecran_camera.dart';
import 'ecran_creation.dart';
import 'ecran_finalisation.dart';
import 'feuille_brouillons.dart';

/// Le parcours de création d'un moment : la caméra et la finalisation, en
/// un seul écran ([EcranCreation] : la finalisation monte par-dessus la
/// caméra et redescend vers elle, sur le même brouillon), puis la cloche
/// (ouverte par la finalisation).
///
/// Sans brouillon en cours, « + » ouvre directement la caméra. Sinon, il
/// propose d'abord « Brouillons » : en reprendre un (la caméra s'ouvre
/// avec ses photos) ou, en dernier, « Nouveau moment » — au plus
/// [nombreMaxBrouillons] brouillons.
///
/// [ouvrir] rend le [ResultatCloche] quand la cloche s'est refermée, ou
/// `null` si l'on est sorti avant (liste fermée, caméra fermée, « Plus
/// tard ») : le moment est alors gardé sur le téléphone.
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
    unawaited(parcours._commencer(context));
    return parcours._fin.future;
  }

  /// Rouvre [brouillon] directement à [etape], sans passer par la liste des
  /// brouillons : l'app avait été fermée en plein parcours.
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
    parcours._ouvrir(
      brouillon: brouillon,
      finalisation: etape == EtapeCreation.finalisation,
    );
    return parcours._fin.future;
  }

  /// La liste des brouillons s'il y en a, puis la caméra.
  Future<void> _commencer(BuildContext context) async {
    // La file d'envoi illisible : aucun brouillon n'est tenu pour « en
    // attente », ils comptent tous dans la limite.
    var enAttente = <String>{};
    try {
      enAttente = {
        for (final e in await envois.enAttenteDEnvoi()) e.brouillonId,
      };
    } catch (e) {
      debugPrint('ParcoursCreation: file d\'envoi : $e');
    }
    List<Brouillon> aReprendre;
    try {
      aReprendre = brouillonsAReprendre(
        await _brouillons.lister(),
        enAttente: enAttente,
      );
      final enTrop = brouillonsEnTrop(aReprendre);
      for (final b in enTrop) {
        await _brouillons.supprimerBrouillon(b.id);
      }
      if (enTrop.isNotEmpty) {
        aReprendre = aReprendre.sublist(0, nombreMaxBrouillons);
      }
    } catch (e) {
      // Sans savoir combien il y a de brouillons, pas de nouveau moment :
      // ce serait peut-être le quatrième.
      debugPrint('ParcoursCreation: brouillons : $e');
      if (context.mounted) afficherMessage(context, messageErreurGenerique);
      _terminer(null);
      return;
    }
    if (!context.mounted) {
      _terminer(null);
      return;
    }
    if (aReprendre.isEmpty) {
      _ouvrir();
      return;
    }
    final choix = await ouvrirFeuilleBrouillons(
      context,
      brouillons: _brouillons,
      aReprendre: aReprendre,
      maintenant: maintenant,
    );
    if (choix == null || !context.mounted) {
      _terminer(null);
      return;
    }
    _ouvrir(brouillon: choix.brouillon);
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
  /// que les photos rejoignent ; `null`, un nouveau moment. [finalisation] :
  /// l'app avait été fermée pendant la finalisation, elle s'ouvre là.
  void _ouvrir({Brouillon? brouillon, bool finalisation = false}) {
    if (brouillon != null) {
      _marquer(
        brouillon,
        finalisation ? EtapeCreation.finalisation : EtapeCreation.camera,
      );
    }
    navigateur
        .push<ResultatCloche>(
          MaterialPageRoute<ResultatCloche>(
            fullscreenDialog: true,
            builder: (_) => EcranCreation(
              brouillons: _brouillons,
              brouillon: brouillon,
              commencerParFinalisation: finalisation,
              surEtape: _marquer,
              camera:
                  ({
                    Brouillon? brouillon,
                    required ValueChanged<Brouillon> surBrouillon,
                    required ValueChanged<Brouillon> surContinuer,
                  }) => EcranCamera(
                    camera: camera,
                    brouillons: _brouillons,
                    brouillon: brouillon,
                    surBrouillon: surBrouillon,
                    positionService: positionService,
                    maintenant: maintenant,
                    surContinuer: surContinuer,
                  ),
              finalisation:
                  ({
                    required Brouillon brouillon,
                    required VoidCallback reprendrePhotos,
                  }) => EcranFinalisation(
                    souvenirService: souvenirService,
                    abonnementService: abonnementService,
                    brouillons: _brouillons,
                    brouillon: brouillon,
                    envois: envois,
                    tableService: tableService,
                    rechercheLieuService: rechercheLieuService,
                    positionService: positionService,
                    maintenant: maintenant ?? DateTime.now,
                    reprendrePhotos: reprendrePhotos,
                  ),
            ),
          ),
        )
        .then(_terminer);
  }
}
