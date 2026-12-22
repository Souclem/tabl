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
    this.etoiles = geojsonVide,
    this.liens = geojsonVide,
    this.pays = const [],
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

  /// De loin, vue Moi : mes villes en étoiles et leurs liens, pour chacun
  /// des [niveauxEtoiles] (`niv`) ; une étoile a son rayon (`r`), son nom
  /// (`nom`) et mes repas (`n`), un lien sa force (`f`).
  final String etoiles;
  final String liens;
  static const niveauxEtoiles = [1, 2, 3, 4];

  /// Les codes ISO des pays où il y a des tables : leur contour.
  final List<String> pays;

  /// La caméra a bougé : son centre, son zoom, ses marges, et la taille
  /// de la carte.
  final void Function(CameraCarte camera) onCamera;

  /// Une bulle (ou un pays) touchée, par son identifiant.
  final ValueChanged<String> onTapBulle;
}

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
});

const _sourceReperes = 'tables-reperes';
const _sourceLumieres = 'tables-lumieres';
const _sourceEtoiles = 'tables-etoiles';
const _sourceLiens = 'tables-liens';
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
    _sourceEtoiles: source(),
    _sourceLiens: source(),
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
    ..addAll(_couchesNomsEtoiles(fond))
    ..addAll(_couchesReperes());
  return jsonEncode(style);
}

List<Object> _zoom(Map<double, Object> paliers, {double? exposant}) => [
  'interpolate',
  exposant == null ? ['linear'] : ['exponential', exposant],
  ['zoom'],
  for (final e in paliers.entries) ...[e.key, e.value],
];

/// Ce qu'on voit de loin (niveaux Monde et Pays) : la lumière de mes amis
/// ou mes étoiles, et le contour des pays où il y a des tables.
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
      'circle-color': rgbaMapbox(couleur),
      'circle-radius': rayon,
      'circle-blur': 1,
      'circle-opacity': eteinte(force),
      'circle-pitch-alignment': 'map',
    },
  };

  Map<String, Object> etoile(
    String nom,
    Color couleur,
    double part,
    double flou,
    double force,
  ) => {
    'id': 'tables-etoiles-$nom',
    'type': 'circle',
    'source': _sourceEtoiles,
    'maxzoom': 5.4,
    'paint': {
      'circle-color': rgbaMapbox(couleur),
      'circle-radius': [
        '*',
        part,
        ['get', 'r'],
      ],
      'circle-blur': flou,
      'circle-opacity': _parNiveau(force),
    },
  };

  Map<String, Object> lien(
    String nom,
    Map<double, Object> largeur,
    double flou,
    double force,
  ) => {
    'id': 'tables-liens-$nom',
    'type': 'line',
    'source': _sourceLiens,
    'maxzoom': 5.4,
    'layout': {'line-cap': 'round', 'line-join': 'round'},
    'paint': {
      'line-color': rgbaMapbox(r.lienEtoiles),
      'line-width': _zoom(largeur),
      'line-blur': flou,
      'line-opacity': _parNiveau([
        '*',
        force,
        ['get', 'f'],
      ]),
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
        'line-color': rgbaMapbox(Color.alphaBlend(r.contourPays, fond.terre)),
        'line-width': 1.3,
        'line-opacity': _zoom({0: 1, 6.6: 1, 7.4: 0}),
      },
    },
    // Mes étoiles : un halo, un corps d'or, un cœur d'ivoire, et les fils
    // qui les relient.
    lien('lueur', {0: 3, 5: 5}, 3, 0.22),
    lien('fil', {0: 0.8, 5: 1.2}, 0, 0.75),
    etoile('halo', r.etoile, 4.4, 1, 0.4),
    etoile('lueur', r.etoile, 2.5, 0.9, 0.65),
    etoile('corps', r.etoile, 1.35, 0.45, 1),
    etoile('coeur', ReperesTables.coeurEtoile, 0.9, 0.75, 1),
  ];
}

/// [force] pour les étoiles et les liens du niveau où est la carte, en
/// fondu d'un niveau à l'autre ; rien une fois les bulles arrivées.
List<Object> _parNiveau(Object force) {
  List<Object> seul(int niveau) => [
    'case',
    [
      '==',
      ['get', 'niv'],
      niveau,
    ],
    force,
    0,
  ];
  const niveaux = CarteTables.niveauxEtoiles;
  return _zoom({
    0.0: seul(niveaux.first),
    for (final (i, n) in niveaux.indexed) ...{
      if (i > 0) n - 0.38: seul(n),
      if (i < niveaux.length - 1) n + 0.38: seul(n),
    },
    5.2: 0,
  });
}

/// Le nom de mes villes, comme dans la Constellation, jusqu'à ce que les
/// bulles portent le leur. Une couche par niveau : le nom d'un autre
/// niveau, invisible, prendrait quand même sa place.
List<Map<String, Object>> _couchesNomsEtoiles(PaletteFond fond) => [
  for (final (debut, fin, niveau) in const [
    (0.0, 1.5, 1),
    (1.5, 2.5, 2),
    (2.5, 3.6, 3),
  ])
    {
      'id': 'tables-etoiles-noms-$niveau',
      'type': 'symbol',
      'source': _sourceEtoiles,
      'minzoom': debut,
      'maxzoom': fin,
      'filter': [
        '==',
        ['get', 'niv'],
        niveau,
      ],
      'layout': {
        'text-field': ['get', 'nom'],
        'text-font': policeNomsVilles(fond),
        'text-size': 12.5,
        'text-variable-anchor': ['left', 'right', 'top', 'bottom'],
        'text-radial-offset': 0.85,
        'text-justify': 'auto',
        'text-padding': 3,
        'symbol-sort-key': [
          '-',
          0,
          ['get', 'n'],
        ],
      },
      'paint': {
        'text-color': rgbaMapbox(fond.nomsCapitales),
        'text-halo-color': rgbaMapbox(fond.terre),
        'text-halo-width': 1.6,
        'text-halo-blur': 0.5,
      },
    },
];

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

  /// Les lumières, les liens et les pays (leur contour, leur nom) ont
  /// changé (de nouvelles tables, une autre vue).
  Future<void> donnees(CarteTables config, {bool force = false}) async {
    final avant = _config;
    _config = config;
    try {
      for (final (source, donnee, derniere) in [
        (_sourceLumieres, config.lumieres, avant?.lumieres),
        (_sourceEtoiles, config.etoiles, avant?.etoiles),
        (_sourceLiens, config.liens, avant?.liens),
      ]) {
        if (!force && donnee == derniere) continue;
        await _carte.setStyleSourceProperty(source, 'data', donnee);
      }
      if (force || !listEquals(avant?.pays, config.pays)) {
        await _carte.setStyleLayerProperty(
          _coucheContour,
          'filter',
          _filtrePays(config.pays),
        );
        await _carte.setStyleLayerProperty(
          coucheNomsPays,
          'filter',
          filtreNomsPays(config.pays),
        );
      }
    } catch (e) {
      debugPrint('CalquesTables : données : $e');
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
