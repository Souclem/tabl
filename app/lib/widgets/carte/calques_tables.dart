import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../theme/carte_tables.dart';
import 'fondu_reperes.dart';
import 'reperes_tables.dart';
import 'style_fond_carte.dart';

/// Ce que la carte des tables reçoit de l'écran : son fond, ses repères
/// (qui changent à chaque mouvement, [calque]), ses lumières et ses pays
/// (qui changent avec les tables), et de quoi dire ce qu'elle regarde
/// ([onCamera]) ou ce qu'on y touche ([onTapBulle]).
class CarteTables {
  const CarteTables({
    required this.style,
    required this.fond,
    required this.calque,
    required this.texteVu,
    required this.texteNouveau,
    required this.onCamera,
    required this.onTapBulle,
    this.lumieres = geojsonVide,
    this.pays = const [],
    this.nuit,
    this.onEloigner,
    this.onEloignerFini,
  });

  static const geojsonVide = '{"type":"FeatureCollection","features":[]}';

  /// Le style Mapbox ([styleFondCarte] et [couchesTables]).
  final String style;
  final PaletteFond fond;
  final ValueListenable<CalqueTables> calque;
  final String texteVu;
  final String texteNouveau;

  /// De loin, vue Amis : les tables en points, d'où part la lumière.
  final String lumieres;

  /// La vue Moi : quand on s'éloigne, la nuit tombe sur la carte, qui
  /// devient une Terre ronde sous les étoiles de [TablCielDeNuit].
  /// Nuit noire en deçà de `pleine` (zoom), plus rien au-delà de `finie` ;
  /// `null` : jamais.
  final NuitCarte? nuit;

  /// Les codes ISO des pays où il y a des tables : leur contour.
  final List<String> pays;

  /// La caméra a bougé : son centre, son zoom, ses marges, et la taille
  /// de la carte.
  final void Function(CameraCarte camera) onCamera;

  /// Une bulle (ou un pays) touchée, par son identifiant.
  final ValueChanged<String> onTapBulle;

  /// La Terre est déjà toute petite et les doigts pincent encore : de
  /// combien de niveaux de zoom ; puis ils se lèvent.
  final ValueChanged<double>? onEloigner;
  final VoidCallback? onEloignerFini;
}

/// Entre quels zooms la nuit tombe sur la carte.
typedef NuitCarte = ({double pleine, double finie});

/// Ce que regarde la carte.
typedef CameraCarte = ({
  double latitude,
  double longitude,
  double zoom,
  double largeur,
  double hauteur,
  double margeHaut,
  double margeBas,
  double margeGauche,
  double margeDroite,

  /// La direction vers le haut de l'écran, en degrés (0 : le nord).
  double cap,
});

const _sourceReperes = 'tables-reperes';
const _sourceLumieres = 'tables-lumieres';
const coucheReperes = 'tables-reperes';
const coucheCibles = 'tables-cibles';
const _coucheContour = 'tables-contour';

/// Le style complet de la carte des tables : le fond, nos lumières sous
/// ses noms, puis nos repères.
String styleCarteTables(PaletteFond fond, {String langue = 'fr'}) {
  final style = jsonDecode(styleFondCarte(fond, langue: langue)) as Map;
  final r = ReperesTables.of(sombre: fond.sombre);
  Map<String, Object> source([Map<String, Object> plus = const {}]) => {
    'type': 'geojson',
    'data': jsonDecode(CarteTables.geojsonVide) as Object,
    ...plus,
  };
  (style['sources'] as Map<String, dynamic>).addAll(<String, Object>{
    _sourceReperes: source(),
    // Des tables à quelques points l'une de l'autre ne font qu'une
    // lumière, un peu plus vive : jamais une tache.
    _sourceLumieres: source({
      'cluster': true,
      'clusterRadius': 5,
      'clusterMaxZoom': 6,
    }),
  });
  final couches = style['layers'] as List;
  final premiersNoms = couches.indexWhere(
    (c) => (c as Map)['type'] == 'symbol',
  );
  couches
    ..insertAll(
      premiersNoms < 0 ? couches.length : premiersNoms,
      _couchesDeLoin(r, fond),
    )
    ..addAll(_couchesNuit())
    ..addAll(_couchesReperes());
  // Autour de la Terre ronde, le noir de l'espace.
  style['fog'] = {
    'range': [2, 12],
    'color': _rgba(NuitDuCiel.eau),
    'high-color': _rgba(NuitDuCiel.espaceHaut),
    'space-color': _rgba(NuitDuCiel.espaceMilieu),
    'horizon-blend': 0.01,
    'star-intensity': 0,
  };
  return jsonEncode(style);
}

