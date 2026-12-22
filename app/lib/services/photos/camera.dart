import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Le flash du téléphone.
enum ModeFlash { auto, active, desactive }

/// L'objectif qui filme : l'objectif principal à l'arrière, le grand angle
/// (l'ultra grand angle de l'iPhone, « 0,5 »), ou la caméra de devant.
enum ObjectifCamera {
  principal,
  grandAngle,
  selfie;

  /// La caméra de devant n'a pas de flash : le bouton disparaît.
  bool get aUnFlash => this != ObjectifCamera.selfie;
}

/// Les objectifs du sélecteur sous le viseur (« 0,5 » puis « 1 »), dans
/// l'ordre ; vide quand il n'y a rien à choisir (pas de grand angle, ou
/// en selfie).
List<ObjectifCamera> objectifsDuSelecteur(
  Set<ObjectifCamera> disponibles,
  ObjectifCamera actuel,
) {
  if (actuel == ObjectifCamera.selfie ||
      !disponibles.contains(ObjectifCamera.grandAngle) ||
      !disponibles.contains(ObjectifCamera.principal)) {
    return const [];
  }
  return const [ObjectifCamera.grandAngle, ObjectifCamera.principal];
}

/// Ce que dit le sélecteur, comme l'appareil photo de l'iPhone : « 0,5 »
/// et « 1 », celui qui filme suivi de « × ».
String libelleObjectif(ObjectifCamera objectif, {required bool choisi}) {
  final valeur = objectif == ObjectifCamera.grandAngle ? '0,5' : '1';
  return choisi ? '$valeur×' : valeur;
}

/// Retourner la caméra : vers le selfie, et du selfie vers l'objectif
/// principal (jamais vers le grand angle).
ObjectifCamera objectifRetourne(ObjectifCamera actuel) =>
    actuel == ObjectifCamera.selfie
    ? ObjectifCamera.principal
    : ObjectifCamera.selfie;

/// Où en est la caméra : l'écran choisit quoi montrer d'après cet état.
enum EtatCamera {
  /// Pas démarrée, ou libérée (arrière-plan, écran quitté).
  eteinte,

  /// En train de s'ouvrir (autorisation demandée, viseur en préparation).
  demarrage,

  /// Le viseur tourne : on peut prendre une photo.
  prete,

  /// L'utilisateur a refusé l'accès à la caméra.
  refusee,

  /// Pas de caméra utilisable (appareil sans caméra, erreur matérielle).
  indisponible,
}

/// Une photo prise avec la caméra de l'app, avec l'heure de la prise
/// (c'est elle qui date le repas, pas un EXIF qu'on ne relit pas).
typedef PhotoPrise = ({Uint8List octets, DateTime priseLe});

/// La caméra en direct de l'écran de création. Injectable : l'écran reçoit
/// un [CameraService], la vraie caméra en production (`CameraServiceAppareil`)
/// et [FausseCamera] dans les tests.
///
/// Ne dépend pas du micro : aucune vidéo, aucun son.
abstract interface class CameraService {
  /// L'état courant ; l'écran s'y abonne pour redessiner.
  ValueListenable<EtatCamera> get etat;

  /// Le flash choisi (gardé d'une ouverture à l'autre).
  ModeFlash get flash;

  /// L'objectif qui filme. Chaque ouverture de la caméra repart sur
  /// l'objectif principal (on photographie l'assiette) ; il est gardé
  /// quand l'app revient au premier plan.
  ObjectifCamera get objectif;

  /// Les objectifs de ce téléphone ; connus une fois la caméra prête
  /// (vide avant).
  Set<ObjectifCamera> get objectifs;

  /// Ouvre la caméra et la garde ouverte tant que l'écran ne l'a pas
  /// fermée : libérée quand l'app perd le focus
  /// (`AppLifecycleState.inactive`), relancée à la reprise. Sans effet si
  /// déjà démarrée, sinon de compter un écran de plus.
  Future<void> demarrer();

  /// Un écran n'en a plus besoin. Le dernier la libère pour de bon : plus
  /// de relance. Un écran qui en remplace un autre (changer de brouillon)
  /// démarre avant que l'ancien ne ferme : la caméra reste ouverte.
  Future<void> fermer();

