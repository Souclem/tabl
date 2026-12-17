import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../theme/apparence.dart';
import 'calques_tables.dart';
import 'globe_libre.dart';
import 'projection_ciel.dart';
import 'reperes_tables.dart';

/// Permet au parent de déplacer la carte (recentrer sur ma position,
/// zoomer sur un lieu de la liste...) sans en connaître les détails.
class ControleurCarte {
  MapboxMap? _carte;

  /// Centrage demandé avant que la carte soit prête — la position arrive
  /// souvent avant elle, ou avant que son style soit chargé (un
  /// déplacement fait trop tôt est annulé par la mise en place de la vue
  /// initiale) : appliqué dès qu'elle l'est.
  CameraOptions? _enAttente;

  /// Un cadrage demandé avant que la carte soit prête, appliqué dès
  /// qu'elle l'est. Son centre seul, au zoom 12, perdait les restaurants
  /// d'une liste qui va de Liège à Santorin (2026-12-12).
  ({CoordinateBounds bornes, MbxEdgeInsets marges, double zoomMax})?
  _cadrageEnAttente;

  /// Sous la Constellation, la carte ne montre que son plan : aucun nom.
  bool _sansNoms = false;

  void _carteChargee(MapboxMap carte) {
    _carte = carte;
    final camera = _enAttente;
    final cadrage = _cadrageEnAttente;
    _enAttente = null;
    _cadrageEnAttente = null;
    if (cadrage != null) {
      carte
          .cameraForCoordinateBounds(
            cadrage.bornes,
            cadrage.marges,
            0,
            0,
            cadrage.zoomMax,
            null,
          )
          .then(carte.setCamera);
    } else if (camera != null) {
      carte.setCamera(camera);
    }
    // Un style rechargé remet ses noms : on les recache.
    if (_sansNoms) _montrerNoms(carte, false);
  }

  /// Pose la carte exactement là, sans animation (la Constellation y
  /// aligne son ciel) : [zoom] à l'échelle de Mapbox, rien autour.
  void placer(double latitude, double longitude, double zoom) {
    final camera = CameraOptions(
      center: Point(coordinates: Position(longitude, latitude)),
      zoom: zoom,
      bearing: 0,
      pitch: 0,
      padding: MbxEdgeInsets(top: 0, left: 0, bottom: 0, right: 0),
    );
    final carte = _carte;
    if (carte == null) {
      _enAttente = camera;
      _cadrageEnAttente = null;
      return;
    }
    carte.setCamera(camera);
  }

  /// Ce que montre la carte en ce moment : le point au milieu de l'écran
  /// et le zoom (à l'échelle de Mapbox) ; `null` tant qu'elle n'est pas
  /// prête. La Constellation s'ouvre exactement là.
  Future<({double latitude, double longitude, double zoom})?> vue() async {
    final carte = _carte;
    if (carte == null) return null;
    try {
      final etat = await carte.getCameraState();
      var centre = etat.center;
      // Avec une marge, le centre de la caméra n'est pas celui de l'écran.
      final m = etat.padding;
      if (m.top != 0 || m.bottom != 0 || m.left != 0 || m.right != 0) {
        final p = await carte.pixelForCoordinate(centre);
        centre = await carte.coordinateForPixel(
          ScreenCoordinate(
            x: p.x + (m.right - m.left) / 2,
            y: p.y + (m.bottom - m.top) / 2,
          ),
        );
      }
      return (
        latitude: centre.coordinates.lat.toDouble(),
        longitude: centre.coordinates.lng.toDouble(),
        zoom: etat.zoom,
      );
    } catch (e) {
      debugPrint('ControleurCarte : vue : $e');
      return null;
    }
  }

  /// Où tombe un endroit à l'écran, d'après Mapbox (pour les essais).
  @visibleForTesting
  Future<Offset?> pixel(double latitude, double longitude) async {
    final p = await _carte?.pixelForCoordinate(
      Point(coordinates: Position(longitude, latitude)),
    );
    return p == null ? null : Offset(p.x, p.y);
  }

  /// Cache (ou remontre) tous les noms du style : rues, villes, commerces.
  /// Nos propres couches (« tabl-… ») ne sont pas touchées.
  void montrerNoms(bool visibles) {
    _sansNoms = !visibles;
    final carte = _carte;
    if (carte != null) _montrerNoms(carte, visibles);
  }

  static Future<void> _montrerNoms(MapboxMap carte, bool visibles) async {
    try {
      final couches = await carte.getStyleLayers();
      for (final c in couches) {
        if (c == null || c.type != 'symbol' || c.id.startsWith('tabl-')) {
          continue;
        }
        await carte.setStyleLayerProperty(
          c.id,
          'visibility',
          visibles ? 'visible' : 'none',
        );
      }
    } catch (e) {
      debugPrint('ControleurCarte : noms : $e');
    }
  }

  /// Déplace la carte (sans changer le zoom) pour amener ce point à
  /// [hauteur] (fraction depuis le haut de la carte, 0,5 = au centre).
  Future<void> amenerA(
    double latitude,
    double longitude, {
    required double hauteur,
  }) async {
    final carte = _carte;
    if (carte == null) return;
    final camera = await carte.getCameraState();
    final zone = await carte.coordinateBoundsForCamera(
      CameraOptions(center: camera.center, zoom: camera.zoom),
    );
    final hauteurZone =
        zone.northeast.coordinates.lat - zone.southwest.coordinates.lat;
    await carte.easeTo(
      CameraOptions(
        center: Point(
          coordinates: Position(
            longitude,
            latitude - hauteurZone * (0.5 - hauteur),
          ),
        ),
      ),
      MapAnimationOptions(duration: 400),
    );
  }