List<Object> _zoom(Map<double, Object> paliers, {double? exposant}) => [
  'interpolate',
  exposant == null ? ['linear'] : ['exponential', exposant],
  ['zoom'],
  for (final e in paliers.entries) ...[e.key, e.value],
];

/// Ce qu'on voit de loin (niveaux Monde et Pays) : la lumière de mes amis
/// et le contour des pays où il y a des tables.
List<Map<String, Object>> _couchesDeLoin(ReperesTables r, PaletteFond fond) {
  // La lumière s'éteint quand les bulles arrivent (niveau Pays).
  List<Object> eteinte(Object force) => _zoom({3.0: force, 5.2: 0});

  // Combien de tables dans une lumière, en puissances de deux.
  const combien = [
    'log2',
    [
      '+',
      1,
      [
        'coalesce',
        ['get', 'point_count'],
        1,
      ],
    ],
  ];
  // De 0 (une table) à 1 (une centaine).
  const beaucoup = [
    'min',
    1,
    ['/', combien, 7],
  ];
  // La lumière suit l'échelle de la carte : tout dézoomé, un petit point ;
  // en se rapprochant, elle grandit et les endroits se séparent.
  List<Object> rayon(double part, {double auMoins = 0}) {
    List<Object> a(double echelle) => [
      'max',
      auMoins,
      [
        '*',
        part * echelle,
        [
          '+',
          3.8,
          ['*', 0.4, combien],
        ],
      ],
    ];
    return _zoom({
      0.0: a(math.pow(2, -0.5).toDouble()),
      6.0: a(math.pow(2, 2.5).toDouble()),
    }, exposant: math.sqrt2);
  }

  Map<String, Object> lumiere(
    String nom,
    Color couleur,
    Object rayon,
    Object force,
  ) => {
    'id': 'tables-lumiere-$nom',
    'type': 'circle',
    'source': _sourceLumieres,
    'maxzoom': 5.4,
    'paint': {
      'circle-color': _rgba(couleur),
      'circle-radius': rayon,
      'circle-blur': 1,
      'circle-opacity': eteinte(force),
      'circle-pitch-alignment': 'map',
    },
  };

  return [
    // Là où mes amis ont mangé : un souffle, une lueur, et un cœur vif qui
    // dit « ici ».
    lumiere('souffle', r.lumiere, rayon(1.9), r.forceSouffle),
    lumiere('lueur', r.lumiere, rayon(1.35), [
      '*',
      r.forceLueur,
      [
        '+',
        0.62,
        ['*', 0.38, beaucoup],
      ],
    ]),
    lumiere('coeur', r.coeurLumiere, rayon(0.6, auMoins: 3.2), [
      '+',
      0.72,
      ['*', 0.28, beaucoup],
    ]),
    // Un seul contour, autour des pays où il y a des tables. Sa couleur est
    // opaque : transparente, elle se doublait à chaque angle du tracé.
    {
      'id': _coucheContour,
      'type': 'line',
      'source': sourcePays,
      'source-layer': 'country_boundaries',
      'maxzoom': 7.4,
      'filter': _filtrePays(const []),
      'layout': {'line-join': 'round', 'line-cap': 'round'},
      'paint': {
        'line-color': _rgba(Color.alphaBlend(r.contourPays, fond.terre)),
        'line-width': 1.3,
        'line-opacity': _zoom({0: 1, 6.6: 1, 7.4: 0}),
      },
    },
  ];
}