  Future<void> definirFlash(ModeFlash mode);

  /// Passe à [objectif] : la caméra se rouvre dessus (le viseur s'éteint
  /// un instant). Sans effet s'il n'existe pas sur ce téléphone. S'il ne
  /// s'ouvre pas, retour à l'objectif principal.
  Future<void> choisirObjectif(ObjectifCamera objectif);

  /// Prend une photo ; `null` si la caméra n'est pas prête, déjà occupée
  /// ou en échec.
  Future<PhotoPrise?> prendrePhoto();

  /// Le viseur en direct, qui remplit sa place (rogné sur les bords si
  /// la forme diffère) ; vide tant que la caméra n'est pas prête.
  Widget apercu();
}

/// Le cycle de vie commun à toute caméra : ouvertures et fermetures
/// jouées l'une après l'autre (jamais deux à la fois), libération dès que
/// l'app devient inactive, relance à la reprise. Les classes filles ne
/// décrivent que le matériel.
abstract class CameraDeBase
    with WidgetsBindingObserver
    implements CameraService {
  final _etat = ValueNotifier(EtatCamera.eteinte);
  ModeFlash _flash = ModeFlash.auto;
  ObjectifCamera _objectif = ObjectifCamera.principal;
  var _voulue = false;
  var _aRelancer = false;

  /// Les écrans qui l'ont démarrée sans l'avoir encore fermée.
  var _ecrans = 0;
  Future<void> _file = Future.value();

  @override
  ValueListenable<EtatCamera> get etat => _etat;

  @override
  ModeFlash get flash => _flash;

  @override
  ObjectifCamera get objectif => _objectif;

  /// Ouvre le matériel sur [objectif]. Renvoie l'état atteint :
  /// [EtatCamera.prete], [EtatCamera.refusee] ou [EtatCamera.indisponible].
  @protected
  Future<EtatCamera> ouvrirMateriel(ModeFlash flash, ObjectifCamera objectif);

  @protected
  Future<void> fermerMateriel();

  @protected
  Future<void> appliquerFlash(ModeFlash mode);

  @protected
  Future<PhotoPrise?> declencherMateriel();

  @override
  Future<void> demarrer() {
    _ecrans++;
    if (_voulue) return _file;
    _voulue = true;
    _objectif = ObjectifCamera.principal;
    WidgetsBinding.instance.addObserver(this);
    return _enchainer(_ouvrir);
  }

  @override
  Future<void> fermer() {
    if (_ecrans > 1) {
      _ecrans--;
      return _file;
    }
    _ecrans = 0;
    _voulue = false;
    _aRelancer = false;
    WidgetsBinding.instance.removeObserver(this);
    return _enchainer(_eteindre);
  }

  @override
  Future<void> definirFlash(ModeFlash mode) {
    _flash = mode;
    return _enchainer(() async {
      if (_etat.value == EtatCamera.prete) await appliquerFlash(mode);
    });
  }

  @override
  Future<void> choisirObjectif(ObjectifCamera objectif) {
    if (objectif == _objectif || !objectifs.contains(objectif)) return _file;
    _objectif = objectif;
    return _enchainer(() async {
      // Pas encore ouverte (ou libérée) : la prochaine ouverture le prend.
      if (_etat.value != EtatCamera.prete) return;
      await _eteindre();
      await _ouvrir();
      if (_etat.value == EtatCamera.indisponible &&
          _objectif != ObjectifCamera.principal) {
        _objectif = ObjectifCamera.principal;
        _etat.value = EtatCamera.eteinte;
        await _ouvrir();
      }
    });
  }

  @override
  Future<PhotoPrise?> prendrePhoto() async {
    if (_etat.value != EtatCamera.prete) return null;
    try {
      return await declencherMateriel();
    } catch (_) {
      return null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      surCycleDeVie(state);

  /// Libère à `inactive` (la caméra ne doit pas rester prise quand l'app
  /// n'a plus le focus) et relance à `resumed`.
  void surCycleDeVie(AppLifecycleState etatApp) {
    if (!_voulue) return;
    switch (etatApp) {
      case AppLifecycleState.inactive:
        // Même si l'ouverture n'a pas encore commencé (file d'attente).
        _aRelancer =
            _aRelancer ||
            (_etat.value != EtatCamera.refusee &&
                _etat.value != EtatCamera.indisponible);
        unawaited(_enchainer(_eteindre));
      case AppLifecycleState.resumed:
        if (!_aRelancer) return;
        _aRelancer = false;
        unawaited(
          _enchainer(() async {
            if (_voulue && _etat.value == EtatCamera.eteinte) await _ouvrir();
          }),
        );
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _enchainer(Future<void> Function() action) {
    final suite = _file.then((_) => action());
    _file = suite.catchError((Object _) {});
    return suite;
  }

  Future<void> _ouvrir() async {
    if (!_voulue || _etat.value == EtatCamera.prete) return;
    _etat.value = EtatCamera.demarrage;
    try {
      final atteint = await ouvrirMateriel(_flash, _objectif);
      if (_voulue) {
        _etat.value = atteint;
      } else {
        await fermerMateriel();
        _etat.value = EtatCamera.eteinte;
      }
    } catch (_) {
      _etat.value = EtatCamera.indisponible;
    }
  }

  Future<void> _eteindre() async {
    // Un refus ou une panne restent affichés : ce n'est pas la reprise
    // de l'app qui les règle.
    if (_etat.value != EtatCamera.prete &&
        _etat.value != EtatCamera.demarrage) {
      return;
    }
    try {
      await fermerMateriel();
    } finally {
      _etat.value = EtatCamera.eteinte;
    }
  }
}

/// Une caméra pour les tests : pas de matériel, des compteurs pour
/// vérifier ce que l'écran a demandé.
class FausseCamera extends CameraDeBase {
  FausseCamera({
    this.etatAtteint = EtatCamera.prete,
    Uint8List? octetsPhoto,
    this.delaiOuverture = Duration.zero,
    this.objectifsDisponibles = const {ObjectifCamera.principal},
    this.objectifsEnPanne = const {},
    DateTime Function()? maintenant,
  }) : octetsPhoto =
           octetsPhoto ?? Uint8List.fromList(const [0xFF, 0xD8, 0xFF]),
       _maintenant = maintenant ?? DateTime.now;

  /// Ce que l'ouverture donne : [EtatCamera.refusee] pour simuler un refus.
  EtatCamera etatAtteint;
  Uint8List octetsPhoto;
  Duration delaiOuverture;

  /// Les objectifs du téléphone simulé.
  Set<ObjectifCamera> objectifsDisponibles;

  /// Ceux qui refusent de s'ouvrir ([EtatCamera.indisponible]).
  Set<ObjectifCamera> objectifsEnPanne;
  final DateTime Function() _maintenant;

  var ouvertures = 0;
  var fermetures = 0;
  final photosPrises = <PhotoPrise>[];
  final flashsAppliques = <ModeFlash>[];

  /// L'objectif de chaque ouverture, dans l'ordre.
  final objectifsOuverts = <ObjectifCamera>[];

  /// La caméra est-elle ouverte en ce moment (côté matériel simulé) ?
  var ouverte = false;

  @override
  Set<ObjectifCamera> get objectifs => objectifsDisponibles;

  @override
  Future<EtatCamera> ouvrirMateriel(
    ModeFlash flash,
    ObjectifCamera objectif,
  ) async {
    ouvertures++;
    objectifsOuverts.add(objectif);
    if (delaiOuverture > Duration.zero) {
      await Future<void>.delayed(delaiOuverture);
    }
    if (objectifsEnPanne.contains(objectif)) return EtatCamera.indisponible;
    if (etatAtteint == EtatCamera.prete) {
      ouverte = true;
      flashsAppliques.add(flash);
    }
    return etatAtteint;
  }

  @override
  Future<void> fermerMateriel() async {
    fermetures++;
    ouverte = false;
  }

  @override
  Future<void> appliquerFlash(ModeFlash mode) async =>
      flashsAppliques.add(mode);

  @override
  Future<PhotoPrise?> declencherMateriel() async {
    final photo = (octets: octetsPhoto, priseLe: _maintenant());
    photosPrises.add(photo);
    return photo;
  }

  @override
  Widget apercu() => const SizedBox.expand(key: Key('apercu_fausse_camera'));
}