  /// Cadre la carte sur une zone (une ville), avec un peu d'air autour
  /// et de la place pour ce qui flotte en haut ([haut]) et en bas
  /// ([bas]). Jamais plus près que [zoomMax] : une ville d'une seule
  /// adresse ne se voit pas à l'échelle d'une rue.
  Future<void> cadrer({
    required double sud,
    required double ouest,
    required double nord,
    required double est,
    double haut = 0,
    double bas = 0,
    double zoomMax = 14,
  }) async {
    final carte = _carte;
    final bornes = CoordinateBounds(
      southwest: Point(coordinates: Position(ouest, sud)),
      northeast: Point(coordinates: Position(est, nord)),
      infiniteBounds: false,
    );
    final marges = MbxEdgeInsets(
      top: haut + 40,
      left: 40,
      bottom: bas + 40,
      right: 40,
    );
    if (carte == null) {
      _cadrageEnAttente = (bornes: bornes, marges: marges, zoomMax: zoomMax);
      _enAttente = null;
      return;
    }
    final camera = await carte.cameraForCoordinateBounds(
      bornes,
      marges,
      0,
      0,
      zoomMax,
      null,
    );
    await carte.flyTo(camera, MapAnimationOptions(duration: 900));
  }

  Future<void> centrerSur(
    double latitude,
    double longitude, {
    double zoom = 14,
  }) async {
    final carte = _carte;
    if (carte == null) {
      _enAttente = CameraOptions(
        center: Point(coordinates: Position(longitude, latitude)),
        zoom: zoom,
      );
      _cadrageEnAttente = null;
      return;
    }
    await carte.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(longitude, latitude)),
        zoom: zoom,
        bearing: 0,
      ),
      MapAnimationOptions(duration: 900),
    );
  }
}

/// Le style de carte propre à Tabl (« nuit dorée »), publié dans Mapbox
/// Studio. Sa source est versionnée dans `design/style_carte_tabl.json` :
/// une modification faite dans Studio doit y être recopiée.
/// Une couleur dans une expression Mapbox : le style attend une chaîne
/// (« rgba(…) »), pas l'entier ARGB des propriétés simples.
String _rgba(Color c) {
  int canal(double v) => (v * 255).round();
  return 'rgba(${canal(c.r)}, ${canal(c.g)}, ${canal(c.b)}, ${c.a.toStringAsFixed(3)})';
}

const styleCarteTabl = 'mapbox://styles/clemlon/cmvfdwxja009q01pl6rox6613';

/// La carte Mapbox de Tabl : globe 3D au dézoom, notre style sans les
/// commerces de Mapbox (seuls nos lieux ressortent), ma position et une
/// boussole.
///
/// En sombre, notre style de Mapbox Studio ; en clair ([clair]), le style
/// « Standard » de Mapbox, de jour, sans ses commerces (maquette de
/// Martin : terre beige, routes blanches, eau bleue).
///
/// Les lieux proches à l'écran se regroupent en une bulle qui dit
/// combien ils sont : « 42 » sur une ville vue de loin, puis « 3 », « 2 »,
/// « 5 » par quartier en zoomant ; un tap sur une bulle zoome juste
/// assez pour l'ouvrir. De près, chaque lieu est un point de la couleur
/// de sa tuile (propriété `teinte` : nuit, braise, ivoire, ou gris et plus
/// petit pour le seul réseau étendu), avec sa
/// note dans une pastille de la même couleur (`etiquette`) ; le lieu
/// choisi grossit, cerclé d'accent (`choisi`). Le regroupement est celui de Mapbox : il suit la
/// distance à l'écran, pas les frontières, et vaut partout dans le
/// monde. Un point marqué `repere` (l'endroit d'une photo) est un rond
/// clair cerclé d'accent, qu'on ne touche pas.
///
/// La carte où l'on choisit un restaurant (teinte `choix`) suit la charte :
/// un point de l'accent cerclé de papier, son nom (`nom`) centré dans une
/// pastille de papier au-dessus ; celui qu'on a touché passe à l'accent,
/// comme une pastille choisie ; ses groupes sont des bulles de l'accent.
///
/// Composant pur : reçoit les lieux déjà choisis (au format GeoJSON) et
/// renvoie le tap sur un lieu ([onTapLieu], avec sa clé), la zone
/// visible après chaque déplacement ([onZoneVisible]) et le début et la
/// fin d'un déplacement au doigt ([onDeplacement]).
class TablCarteMapbox extends StatefulWidget {
  const TablCarteMapbox({
    super.key,
    required this.geojsonLieux,
    required this.latitudeInitiale,
    required this.longitudeInitiale,
    required this.zoomInitial,
    required this.onTapLieu,
    required this.onZoneVisible,
    this.onTapCarte,
    this.onDeplacement,
    this.controleur,
    this.margeBas = 0,
    this.avecMaPosition = true,
    this.dansUneFeuille = false,
    this.entreeDouce = false,
    this.tables,
    required this.clair,
  });

  /// Aucun point.
  static const geojsonVide = '{"type":"FeatureCollection","features":[]}';

  /// La carte des tables (l'Explorer) : son propre fond et ses repères,
  /// placés par l'écran à chaque mouvement, au lieu des points de
  /// [geojsonLieux] (ignorés) et du style [clair].
  final CarteTables? tables;

  /// Le style clair (voir plus haut) ; sinon, celui de nuit. Toujours
  /// dit par l'écran (l'Explorer suit l'apparence, `!c.estSombre` ; la
  /// carte où l'on choisit un restaurant est toujours claire) : une carte
  /// de nuit par défaut dans l'app de jour rendait ses points invisibles
  /// (sombres sur sombre).
  final bool clair;

  final String geojsonLieux;
  final double latitudeInitiale;
  final double longitudeInitiale;
  final double zoomInitial;
  final ValueChanged<String> onTapLieu;

  /// (sud, ouest, nord, est, zoom).
  final void Function(
    double sud,
    double ouest,
    double nord,
    double est,
    double zoom,
  )
  onZoneVisible;

  final ControleurCarte? controleur;

  /// Tap sur la carte, hors des lieux (ferme ce qui est ouvert).
  final VoidCallback? onTapCarte;

  /// `true` quand on se met à déplacer la carte du doigt, `false` quand
  /// elle s'est arrêtée, élan compris. Les mouvements que l'app commande
  /// (recentrer, aller vers une ville) ne comptent pas.
  final ValueChanged<bool>? onDeplacement;

  /// Hauteur occupée en bas par ce qui flotte au-dessus de la carte (la
  /// barre de navigation) : le logo et la mention « i » de Mapbox, qui
  /// doivent rester visibles, sont remontés d'autant.
  final double margeBas;

  /// Le point animé de ma position.
  final bool avecMaPosition;