/// La nuit de la vue Moi, par-dessus toute la carte, ses noms compris : la
/// mer, les terres, leurs côtes, et les pays où j'ai mangé, qui prennent
/// la lumière. Éteinte au départ ; [CalquesTables] l'allume : chaque
/// couche a sa force vue de l'espace, puis juste avant que le jour revienne.
const _nuitTerre = 'tables-nuit-terre';
const _nuitPays = 'tables-nuit-pays';
const _nuitPaysLueur = 'tables-nuit-pays-lueur';
const _nuitPaysTrait = 'tables-nuit-pays-trait';
const _forcesNuit = <String, (String, double, double)>{
  _nuitTerre: ('background-opacity', 1, 1),
  'tables-nuit-eau': ('fill-opacity', 1, 1),
  _nuitPays: ('fill-opacity', 0.62, 0.16),
  'tables-nuit-cote-lueur': ('line-opacity', 0.20, 0.05),
  'tables-nuit-cote': ('line-opacity', 0.45, 0.18),
  'tables-nuit-frontieres': ('line-opacity', 0.20, 0.20),
  'tables-nuit-routes-lueur': ('line-opacity', 0, 0.06),
  'tables-nuit-routes': ('line-opacity', 0, 0.21),
  _nuitPaysLueur: ('line-opacity', 0.13, 0.09),
  _nuitPaysTrait: ('line-opacity', 0.30, 0.34),
};

/// La Terre entière, jamais une bille.
const zoomMinGlobe = 0.6;

/// Là où la Terre s'arrête vraiment de rapetisser : Mapbox ne descend pas
/// non plus sous le zoom où son monde à plat remplit l'écran (0,77 pour
/// 874 points de haut, mesuré).
double zoomMinAtteint(CameraCarte c) => math.max(
  zoomMinGlobe,
  math.log(math.max(c.hauteur, c.largeur) / 512) / math.ln2,
);

/// Les noms du fond, éteints la nuit : la carte ne les dessine plus en
/// deçà de ce zoom.
const _zoomNomsDuSoir = 8.4;

List<Map<String, Object>> _couchesNuit() {
  Map<String, Object> couche(
    String id,
    String type, {
    String? source,
    String? couche,
    List<Object>? filtre,
    required Map<String, Object> peinture,
  }) => {
    'id': id,
    'type': type,
    'source': ?source,
    'source-layer': ?couche,
    'filter': ?filtre,
    if (type == 'line') 'layout': {'line-join': 'round', 'line-cap': 'round'},
    'paint': {
      ...peinture,
      _forcesNuit[id]!.$1: 0,
      '${_forcesNuit[id]!.$1}-transition': {'duration': 500, 'delay': 0},
    },
  };
  Map<String, Object> trait(
    String id, {
    required String source,
    required String dans,
    List<Object>? filtre,
    required Color couleur,
    required double largeur,
    double flou = 0,
  }) => couche(
    id,
    'line',
    source: source,
    couche: dans,
    filtre: filtre,
    peinture: {
      'line-color': _rgba(couleur),
      'line-width': largeur,
      'line-blur': flou,
    },
  );

  return [
    couche(
      _nuitTerre,
      'background',
      peinture: {'background-color': _rgba(NuitDuCiel.terre)},
    ),
    couche(
      _nuitPays,
      'fill',
      source: sourcePays,
      couche: 'country_boundaries',
      filtre: _filtrePays(const []),
      peinture: {'fill-color': _rgba(NuitDuCiel.paysAllume)},
    ),
    couche(
      'tables-nuit-eau',
      'fill',
      source: 'composite',
      couche: 'water',
      peinture: {'fill-color': _rgba(NuitDuCiel.eau)},
    ),
    trait(
      'tables-nuit-cote-lueur',
      source: 'composite',
      dans: 'water',
      couleur: NuitDuCiel.cote,
      largeur: 5,
      flou: 4,
    ),
    trait(
      'tables-nuit-cote',
      source: 'composite',
      dans: 'water',
      couleur: NuitDuCiel.cote,
      largeur: 0.7,
    ),
    trait(
      'tables-nuit-frontieres',
      source: 'composite',
      dans: 'admin',
      filtre: const [
        'all',
        [
          '==',
          ['get', 'admin_level'],
          0,
        ],
        [
          '==',
          ['get', 'maritime'],
          'false',
        ],
      ],
      couleur: NuitDuCiel.frontiere,
      largeur: 0.6,
    ),
    // Les grandes routes, comme vues d'avion : de fines veines de lumière.
    for (final (id, largeur, flou) in const [
      ('tables-nuit-routes-lueur', 4.5, 4.0),
      ('tables-nuit-routes', 0.6, 0.0),
    ])
      trait(
        id,
        source: 'composite',
        dans: 'road',
        filtre: const [
          'match',
          ['get', 'class'],
          ['motorway', 'trunk'],
          true,
          false,
        ],
        couleur: NuitDuCiel.route,
        largeur: largeur,
        flou: flou,
      ),
    trait(
      _nuitPaysLueur,
      source: sourcePays,
      dans: 'country_boundaries',
      filtre: _filtrePays(const []),
      couleur: NuitDuCiel.bordPays,
      largeur: 6,
      flou: 5,
    ),
    trait(
      _nuitPaysTrait,
      source: sourcePays,
      dans: 'country_boundaries',
      filtre: _filtrePays(const []),
      couleur: NuitDuCiel.bordPays,
      largeur: 0.8,
    ),
  ];
}

