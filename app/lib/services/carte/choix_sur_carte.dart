import 'dart:async';

import 'package:flutter/foundation.dart';

import '../position/position_service.dart';
import '../restaurants/lieu_restaurant.dart';
import '../restaurants/recherche_lieu_service.dart';
import '../souvenirs/precompletion_souvenir.dart' show aDistanceDesEndroits;
import 'lieu_carte.dart';

/// Là où une carte s'ouvre faute de mieux.
const departParDefaut = (latitude: 50.8467, longitude: 4.3525);

/// Là où s'ouvre la carte où l'on choisit un restaurant : l'endroit des
/// photos ([endroits]), sinon là où l'on est ([position], ou demandée au
/// téléphone et attendue un court instant), sinon le premier des [lieux]
/// qui a une position (le restaurant choisi, ceux proposés), sinon
/// [departParDefaut]. Tout de suite quand c'est connu, sans attendre.
FutureOr<Coordonnees> departChoixSurCarte({
  List<Coordonnees> endroits = const [],
  Coordonnees? position,
  PositionService? positionService,
  Iterable<LieuRestaurant> lieux = const [],
  Duration attente = const Duration(seconds: 4),
}) {
  final connu = endroits.firstOrNull ?? position;
  if (connu != null) return connu;
  Coordonnees repli() =>
      [
        for (final l in lieux)
          if ((l.latitude, l.longitude) case (final lat?, final lon?))
            (latitude: lat, longitude: lon),
      ].firstOrNull ??
      departParDefaut;
  final service = positionService;
  if (service == null) return repli();
  return service
      .positionActuelle()
      .timeout(attente, onTimeout: () => null)
      .then((ici) => ici ?? repli(), onError: (Object _) => repli());
}

/// La carte où l'on choisit un restaurant (« Où et quand », « Quel
/// restaurant ? »), sans la carte : ce qu'elle montre, quand elle le
/// demande, et le restaurant touché.
///
/// Comme le réseau étendu de l'Explorer : les lieux de la zone regardée,
/// élargie de moitié de chaque côté, sont demandés en une fois
/// ([RechercheLieuService.lieuxDansZone]) et redemandés seulement quand
/// on en sort ou qu'on change de cran de zoom (les groupes, comptés par
/// la base, dépendent du zoom : en zoomant, ils s'ouvrent) ; une réponse
/// dépassée par une demande plus récente est ignorée, un échec est
/// redemandé au mouvement suivant. Chaque réponse remplace la précédente
/// (rien ne s'empile). Ceux près des photos et celui déjà choisi restent
/// toujours, un par un.
class ChoixSurCarte extends ChangeNotifier {
  ChoixSurCarte({
    required this._recherche,
    this._endroits = const [],
    List<LieuRestaurant> proches = const [],
    LieuRestaurant? choisi,
  }) : _proches = [...proches, ?choisi],
       _touche = choisi;

  /// De plus loin (une région entière), rien n'est demandé : au zoom 12,
  /// Bruxelles compte 14 000 lieux, 860 ms pour la base (57 ms au zoom
  /// 13, mesuré le 2026-12-03).
  static const zoomMin = 13.0;

  final RechercheLieuService? _recherche;
  final List<Coordonnees> _endroits;
  final List<LieuRestaurant> _proches;

  List<LieuRestaurant> _deLaZone = const [];
  List<GroupeLieux> _groupes = const [];
  List<LieuRestaurant>? _lieux;
  ZoneCarte? _zoneDemandee;
  int? _zoomDemande;
  int _demande = 0;
  bool _chargement = false;
  double _zoom = 16;
  LieuRestaurant? _touche;
  bool _ferme = false;

  /// Ceux près des photos et celui déjà choisi, puis ceux de la zone,
  /// chacun une fois, avec leur distance aux endroits des photos.
  List<LieuRestaurant> get lieux => _lieux ??= () {
    final parCle = <String, LieuRestaurant>{};
    for (final l in [..._proches, ..._deLaZone]) {
      parCle.putIfAbsent(l.cle, () => l);
    }
    return [
      for (final l in parCle.values)
        _endroits.isEmpty ? l : aDistanceDesEndroits(l, _endroits),
    ];
  }();

  /// Les lieux trop serrés pour être montrés un par un : des bulles
  /// chiffrées ; en les touchant, la carte se rapproche.
  List<GroupeLieux> get groupes => _groupes;

  /// Le restaurant touché (au départ, celui déjà choisi).
  LieuRestaurant? get touche => _touche;

  /// Une demande est en route.
  bool get chargement => _chargement;

  /// Vue de trop loin pour demander les lieux : « rapprochez-vous ».
  bool get tropLoin => _zoom < zoomMin;

  /// La carte s'est arrêtée sur [zone], au zoom [zoom].
  void voirZone(ZoneCarte zone, double zoom) {
    final etaitTropLoin = tropLoin;
    _zoom = zoom;
    if (etaitTropLoin != tropLoin) _notifier();
    final recherche = _recherche;
    if (recherche == null || tropLoin) return;
    final cran = zoom.floor();
    final deja = _zoneDemandee;
    if (deja != null && deja.contientZone(zone) && cran == _zoomDemande) {
      return;
    }
    _charger(recherche, zone.elargie(0.5), cran);
  }

  Future<void> _charger(
    RechercheLieuService recherche,
    ZoneCarte zone,
    int zoom,
  ) async {
    final numero = ++_demande;
    _zoneDemandee = zone;
    _zoomDemande = zoom;
    _chargement = true;
    _notifier();
    try {
      final reponse = await recherche.lieuxDansZone(zone, zoom: zoom);
      if (_ferme || numero != _demande) return;
      _deLaZone = reponse.lieux;
      _groupes = reponse.groupes;
      _lieux = null;
    } catch (e) {
      debugPrint('ChoixSurCarte: zone : $e');
      // À redemander au prochain mouvement.
      if (numero == _demande) _zoneDemandee = null;
    } finally {
      if (!_ferme && numero == _demande) {
        _chargement = false;
        _notifier();
      }
    }
  }

  /// Un tap sur un lieu de la carte : il est touché ; `null` s'il n'est
  /// plus là.
  LieuRestaurant? toucherLieu(String cle) {
    _touche = lieux.where((l) => l.cle == cle).firstOrNull;
    _notifier();
    return _touche;
  }

  /// Un tap sur la carte, ailleurs que sur un lieu : plus rien de touché.
  void toucherCarte() {
    if (_touche == null) return;
    _touche = null;
    _notifier();
  }

  void _notifier() {
    if (!_ferme) notifyListeners();
  }

  @override
  void dispose() {
    _ferme = true;
    super.dispose();
  }
}