  /// Posée dans une feuille qu'on peut faire glisser : la carte garde
  /// pour elle les gestes qui la touchent (sinon glisser vers le bas
  /// fermerait la feuille au lieu de déplacer la carte).
  final bool dansUneFeuille;

  /// S'ouvre en douceur : cachée le temps de dessiner ses rues, puis elle
  /// apparaît en fondu en descendant d'un cran vers [zoomInitial] (rien
  /// d'animé quand on a réduit les animations). Sinon, elle se montre
  /// telle qu'elle se dessine.
  final bool entreeDouce;

  @override
  State<TablCarteMapbox> createState() => _TablCarteMapboxState();
}

class _TablCarteMapboxState extends State<TablCarteMapbox>
    with SingleTickerProviderStateMixin {
  static const _source = 'tabl-lieux';
  static const _coucheGroupes = 'tabl-groupes';
  static const _coucheNombres = 'tabl-groupes-nombres';
  static const _coucheLieux = 'tabl-lieux-points';
  static const _coucheToucher = 'tabl-lieux-toucher';
  static const _coucheHalo = 'tabl-lieux-halo';
  static const _coucheMoi = 'tabl-lieux-moi';
  static const _coucheNotes = 'tabl-lieux-notes';
  static const _coucheNoms = 'tabl-lieux-noms';
  static const _coucheRepere = 'tabl-repere';

  /// Distance à l'écran (pt) sous laquelle des lieux se regroupent.
  static const _rayonGroupes = 46.0;

  /// Au-delà de ce zoom (quelques rues), plus aucun regroupement : chaque
  /// restaurant a son point.
  static const _zoomMaxGroupes = 14.0;

  /// Les polices du style de Tabl (les seules que Mapbox lui sert).
  static const _police = ['DIN Pro Medium', 'Arial Unicode MS Regular'];

  /// En deçà, pas de notes : des points seulement.
  static const _zoomNotes = 13.5;

  /// En deçà, les restaurants à choisir sans leur nom : des points.
  static const _zoomNoms = 14.5;

  /// L'entrée douce part de si loin, et dure tant.
  static const _reculEntree = 1.0;
  static const _dureeEntree = Duration(milliseconds: 900);
  static const _dureeFondu = Duration(milliseconds: 450);

  /// Un groupe : formé par Mapbox (`point_count`), ou déjà compté par la
  /// base (`nombre`, la carte où l'on choisit un restaurant : elle ne
  /// charge pas tous les lieux).
  static const List<Object> _estUnGroupe = [
    'any',
    ['has', 'point_count'],
    ['has', 'nombre'],
  ];
  static const List<Object> _estUnLieu = [
    'all',
    [
      '!',
      ['has', 'point_count'],
    ],
    [
      '!',
      ['has', 'nombre'],
    ],
    [
      '!',
      ['has', 'repere'],
    ],
  ];

  /// Combien de lieux dans un groupe : ceux comptés par la base, en
  /// additionnant ceux que Mapbox regroupe encore (voir la source).
  static const List<Object> _nombre = [
    'coalesce',
    ['get', 'nombre'],
    ['get', 'point_count'],
  ];
  static const List<Object> _estChoisi = [
    'all',
    _estUnLieu,
    ['has', 'choisi'],
  ];
  static const List<Object> _aUneNote = [
    'all',
    _estUnLieu,
    ['has', 'etiquette'],
  ];
  static const List<Object> _estUnRepere = ['has', 'repere'];

  /// Un restaurant à choisir (teinte `choix`), son nom au-dessus.
  static const List<Object> _aUnNom = [
    'all',
    _estUnLieu,
    ['has', 'nom'],
  ];
  static const List<Object> _estAChoisir = [
    '==',
    ['get', 'teinte'],
    'choix',
  ];

  /// Un groupe de restaurants à choisir : compté par la base (teinte
  /// `choix`), ou formé par Mapbox avec eux (`choix` vaut 1, voir la
  /// source).
  static const List<Object> _groupeAChoisir = [
    'any',
    _estAChoisir,
    [
      '==',
      ['get', 'choix'],
      1,
    ],
  ];

  static const List<Object> _choisiExpression = [
    'to-boolean',
    ['get', 'choisi'],
  ];

  MapboxMap? _carte;
  bool _styleCharge = false;
  Timer? _attenteCamera;

  /// La carte des tables : son style, écrit dans un fichier que Mapbox
  /// charge (`null` tant qu'il ne l'est pas), ses repères, et la taille de
  /// la carte.
  String? _uriTables;
  CalquesTables? _calques;
  ValueListenable<CalqueTables>? _calqueEcoute;
  bool _interactionsTables = false;
  ui.Size _taille = ui.Size.zero;

  /// L'entrée douce, décidée au premier dessin ; la carte se montre une
  /// fois ses rues dessinées (ou, au plus tard, après [_attenteEntree]).
  bool? _entree;
  bool _ruesDessinees = false;
  bool _montree = false;
  Timer? _attenteEntree;

  /// Les doigts posés sur la carte : la caméra qui bouge alors, c'est
  /// qu'on la déplace (et non l'app qui la recentre).
  int _doigts = 0;
  bool _enDeplacement = false;
  Timer? _finDeplacement;

  /// Position de départ, créée une seule fois : un nouvel objet à chaque
  /// reconstruction pourrait ramener la carte à son point de départ et
  /// annuler un zoom ou un recentrage.
  late final _vueInitiale = CameraViewportState(
    center: Point(
      coordinates: Position(widget.longitudeInitiale, widget.latitudeInitiale),
    ),
    zoom: widget.zoomInitial - (_entree == true ? _reculEntree : 0),
  );

  @override
  void initState() {
    super.initState();
    if (widget.tables case final tables?) {
      _fichierStyle(tables.style).then((uri) {
        if (mounted) setState(() => _uriTables = uri);
      });
    }
  }

  @override
  void dispose() {
    _attenteCamera?.cancel();
    _finDeplacement?.cancel();
    _roule.dispose();
    _attenteEntree?.cancel();
    _calqueEcoute?.removeListener(_calqueChange);
    super.dispose();
  }

  /// Le style de la carte des tables, dans un fichier (Mapbox charge un
  /// style par son adresse dès la création de la carte, sans passer par
  /// le sien).
  static Future<String> _fichierStyle(String style) async {
    final dossier = await getTemporaryDirectory();
    final fichier = File(
      '${dossier.path}/carte_tables_${style.hashCode.toUnsigned(32)}.json',
    );
    if (!await fichier.exists()) await fichier.writeAsString(style);
    return Uri.file(fichier.path).toString();
  }

  void _calqueChange() {
    final calque = _calqueEcoute?.value;
    if (calque != null) _calques?.montrer(calque);
  }

  void _ecouterCalque(ValueListenable<CalqueTables>? calque) {
    if (identical(calque, _calqueEcoute)) return;
    _calqueEcoute?.removeListener(_calqueChange);
    _calqueEcoute = calque?..addListener(_calqueChange);
  }

  // --- La Terre ronde de la vue Moi, qu'on fait rouler (voir [GlobeLibre]).

  /// En deçà de ce zoom, on voit la Terre ronde : un doigt la fait rouler.
  static const _zoomGlobe = 3.5;

  /// Un doigt qui bouge moins que ça touche, il ne fait pas rouler.
  static const _seuilGlisser = 8.0;

  final _globe = GlobeLibre();
  late final Ticker _roule = createTicker(_rouler);
  Duration _rouleAvant = Duration.zero;
  bool _globeLibre = false;
  CameraCarte? _camera;

  /// Le doigt qui la fait rouler, et d'où il est parti ; `null` s'il n'y en
  /// a pas, ou s'ils sont deux (ils zooment, par Mapbox).
  ({int doigt, Offset depart})? _prise;
  bool _tenu = false;
  VelocityTracker? _elan;

  void _suivreGlobe(CameraCarte c) {
    _camera = c;
    final libre = widget.tables?.nuit != null && c.zoom < _zoomGlobe;
    if (libre == _globeLibre) return;
    _globeLibre = libre;
    _carte?.gestures.updateSettings(
      GesturesSettings(scrollEnabled: !libre, quickZoomEnabled: !libre),
    );
    if (!libre) _arreterGlobe();
  }

  void _arreterGlobe() {
    _prise = null;
    _tenu = false;
    if (_roule.isActive) _roule.stop();
  }

  /// Où sont les doigts, et leur plus grand écart depuis que la Terre ne
  /// peut plus rapetisser.
  final _positions = <int, Offset>{};
  double? _ecartAuBout;

  void _eloigner() {
    final camera = _camera;
    if (!_globeLibre || _positions.length != 2 || camera == null) return;
    if (camera.zoom > zoomMinAtteint(camera) + 0.03) {
      _ecartAuBout = null;
      return;
    }
    final [a, b] = _positions.values.toList();
    final ecart = math.max(1.0, (a - b).distance);
    final depuis = _ecartAuBout = math.max(_ecartAuBout ?? 0, ecart);
    widget.tables?.onEloigner?.call(math.log(depuis / ecart) / math.ln2);
  }

  void _doigtPose(PointerDownEvent e) {
    _doigts++;
    _positions[e.pointer] = e.position;
    _arreterGlobe();
    if (!_globeLibre || _doigts > 1) return;
    _prise = (doigt: e.pointer, depart: e.position);
    _elan = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);
  }

  void _doigtGlisse(PointerMoveEvent e) {
    _positions[e.pointer] = e.position;
    _eloigner();
    final prise = _prise, camera = _camera;
    if (prise == null || camera == null || prise.doigt != e.pointer) return;
    _elan?.addPosition(e.timeStamp, e.position);
    if (!_tenu) {
      if ((e.position - prise.depart).distance < _seuilGlisser) return;
      _tenu = true;
      _globe.saisir((
        latitude: camera.latitude,
        longitude: camera.longitude,
        cap: camera.cap,
      ));
      _rouleAvant = Duration.zero;
      _roule.start();
      return;
    }
    _globe.glisser(e.delta.dx, e.delta.dy, ProjectionCiel(camera).rayon);
  }

  void _rouler(Duration ecoule) {
    final camera = _camera, carte = _carte;
    if (camera == null || carte == null) return _arreterGlobe();
    final dt = ((ecoule - _rouleAvant).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _rouleAvant = ecoule;
    final (:visee, :bouge) = _globe.avancer(
      dt,
      ProjectionCiel(camera).rayon,
      tenu: _tenu,
    );
    carte.setCamera(
      CameraOptions(
        center: Point(coordinates: Position(visee.longitude, visee.latitude)),
        bearing: visee.cap,
      ),
    );
    if (!_tenu && !bouge) _arreterGlobe();
  }

  /// De près, ou hors de la vue Moi, le nord revient en haut.
  void _redresser() {
    final c = _camera;
    if (c == null || c.cap.abs() < 0.1 || _globeLibre || _doigts > 0) return;
    _carte?.easeTo(
      CameraOptions(bearing: 0),
      MapAnimationOptions(duration: 450),
    );
  }

  /// Dit à l'écran ce que regarde la carte des tables.
  void _direCamera(CameraState camera) {
    final tables = widget.tables;
    if (tables == null || _taille.isEmpty) return;
    final CameraCarte vue = (
      latitude: camera.center.coordinates.lat.toDouble(),
      longitude: camera.center.coordinates.lng.toDouble(),
      zoom: camera.zoom,
      largeur: _taille.width,
      hauteur: _taille.height,
      margeHaut: camera.padding.top,
      margeBas: camera.padding.bottom,
      margeGauche: camera.padding.left,
      margeDroite: camera.padding.right,
      cap: camera.bearing > 180 ? camera.bearing - 360 : camera.bearing,
    );
    _suivreGlobe(vue);
    tables.onCamera(vue);
  }

  /// La carte des tables : ses textures, ses repères, et ce qu'on y touche.
  Future<void> _installerTables(MapboxMap carte, CarteTables tables) async {
    final calques = _calques ??= CalquesTables(carte);
    await calques.installer(tables);
    _ecouterCalque(tables.calque);
    if (!_interactionsTables) {
      _interactionsTables = true;
      carte.addInteraction(
        TapInteraction.onMap((_) => widget.onTapCarte?.call()),
      );
      carte.addInteraction(
        TapInteraction(FeaturesetDescriptor(layerId: coucheReperes), (
          repere,
          _,
        ) {
          final p = repere.properties;
          if (p['genre'] == 'e' && p['cle'] is String) {
            widget.onTapLieu(p['cle'] as String);
          } else if (p['id'] is String) {
            widget.tables?.onTapBulle(p['id'] as String);
          }
        }),
      );
      carte.addInteraction(
        TapInteraction(FeaturesetDescriptor(layerId: coucheCibles), (cible, _) {
          final id = cible.properties['id'];
          if (id is String) widget.tables?.onTapBulle(id);
        }),
      );
    }
    _styleCharge = true;
    widget.controleur?._carteChargee(carte);
    try {
      _direCamera(await carte.getCameraState());
    } catch (e) {
      debugPrint('TablCarteMapbox: caméra : $e');
    }
    _signalerZone();
  }

  /// Les rues dessinées et nos couches posées : la carte se montre, en
  /// descendant vers [TablCarteMapbox.zoomInitial].
  void _entrerSiPrete() {
    final carte = _carte;
    if (_montree || carte == null || !_styleCharge || !_ruesDessinees) return;
    _attenteEntree?.cancel();
    setState(() => _montree = true);
    carte.easeTo(
      CameraOptions(zoom: widget.zoomInitial),
      MapAnimationOptions(duration: _dureeEntree.inMilliseconds),
    );
  }

  /// La zone visible est signalée après chaque mouvement de caméra, une
  /// fois la carte immobile depuis un court instant. Pas l'événement
  /// "idle" de Mapbox : le halo animé de ma position fait redessiner la
  /// carte en continu, elle n'est alors jamais considérée comme au repos.
  void _cameraBouge() {
    _attenteCamera?.cancel();
    _attenteCamera = Timer(const Duration(milliseconds: 300), () {
      _redresser();
      _signalerZone();
    });
    if (_doigts > 0 && !_enDeplacement) {
      _enDeplacement = true;
      widget.onDeplacement?.call(true);
    }
    if (_enDeplacement) _attendreFinDeplacement();
  }

  void _doigtLeve(PointerEvent e) {
    if (_doigts > 0) _doigts--;
    _positions.remove(e.pointer);
    if (_ecartAuBout != null) {
      _ecartAuBout = null;
      widget.tables?.onEloignerFini?.call();
    }
    if (_tenu && _prise?.doigt == e.pointer) {
      final v = _elan?.getVelocity().pixelsPerSecond ?? Offset.zero;
      _globe.lacher(v.dx, v.dy);
      _tenu = false;
      _prise = null;
    }
    if (_enDeplacement) _attendreFinDeplacement();
  }

  /// Le déplacement est fini quand plus aucun doigt ne touche la carte et
  /// que la caméra ne bouge plus depuis un court instant (l'élan d'un
  /// balayage la fait encore glisser).
  void _attendreFinDeplacement() {
    _finDeplacement?.cancel();
    _finDeplacement = Timer(const Duration(milliseconds: 450), () {
      if (_doigts > 0 || !_enDeplacement) return;
      _enDeplacement = false;
      widget.onDeplacement?.call(false);
    });
  }

  Future<void> _creee(MapboxMap carte) async {
    _carte = carte;

    await carte.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
    // Toujours le nord en haut, à plat : on se repère d'un coup d'œil,
    // et la boussole devient inutile.
    // Dans une feuille, un toucher choisit tout de suite : sans double
    // toucher pour zoomer, la carte n'attend plus de savoir si un second
    // arrive (une demi-seconde de retard sur chaque restaurant touché).
    // On zoome en pinçant.
    await carte.gestures.updateSettings(
      GesturesSettings(
        rotateEnabled: false,
        pitchEnabled: false,
        doubleTapToZoomInEnabled: !widget.dansUneFeuille,
      ),
    );
    await carte.compass.updateSettings(CompassSettings(enabled: false));
    await carte.location.updateSettings(
      LocationComponentSettings(
        enabled: widget.avecMaPosition,
        pulsingEnabled: true,
        pulsingColor: _palette.accent.toARGB32(),
        showAccuracyRing: false,
      ),
    );
    await carte.logo.updateSettings(
      LogoSettings(marginBottom: widget.margeBas + 8),
    );
    // Le « i » de Mapbox à côté de son logo, en bas à gauche : le coin
    // droit reste aux boutons de l'écran.
    await carte.attribution.updateSettings(
      AttributionSettings(
        position: OrnamentPosition.BOTTOM_LEFT,
        marginLeft: 96,
        marginBottom: widget.margeBas + 8,
      ),
    );
  }

  PaletteExplorer get _palette =>
      widget.clair ? PaletteExplorer.charte : PaletteExplorer.nuit;

  /// La couleur d'un lieu, d'après sa `teinte`.
  List<Object> get _couleurTeinte => [
    'match',
    ['get', 'teinte'],
    'tresBienNote',
    _rgba(_palette.tuileTresBienNote),
    'vous',
    _rgba(_palette.tuileVous),
    'etendu',
    _rgba(_palette.tuileEtendu),
    'choix',
    _rgba(_palette.pointChoix),
    _rgba(_palette.tuileCercle),
  ];

  /// Le style « Standard », de jour et sans ses commerces.
  Future<void> _reglerStyleClair(MapboxMap carte) async {
    const reglages = {
      'lightPreset': 'day',
      'theme': 'faded',
      'showPointOfInterestLabels': false,
      'showTransitLabels': false,
      'show3dObjects': false,
    };
    for (final MapEntry(:key, :value) in reglages.entries) {
      try {
        await carte.setStyleImportConfigProperty('basemap', key, value);
      } catch (e) {
        debugPrint('TablCarteMapbox: réglage $key : $e');
      }
    }
  }

  /// Les pastilles des notes, une par teinte, et celles des noms à
  /// choisir (papier, ou l'accent pour celui qu'on a touché).
  Future<void> _ajouterPastilles(MapboxMap carte) async {
    final teintes = {
      'cercle': _palette.tuileCercle,
      'tresBienNote': _palette.tuileTresBienNote,
      'vous': _palette.tuileVous,
      'etendu': _palette.pastilleEtendu,
    };
    for (final MapEntry(key: teinte, value: couleur) in teintes.entries) {
      await _ajouterPastille(
        carte,
        'tabl-pastille-$teinte',
        fond: couleur,
        contour: teinte == 'vous' && _palette.contourVous.a > 0
            ? _palette.contourVous
            : null,
      );
    }
    await _ajouterPastille(
      carte,
      'tabl-pastille-nom',
      fond: _palette.pastilleNom,
      contour: _palette.contourPastilleNom,
      epaisseur: 1,
      ombre: _palette.ombrePastille,
    );
    await _ajouterPastille(
      carte,
      'tabl-pastille-nom-choisi',
      fond: _palette.pastilleNomChoisi,
      ombre: _palette.ombrePastille,
    );
  }

  /// Une pastille : un rectangle arrondi dessiné ici (une ombre dessous,
  /// s'il en a une), étiré par Mapbox autour du texte. Sa zone de texte
  /// est au milieu, à égale distance des bords : le texte y est centré.
  Future<void> _ajouterPastille(
    MapboxMap carte,
    String id, {
    required Color fond,
    Color? contour,
    double epaisseur = 1.4,
    Color? ombre,
  }) async {
    const echelle = 3.0;
    const largeur = 38.0;
    const hauteur = 24.0;
    // La place de l'ombre autour (elle compte dans la place que prend la
    // pastille : petite, pour laisser voir plus de noms).
    final marge = ombre == null ? 1.0 : 4.0;
    final enregistreur = ui.PictureRecorder();
    final toile = Canvas(enregistreur)..scale(echelle);
    final forme = RRect.fromRectAndRadius(
      Rect.fromLTWH(marge, marge, largeur, hauteur),
      const Radius.circular(12),
    );
    if (ombre != null) {
      toile.drawRRect(
        forme.shift(const Offset(0, 1.2)),
        Paint()
          ..color = ombre
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.3),
      );
    }
    toile.drawRRect(forme, Paint()..color = fond);
    if (contour != null) {
      toile.drawRRect(
        forme.deflate(epaisseur / 2),
        Paint()
          ..color = contour
          ..style = PaintingStyle.stroke
          ..strokeWidth = epaisseur,
      );
    }
    final image = await enregistreur.endRecording().toImage(
      ((largeur + 2 * marge) * echelle).round(),
      ((hauteur + 2 * marge) * echelle).round(),
    );
    try {
      await carte.addImage(
        id,
        echelle,
        await StyleImage.fromImage(image),
        // En pixels de l'image (dessinée à l'échelle 3).
        stretchX: [
          ImageStretches(
            first: (marge + 13) * echelle,
            second: (marge + largeur - 13) * echelle,
          ),
        ],
        stretchY: [
          ImageStretches(
            first: (marge + 10) * echelle,
            second: (marge + hauteur - 10) * echelle,
          ),
        ],
        content: ImageContent(
          left: (marge + 9) * echelle,
          top: (marge + 3) * echelle,
          right: (marge + largeur - 9) * echelle,
          bottom: (marge + hauteur - 3) * echelle,
        ),
      );
    } catch (e) {
      debugPrint('TablCarteMapbox: pastille $id : $e');
    }
  }

  /// Nos couches sont en train d'être posées sur le style.
  bool _enInstallation = false;

  Future<void> _styleChargeListener(StyleLoadedEventData evenement) async {
    if (_enInstallation) return;
    _enInstallation = true;
    try {
      await _installerCouches();
    } finally {
      _enInstallation = false;
    }
  }

  Future<void> _installerCouches() async {
    final carte = _carte;
    if (carte == null) return;
    if (widget.tables case final tables?) {
      await _installerTables(carte, tables);
      return;
    }
    // Le même style peut se dire chargé deux fois : nos couches y sont
    // déjà (les ajouter de nouveau levait « Source already exists »).
    // Un autre style, lui, arrive sans elles.
    try {
      if (await carte.styleSourceExists(_source)) return;
    } catch (e) {
      debugPrint('TablCarteMapbox: source : $e');
    }
    if (widget.clair) await _reglerStyleClair(carte);
    await _ajouterPastilles(carte);
    await carte.addSource(
      GeoJsonSource(
        id: _source,
        cluster: true,
        clusterRadius: _rayonGroupes,
        clusterMaxZoom: _zoomMaxGroupes,
        // Un groupe de Mapbox additionne ce qu'il contient : un lieu
        // compte pour un, un groupe de la base pour son `nombre`.
        clusterProperties: {
          'nombre': [
            '+',
            [
              'coalesce',
              ['get', 'nombre'],
              1,
            ],
          ],
          // 1 s'il réunit des restaurants à choisir : une bulle de
          // l'accent.
          'choix': [
            'max',
            ['case', _estAChoisir, 1, 0],
          ],
        },
      ),
    );

    // Les groupes : une bulle pleine, plus grande quand ils sont nombreux,
    // et leur nombre au centre.
    await carte.addLayer(
      CircleLayer(
        id: _coucheGroupes,
        sourceId: _source,
        filter: _estUnGroupe,
        circleColorExpression: [
          'case',
          _groupeAChoisir,
          _rgba(_palette.groupeChoix),
          _rgba(_palette.groupe),
        ],
        circleRadiusExpression: [
          'step',
          _nombre,
          14.0,
          10,
          17.0,
          50,
          21.0,
          200,
          26.0,
        ],
        circleStrokeColorExpression: [
          'case',
          _groupeAChoisir,
          _rgba(_palette.groupeChoixContour),
          _rgba(_palette.groupeContour),
        ],
        circleStrokeWidthExpression: ['case', _groupeAChoisir, 2.0, 1.2],
      ),
    );
    await carte.addLayer(
      SymbolLayer(
        id: _coucheNombres,
        sourceId: _source,
        filter: _estUnGroupe,
        // « 1 234 » ferait déborder la bulle : « 1 k » au-delà de mille.
        textFieldExpression: [
          'case',
          ['>=', _nombre, 1000],
          [
            'concat',
            [
              'to-string',
              [
                'floor',
                ['/', _nombre, 1000],
              ],
            ],
            ' k',
          ],
          ['to-string', _nombre],
        ],
        textFont: _police,
        textSizeExpression: ['step', _nombre, 12.5, 50, 14.0, 200, 16.0],
        textColorExpression: [
          'case',
          _groupeAChoisir,
          _rgba(_palette.groupeChoixTexte),
          _rgba(_palette.groupeTexte),
        ],
        textAllowOverlap: true,
        textIgnorePlacement: true,
      ),
    );

    // L'endroit d'une photo : un rond clair cerclé d'accent, sous les lieux.
    await carte.addLayer(
      CircleLayer(
        id: _coucheRepere,
        sourceId: _source,
        filter: _estUnRepere,
        circleColor: _palette.repere.toARGB32(),
        circleRadius: 7.0,
        circleStrokeColor: _palette.accent.toARGB32(),
        circleStrokeWidth: 3.0,
      ),
    );

    // Le lieu choisi : un halo d'accent derrière son point.
    await carte.addLayer(
      CircleLayer(
        id: _coucheHalo,
        sourceId: _source,
        filter: _estChoisi,
        circleColor: _palette.accent.withValues(alpha: 0.28).toARGB32(),
        circleRadius: 17.0,
        circleBlur: 0.6,
      ),
    );

    // J'y suis allé : un anneau autour du point, quelle que soit sa
    // couleur (très bien noté et où je suis allé se voient ensemble).
    await carte.addLayer(
      CircleLayer(
        id: _coucheMoi,
        sourceId: _source,
        filter: [
          'all',
          _estUnLieu,
          ['has', 'moi'],
        ],
        // Le rond lui-même, transparent : seul son trait se voit.
        circleColor: Colors.transparent.toARGB32(),
        circleRadiusExpression: [
          'case',
          _choisiExpression,
          11.0,
          [
            '==',
            ['get', 'teinte'],
            'etendu',
          ],
          7.0,
          8.0,
        ],
        circleStrokeColor: _palette.anneauMoi.toARGB32(),
        circleStrokeWidth: 2.0,
      ),
    );

    // Un lieu seul : un point de la couleur de sa tuile, plus gros et
    // cerclé d'accent s'il est choisi.
    await carte.addLayer(
      CircleLayer(
        id: _coucheLieux,
        sourceId: _source,
        filter: _estUnLieu,
        circleColorExpression: _couleurTeinte,
        // Le réseau étendu, plus petit : il passe après mes abonnements.
        circleRadiusExpression: [
          'case',
          _choisiExpression,
          7.5,
          [
            '==',
            ['get', 'teinte'],
            'etendu',
          ],
          4.0,
          5.0,
        ],
        // Choisi : cerclé d'accent ; à choisir, déjà de l'accent : cerclé
        // de papier, plus large.
        circleStrokeColorExpression: [
          'case',
          [
            'all',
            _choisiExpression,
            ['!', _estAChoisir],
          ],
          _rgba(_palette.accent),
          _rgba(_palette.contourPoint),
        ],
        circleStrokeWidthExpression: [
          'case',
          _choisiExpression,
          3.0,
          _estAChoisir,
          2.0,
          1.6,
        ],
      ),
    );

    // De près, sa note dans une pastille de la même couleur, posée
    // au-dessus du point. Le texte se place, la pastille l'entoure : sans
    // décalage à elle, il est centré dedans.
    await carte.addLayer(
      SymbolLayer(
        id: _coucheNotes,
        sourceId: _source,
        filter: _aUneNote,
        minZoom: _zoomNotes,
        textFieldExpression: ['get', 'etiquette'],
        textFont: _police,
        textSize: 13.0,
        textColorExpression: [
          'match',
          ['get', 'teinte'],
          'tresBienNote',
          _rgba(_palette.texteSurTuile('tresBienNote')),
          'vous',
          _rgba(_palette.texteSurTuile('vous')),
          'etendu',
          _rgba(_palette.texteSurTuile('etendu')),
          _rgba(_palette.texteSurTuile('cercle')),
        ],
        textAnchor: TextAnchor.BOTTOM,
        textOffset: [0, -1.35],
        iconImageExpression: [
          'concat',
          'tabl-pastille-',
          ['get', 'teinte'],
        ],
        iconTextFit: IconTextFit.BOTH,
        iconTextFitPadding: [4, 9, 4, 9],
      ),
    );

    // Un restaurant à choisir : son nom centré dans sa pastille, posée
    // au-dessus du point ; celui qu'on a touché passe devant les autres.
    await carte.addLayer(
      SymbolLayer(
        id: _coucheNoms,
        sourceId: _source,
        filter: _aUnNom,
        minZoom: _zoomNoms,
        symbolSortKeyExpression: ['case', _choisiExpression, 0, 1],
        textFieldExpression: ['get', 'nom'],
        textFont: _police,
        textSize: 12.5,
        textMaxWidth: 10.0,
        textColorExpression: [
          'case',
          _choisiExpression,
          _rgba(_palette.texteNomChoisi),
          _rgba(_palette.texteNom),
        ],
        textAnchor: TextAnchor.BOTTOM,
        // Celui qu'on a touché a un point plus gros : sa pastille monte
        // d'autant.
        textOffsetExpression: [
          'case',
          _choisiExpression,
          [
            'literal',
            [0.0, -1.75],
          ],
          [
            'literal',
            [0.0, -1.4],
          ],
        ],
        iconImageExpression: [
          'case',
          _choisiExpression,
          'tabl-pastille-nom-choisi',
          'tabl-pastille-nom',
        ],
        iconTextFit: IconTextFit.BOTH,
        iconTextFitPadding: [4, 9, 4, 9],
        iconPadding: 0,
      ),
    );

    // Un point est petit : on le touche dans un rond plus large,
    // invisible.
    await carte.addLayer(
      CircleLayer(
        id: _coucheToucher,
        sourceId: _source,
        filter: _estUnLieu,
        // Presque transparent : Mapbox ne touche pas un rond invisible.
        circleColor: const Color(0x03FFFFFF).toARGB32(),
        circleRadius: 18.0,
      ),
    );

    carte.addInteraction(
      TapInteraction.onMap((_) => widget.onTapCarte?.call()),
    );
    for (final couche in [_coucheNotes, _coucheNoms, _coucheToucher]) {
      carte.addInteraction(
        TapInteraction(FeaturesetDescriptor(layerId: couche), (lieu, _) {
          final cle = lieu.properties['cle'];
          if (cle is String) widget.onTapLieu(cle);
        }),
      );
    }
    for (final couche in [_coucheGroupes, _coucheNombres]) {
      carte.addInteraction(
        TapInteraction(
          FeaturesetDescriptor(layerId: couche),
          (groupe, _) => _ouvrirGroupe(groupe),
        ),
      );
    }

    _styleCharge = true;
    widget.controleur?._carteChargee(carte);
    _mettreAJour(widget.geojsonLieux);
    if (_entree == true) {
      // Les lieux de l'arrivée, demandés pendant qu'elle descend : là, il
      // n'y a plus rien à recharger.
      _signalerZone(zoomArrivee: widget.zoomInitial);
      _attenteEntree = Timer(const Duration(milliseconds: 1600), () {
        _ruesDessinees = true;
        _entrerSiPrete();
      });
      _entrerSiPrete();
    } else {
      _signalerZone();
    }
  }

  /// Zoome sur le groupe touché, juste assez pour qu'il s'ouvre (le zoom
  /// que Mapbox indique ; deux crans de plus s'il ne le dit pas, ou pour
  /// un groupe compté par la base : elle le redécoupe au nouveau zoom).
  Future<void> _ouvrirGroupe(FeaturesetFeature groupe) async {
    final carte = _carte;
    final coordonnees = groupe.geometry['coordinates'];
    if (carte == null || coordonnees is! List || coordonnees.length < 2) {
      return;
    }
    final camera = await carte.getCameraState();
    var zoom = camera.zoom + 2;
    if (groupe.properties.containsKey('point_count')) {
      try {
        final ouverture = await carte.getGeoJsonClusterExpansionZoom(_source, {
          'type': 'Feature',
          'geometry': groupe.geometry,
          'properties': groupe.properties,
        });
        zoom = double.tryParse(ouverture.value ?? '') ?? zoom;
      } catch (e) {
        debugPrint('TablCarteMapbox: ouverture du groupe : $e');
      }
    }
    await carte.easeTo(
      CameraOptions(
        center: Point(
          coordinates: Position(coordonnees[0] as num, coordonnees[1] as num),
        ),
        zoom: zoom,
      ),
      MapAnimationOptions(duration: 450),
    );
  }

  /// [zoomArrivee] : la zone qu'elle montrera à ce zoom (l'entrée douce
  /// y descend), plutôt que celle d'à présent.
  Future<void> _signalerZone({double? zoomArrivee}) async {
    final carte = _carte;
    if (carte == null) return;
    final camera = await carte.getCameraState();
    final zoom = zoomArrivee ?? camera.zoom;
    final zone = await carte.coordinateBoundsForCamera(
      CameraOptions(
        center: camera.center,
        zoom: zoom,
        bearing: camera.bearing,
        pitch: camera.pitch,
      ),
    );
    widget.onZoneVisible(
      zone.southwest.coordinates.lat.toDouble(),
      zone.southwest.coordinates.lng.toDouble(),
      zone.northeast.coordinates.lat.toDouble(),
      zone.northeast.coordinates.lng.toDouble(),
      zoom,
    );
  }

  String get _styleUri => widget.clair ? MapboxStyles.STANDARD : styleCarteTabl;

  @override
  void didUpdateWidget(TablCarteMapbox ancien) {
    super.didUpdateWidget(ancien);
    if (widget.tables case final tables?) {
      final avant = ancien.tables;
      if (avant?.style != tables.style) {
        _styleCharge = false;
        _fichierStyle(tables.style).then((uri) {
          if (!mounted) return;
          if (_uriTables == null) {
            setState(() => _uriTables = uri);
          } else {
            _uriTables = uri;
            _carte?.loadStyleURI(uri);
          }
        });
        return;
      }
      if (!_styleCharge) return;
      _ecouterCalque(tables.calque);
      _calques?.donnees(tables);
      if (_camera case final c? when avant?.nuit != tables.nuit) {
        _suivreGlobe(c);
        _redresser();
      }
      return;
    }
    if (ancien.clair != widget.clair) {
      _styleCharge = false;
      _carte?.loadStyleURI(_styleUri);
      return;
    }
    if (!_styleCharge) return;
    if (ancien.geojsonLieux != widget.geojsonLieux) {
      _mettreAJour(widget.geojsonLieux);
    }
  }

  /// Mapbox refait les groupes lui-même à chaque nouvelle donnée.
  Future<void> _mettreAJour(String geojson) async {
    final source = await _carte?.getSource(_source);
    if (source is GeoJsonSource) await source.updateGeoJSON(geojson);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tables != null && _uriTables == null) {
      return ColoredBox(color: widget.tables!.fond.terre);
    }
    final entree = _entree ??=
        widget.entreeDouce && !MediaQuery.disableAnimationsOf(context);
    // Compter les doigts n'arrête aucun geste : la carte les reçoit
    // toujours.
    final carte = Listener(
      onPointerDown: _doigtPose,
      onPointerMove: _doigtGlisse,
      onPointerUp: _doigtLeve,
      onPointerCancel: _doigtLeve,
      child: MapWidget(
        key: const ValueKey('tabl-carte'),
        styleUri: _uriTables ?? _styleUri,
        viewport: _vueInitiale,
        onMapCreated: _creee,
        onStyleLoadedListener: _styleChargeListener,
        onMapLoadedListener: entree
            ? (_) {
                _ruesDessinees = true;
                _entrerSiPrete();
              }
            : null,
        onCameraChangeListener: (evenement) {
          _cameraBouge();
          _direCamera(evenement.cameraState);
        },
        gestureRecognizers: widget.dansUneFeuille
            ? {Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new)}
            : null,
      ),
    );
    final mesuree = LayoutBuilder(
      builder: (context, contraintes) {
        _taille = contraintes.biggest;
        return carte;
      },
    );
    if (!entree) return mesuree;
    // Un voile de la couleur de la carte, qui s'efface quand elle est
    // prête (la vue de Mapbox elle-même n'est jamais rendue transparente).
    return Stack(
      fit: StackFit.expand,
      children: [
        mesuree,
        IgnorePointer(
          ignoring: _montree,
          child: AnimatedOpacity(
            opacity: _montree ? 0 : 1,
            duration: _dureeFondu,
            curve: Curves.easeOut,
            child: ColoredBox(color: _palette.attenteCarte),
          ),
        ),
      ],
    );
  }
}