List<Map<String, Object>> _couchesReperes() {
  return [
    // Ce qu'on touche sans le voir : un pays, au niveau Monde.
    {
      'id': coucheCibles,
      'type': 'circle',
      'source': _sourceReperes,
      'filter': [
        '==',
        ['get', 'genre'],
        'c',
      ],
      'paint': {
        'circle-radius': 22,
        // Presque transparent : Mapbox ne touche pas un rond invisible.
        'circle-color': 'rgba(255, 255, 255, 0.01)',
      },
    },
    // Les étiquettes, les bulles et leurs noms : des images dessinées par
    // l'app, attachées à leur point.
    {
      'id': coucheReperes,
      'type': 'symbol',
      'source': _sourceReperes,
      'filter': [
        '!=',
        ['get', 'genre'],
        'c',
      ],
      'layout': {
        'icon-image': ['get', 'image'],
        'icon-anchor': 'top-left',
        'icon-offset': ['get', 'dec'],
        // Un repère sort de son point en grandissant ([FonduReperes]).
        'icon-size': ['get', 't'],
        'icon-allow-overlap': true,
        'icon-ignore-placement': false,
        'icon-padding': 0,
        'symbol-sort-key': ['get', 'ordre'],
      },
      'paint': {
        'icon-opacity': ['get', 'o'],
      },
    },
  ];
}

/// Les pays [codes] dans la source des frontières.
List<Object> _filtrePays(List<String> codes) => [
  'all',
  [
    'in',
    ['get', 'iso_3166_1'],
    ['literal', codes],
  ],
  unSeulPointDeVue,
];

String _rgba(Color c) {
  int canal(double v) => (v * 255).round();
  return 'rgba(${canal(c.r)}, ${canal(c.g)}, ${canal(c.b)}, '
      '${c.a.toStringAsFixed(3)})';
}

/// Pose les repères de la carte des tables sur une carte dont le style
/// est [styleCarteTables] : dessine les images qui manquent, puis remplace
/// les points. Un seul envoi à la fois ; le plus récent attend son tour.
class CalquesTables {
  CalquesTables(this._carte);

  final MapboxMap _carte;
  final Set<String> _images = {};
  CarteTables? _config;
  CalqueTables? _enAttente;
  bool _occupe = false;
  String _dernier = '';

  /// Les repères à l'écran, ceux qui arrivent et ceux qui s'en vont.
  final _fondu = FonduReperes();
  List<CibleCarte> _cibles = const [];

  /// Les textures du fond, et ce que l'écran a déjà donné.
  Future<void> installer(CarteTables config) async {
    _config = config;
    _images.clear();
    _ancres.clear();
    _fondu.vider();
    _dernier = '';
    for (final MapEntry(key: id, value: image) in (await imagesFondCarte(
      config.fond,
    )).entries) {
      try {
        await _carte.addImage(id, 3, await StyleImage.fromImage(image));
      } catch (e) {
        debugPrint('CalquesTables : texture $id : $e');
      }
    }
    await donnees(config, force: true);
    montrer(config.calque.value);
  }

  /// Les lumières, les liens et les pays ont changé (de nouvelles tables,
  /// une autre vue).
  Future<void> donnees(CarteTables config, {bool force = false}) async {
    final avant = _config;
    _config = config;
    try {
      for (final (source, donnee, derniere) in [
        (_sourceLumieres, config.lumieres, avant?.lumieres),
      ]) {
        if (!force && donnee == derniere) continue;
        await _carte.setStyleSourceProperty(source, 'data', donnee);
      }
      if (force || !listEquals(avant?.pays, config.pays)) {
        for (final couche in const [
          _coucheContour,
          _nuitPays,
          _nuitPaysLueur,
          _nuitPaysTrait,
        ]) {
          await _carte.setStyleLayerProperty(
            couche,
            'filter',
            _filtrePays(config.pays),
          );
        }
      }
      if (force ? config.nuit != null : avant?.nuit != config.nuit) {
        await _tomberNuit(config.nuit);
      }
    } catch (e) {
      debugPrint('CalquesTables : données : $e');
    }
  }

  /// La nuit et sa Terre ronde, ou la carte à plat de tous les jours.
  Future<void> _tomberNuit(NuitCarte? nuit) async {
    await _eteindreNoms(nuit != null);
    if (nuit != null) {
      // Le soir : le couchant d'abord, le violet, puis la nuit.
      await _carte.setStyleLayerProperty(_nuitTerre, 'background-color', [
        'interpolate',
        ['linear'],
        ['zoom'],
        nuit.pleine,
        _rgba(NuitDuCiel.terre),
        nuit.pleine + (nuit.finie - nuit.pleine) * 0.45,
        _rgba(NuitDuCiel.soir),
        nuit.finie,
        _rgba(NuitDuCiel.couchant),
      ]);
    }
    await _carte.setProjection(
      StyleProjection(
        name: nuit == null
            ? StyleProjectionName.mercator
            : StyleProjectionName.globe,
      ),
    );
    // D'office, Mapbox arrête la Terre ronde à vingt degrés de l'équateur,
    // comme si elle était encore une carte à plat.
    await _carte.setConstrainMode(
      nuit == null ? ConstrainMode.HEIGHT_ONLY : ConstrainMode.NONE,
    );
    await _carte.setBounds(
      CameraBoundsOptions(minZoom: nuit == null ? 0 : zoomMinGlobe),
    );
    for (final MapEntry(key: couche, value: (propriete, espace, soir))
        in _forcesNuit.entries) {
      await _carte.setStyleLayerProperty(
        couche,
        propriete,
        nuit == null
            ? 0
            : _zoom({2.5: espace, 6.0: soir, nuit.pleine: soir, nuit.finie: 0}),
      );
    }
  }

  /// Les noms du fond s'éteignent avec le jour.
  Future<void> _eteindreNoms(bool nuit) async {
    await _carte.setStyleLayerProperty(
      'fond-noms-villes',
      'minzoom',
      nuit ? _zoomNomsDuSoir : 3.5,
    );
    for (final couche in const ['fond-noms-pays', 'fond-noms-mers']) {
      await _carte.setStyleLayerProperty(
        couche,
        'visibility',
        nuit ? 'none' : 'visible',
      );
    }
  }

  /// Montre [calque] dès que possible.
  void montrer(CalqueTables calque) {
    _enAttente = calque;
    if (!_occupe) unawaited(_envoyer());
  }

  /// Pas plus d'un envoi toutes les [_cadence] millisecondes pendant qu'un
  /// repère arrive ou s'en va.
  static const _cadence = 24;

  /// Pose ce qui attend, puis anime jusqu'à ce que plus rien ne bouge. Un
  /// seul envoi à la fois.
  Future<void> _envoyer() async {
    _occupe = true;
    final montre = Stopwatch()..start();
    var dernier = 0;
    try {
      while (true) {
        final calque = _enAttente;
        _enAttente = null;
        if (calque != null) await _viser(calque);
        final ici = montre.elapsedMilliseconds;
        // Un envoi qui a traîné ne fait pas sauter l'animation.
        final ms = (ici - dernier).clamp(0, 48).toDouble();
        dernier = ici;
        final bouge = _fondu.avancer(ms);
        await _pousser();
        if (_enAttente != null) continue;
        if (!bouge) break;
        final reste = _cadence - (montre.elapsedMilliseconds - ici);
        if (reste > 0) {
          await Future<void>.delayed(Duration(milliseconds: reste));
        }
      }
    } finally {
      _occupe = false;
    }
    _oublierImages();
  }

  /// Ce que [calque] demande : dessine les images qui manquent, puis le
  /// donne à [_fondu].
  Future<void> _viser(CalqueTables calque) async {
    final config = _config;
    if (config == null) return;
    final sombre = config.fond.sombre;
    final aDessiner = <String, Future<ImageRepere> Function()>{};
    final vises = <RepereVise Function()>[];

    void viser(
      String cle,
      double latitude,
      double longitude,
      String image, {
      required double ordre,
      required bool attenuee,
      required Map<String, Object?> proprietes,
      double dx = 0,
      double dy = 0,
    }) => vises.add(() {
      final (ax, ay) = _ancres[image] ?? (0.0, 0.0);
      return RepereVise(
        cle: cle,
        latitude: latitude,
        longitude: longitude,
        image: image,
        x: dx - ax,
        y: dy - ay,
        ordre: ordre,
        force: attenuee ? _secondPlan : 1,
        proprietes: proprietes,
      );
    });

    for (final e in calque.etiquettes) {
      final id = [
        'e',
        sombre ? 1 : 0,
        e.texte,
        e.personnes ? 1 : 0,
        e.nom ?? '',
        [
          e.faite,
          e.nouvelle,
          e.enregistree,
          e.vue,
          e.vogue,
          e.etendue,
          e.grande,
        ].map((b) => b ? 1 : 0).join(),
        e.sens.index,
        e.dx.round(),
      ].join('|');
      aDessiner[id] = () => dessinerEtiquette(
        e,
        sombre: sombre,
        texteVu: config.texteVu,
        texteNouveau: config.texteNouveau,
      );
      viser(
        'e|${e.cle}|${e.sens.index}|${e.nom == null ? 0 : 1}',
        e.latitude,
        e.longitude,
        id,
        ordre: e.ordre,
        attenuee: e.attenuee,
        proprietes: {'genre': 'e', 'cle': e.cle},
      );
    }
    for (final b in calque.bulles) {
      final id = [
        'b',
        sombre ? 1 : 0,
        b.tables,
        b.faites,
        b.nouvelles,
        b.diametre,
        b.police,
      ].join('|');
      aDessiner[id] = () => dessinerBulle(b, sombre: sombre);
      viser(
        'b|${b.id}',
        b.latitude,
        b.longitude,
        id,
        ordre: b.ordre,
        attenuee: b.attenuee,
        proprietes: {'genre': 'b', 'id': b.id},
      );
      if (b.nom case final nom?) {
        final idNom = 'n|${config.fond.hashCode}|$nom';
        aDessiner[idNom] = () => dessinerNomBulle(nom, config.fond);
        viser(
          'n|${b.id}',
          b.latitude,
          b.longitude,
          idNom,
          ordre: b.ordre + 0.0005,
          attenuee: b.attenuee,
          dx: b.nomX,
          dy: b.nomY,
          proprietes: {'genre': 'n', 'id': b.id},
        );
      }
    }
    // Les images qui manquent, dessinées ensemble puis ajoutées au style.
    final manquantes = [
      for (final id in aDessiner.keys)
        if (!_images.contains(id)) id,
    ];
    final dessinees = await Future.wait([
      for (final id in manquantes) aDessiner[id]!(),
    ]);
    for (final (i, id) in manquantes.indexed) {
      final image = dessinees[i];
      try {
        await _carte.addImage(
          id,
          echelleImages,
          await StyleImage.fromImage(image.image),
        );
        _images.add(id);
        _ancres[id] = (image.ancreX, image.ancreY);
      } catch (e) {
        debugPrint('CalquesTables : image : $e');
      }
    }
    _cibles = calque.cibles;
    _fondu.viser([for (final v in vises) v()]);
  }

  /// L'opacité d'un repère quand un autre est choisi.
  static const _secondPlan = 0.62;

  /// Envoie à la carte les repères tels qu'ils sont maintenant.
  Future<void> _pousser() async {
    final geojson = jsonEncode({
      'type': 'FeatureCollection',
      'features': [
        ..._fondu.points(),
        for (final c in _cibles)
          {
            'type': 'Feature',
            'geometry': {
              'type': 'Point',
              'coordinates': [c.longitude, c.latitude],
            },
            'properties': {'genre': 'c', 'id': c.id},
          },
      ],
    });
    if (geojson == _dernier) return;
    _dernier = geojson;
    try {
      await _carte.setStyleSourceProperty(_sourceReperes, 'data', geojson);
    } catch (e) {
      debugPrint('CalquesTables : repères : $e');
    }
  }

  /// Trop d'images gardées : celles qui ne servent plus s'en vont.
  void _oublierImages() {
    if (_images.length <= 500) return;
    final utiles = _fondu.images;
    for (final id in [..._images]) {
      if (utiles.contains(id)) continue;
      _images.remove(id);
      _ancres.remove(id);
      unawaited(_carte.removeStyleImage(id).catchError((_) {}));
    }
  }

  /// Le point d'attache de chaque image ajoutée.
  final Map<String, (double, double)> _ancres = {};
}
