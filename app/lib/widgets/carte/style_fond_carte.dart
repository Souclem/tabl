import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../theme/carte_tables.dart';

/// Le fond de la carte des tables, écrit ici plutôt que dans Mapbox
/// Studio : les recettes de la maquette (v10), un fond par palette
/// ([PaletteFond]), chacun de jour et de nuit. Les tuiles sont celles de
/// Mapbox (« Streets v8 ») ; les polices, celles que Mapbox sert.
///
/// Les zooms de la maquette sont ceux de Leaflet (tuiles de 256) : ici,
/// ceux de Mapbox (tuiles de 512), un cran plus bas pour la même échelle.
///
/// Les textures ([MotifFond], les hachures de l'eau) sont des images que
/// la carte ajoute une fois le style chargé ([imagesFondCarte]) : leurs
/// couches les attendent sous ces noms.
String styleFondCarte(PaletteFond p, {String langue = 'fr'}) {
  final tw = p.traitsFins ? 0.55 : 1.0;
  final nom = _languesMapbox.contains(langue)
      ? [
          'coalesce',
          ['get', 'name_$langue'],
          ['get', 'name'],
        ]
      : ['get', 'name'];
  final serif = p.police == PoliceFond.serif;
  final policeNoms = policeNomsVilles(p);
  final policePays = p.paysEnItalique
      ? _serifItalique
      : (serif ? _serif : _sansGras);
  final policeMers = p.mersEnCapitales
      ? _sans
      : (serif ? _serifItalique : _sans);

  // Une valeur qui suit le zoom, en ligne droite entre ses paliers.
  List<Object> zoom(Map<double, double> paliers) => [
    'interpolate',
    ['linear'],
    ['zoom'],
    for (final e in paliers.entries) ...[e.key, e.value],
  ];

  Map<double, double> largeurs(Map<double, double> l, {double plus = 0}) => {
    for (final e in l.entries) e.key: e.value * tw + plus,
  };

  // Les routes, des plus grandes aux plus petites : leurs classes, leur
  // largeur et quand elles apparaissent.
  final routes = <_Routes>[
    _Routes(
      'autoroutes',
      ['motorway', 'trunk', 'motorway_link', 'trunk_link'],
      largeurs({6.3: 0.5, 15.5: 6, 17: 12}),
      {6.4: 0, 7.2: 1},
      autoroute: true,
    ),
    _Routes(
      'principales',
      [
        'primary',
        'secondary',
        'tertiary',
        'primary_link',
        'secondary_link',
        'tertiary_link',
      ],
      largeurs({6.7: 0.5, 15: 4, 17: 9}),
      {6.4: 0, 7.2: 1},
    ),
    _Routes(
      'rues',
      ['street', 'street_limited', 'pedestrian'],
      largeurs({11.5: 0.3, 15: 2.5, 17: 7}),
      {11.5: 0, 12.5: 1},
    ),
    _Routes(
      'petites',
      ['service', 'track'],
      largeurs({14.5: 0.3, 17: 3}),
      {14.5: 0, 15.2: 1},
    ),
  ];

  List<Object> filtreRoutes(_Routes r) => [
    'all',
    [
      '==',
      ['geometry-type'],
      'LineString',
    ],
    [
      'match',
      ['get', 'class'],
      r.classes,
      true,
      false,
    ],
  ];

  Map<String, Object> ligneRoute(_Routes r, String quoi) {
    final dessous = quoi != 'trait';
    final lueur = quoi == 'lueur';
    return {
      'id': 'fond-routes-${r.nom}-$quoi',
      'type': 'line',
      'source': 'composite',
      'source-layer': 'road',
      'filter': filtreRoutes(r),
      'layout': {'line-join': 'round', 'line-cap': 'round'},
      'paint': {
        'line-color': rgbaMapbox(
          lueur
              ? p.lueur!
              : dessous
              ? p.lisere!
              : (r.autoroute ? p.autoroute : p.route),
        ),
        'line-width': zoom(
          lueur
              ? {for (final e in r.largeur.entries) e.key: e.value * 4.5 + 2}
              : dessous
              ? {for (final e in r.largeur.entries) e.key: e.value + 1.8}
              : r.largeur,
        ),
        if (lueur)
          'line-blur': zoom({
            for (final e in r.largeur.entries) e.key: e.value * 2 + 1,
          }),
        'line-opacity': zoom(r.apparition),
      },
    };
  }

  final halo = rgbaMapbox(p.terre);
  final couches = <Map<String, Object>>[
    {
      'id': 'fond-terre',
      'type': 'background',
      'paint': {'background-color': rgbaMapbox(p.terre)},
    },
    // Les villes vues de loin, puis les quartiers habités.
    {
      'id': 'fond-ville',
      'type': 'fill',
      'source': 'composite',
      'source-layer': 'landuse',
      'filter': [
        'match',
        ['get', 'class'],
        ['residential', 'commercial_area', 'industrial'],
        true,
        false,
      ],
      'paint': {
        'fill-color': rgbaMapbox(p.ville),
        'fill-opacity': zoom({6.6: 0, 7.4: 1}),
      },
    },
    {
      'id': 'fond-eau',
      'type': 'fill',
      'source': 'composite',
      'source-layer': 'water',
      'paint': {'fill-color': rgbaMapbox(p.eau)},
    },
    if (p.hachures != null)
      {
        'id': 'fond-eau-hachures',
        'type': 'fill',
        'source': 'composite',
        'source-layer': 'water',
        'paint': {'fill-pattern': imageHachures},
      },
    {
      'id': 'fond-rivieres',
      'type': 'line',
      'source': 'composite',
      'source-layer': 'waterway',
      'filter': [
        'match',
        ['get', 'class'],
        ['river', 'canal'],
        true,
        false,
      ],
      'layout': {'line-join': 'round', 'line-cap': 'round'},
      'paint': {
        'line-color': rgbaMapbox(p.riviere),
        'line-width': zoom({5.4: 0.8, 6.2: 0.8, 15.8: 7}),
        'line-opacity': zoom({5.4: 0, 6.2: 1}),
      },
    },
    // La texture posée sur tout le fond, terre et eau, sous les routes.
    if (p.motif != null)
      {
        'id': 'fond-motif',
        'type': 'background',
        'paint': {'background-pattern': imageMotif},
      },
    {
      'id': 'fond-batiments',
      'type': 'fill',
      'source': 'composite',
      'source-layer': 'building',
      'minzoom': 14,
      'filter': [
        '!=',
        ['get', 'underground'],
        'true',
      ],
      'paint': {
        'fill-color': rgbaMapbox(Color.lerp(p.ville, p.frontiere, 0.22)!),
        'fill-opacity': zoom({14: 0, 15: 0.8}),
      },
    },
    // Sous les routes, leur liseré ou leur lueur.
    if (p.lisere != null)
      for (final r in routes.reversed) ligneRoute(r, 'lisere'),
    if (p.lueur != null)
      for (final r in routes.reversed) ligneRoute(r, 'lueur'),
    for (final r in routes.reversed) ligneRoute(r, 'trait'),
    {
      'id': 'fond-frontieres',
      'type': 'line',
      'source': 'composite',
      'source-layer': 'admin',
      'filter': [
        'all',
        [
          '==',
          ['get', 'admin_level'],
          0,
        ],
        [
          '!=',
          [
            'to-string',
            ['get', 'maritime'],
          ],
          'true',
        ],
        unSeulPointDeVue,
      ],
      'layout': {'line-join': 'round'},
      'paint': {
        'line-color': rgbaMapbox(p.frontiere),
        'line-width': [
          'step',
          ['zoom'],
          0.9 * tw + (p.traitsFins ? 0.3 : 0),
          7,
          1.3 * tw + (p.traitsFins ? 0.3 : 0),
        ],
      },
    },
    // Les noms : rues (de près), quartiers, villes, pays, mers.
    {
      'id': 'fond-noms-rues',
      'type': 'symbol',
      'source': 'composite',
      'source-layer': 'road',
      'minzoom': 15,
      'filter': [
        'match',
        ['get', 'class'],
        [
          'primary',
          'secondary',
          'tertiary',
          'street',
          'street_limited',
          'pedestrian',
        ],
        true,
        false,
      ],
      'layout': {
        'symbol-placement': 'line',
        'text-field': nom,
        'text-font': _sansFin,
        'text-size': 10.5,
        'text-max-angle': 30,
        'text-padding': 4,
      },
      'paint': {
        'text-color': rgbaMapbox(p.nomsQuartiers),
        'text-opacity': 0.8,
        'text-halo-color': halo,
        'text-halo-width': 1.2,
      },
    },
    {
      'id': 'fond-noms-quartiers',
      'type': 'symbol',
      'source': 'composite',
      'source-layer': 'place_label',
      'minzoom': 11.5,
      'maxzoom': 16.5,
      'filter': [
        '==',
        ['get', 'class'],
        'settlement_subdivision',
      ],
      'layout': {
        'text-field': nom,
        'text-font': serif ? _serif : _sansGras,
        'text-size': 11.5,
        'text-max-width': 7,
        'text-padding': 3,
      },
      'paint': {
        'text-color': rgbaMapbox(p.nomsQuartiers),
        'text-halo-color': halo,
        'text-halo-width': 1.5,
        'text-halo-blur': 0.5,
      },
    },
    {
      'id': 'fond-noms-villes',
      'type': 'symbol',
      'source': 'composite',
      'source-layer': 'place_label',
      'minzoom': 3.5,
      'maxzoom': 14.5,
      'filter': [
        'all',
        [
          '==',
          ['get', 'class'],
          'settlement',
        ],
        // De loin, seulement les grandes villes.
        [
          '<=',
          ['get', 'filterrank'],
          [
            'step',
            ['zoom'],
            1,
            5,
            2,
            7,
            3,
            9,
            5,
          ],
        ],
      ],
      'layout': {
        'text-field': nom,
        'text-font': policeNoms,
        'text-size': [
          'case',
          [
            'to-boolean',
            ['get', 'capital'],
          ],
          12.5,
          12,
        ],
        'text-letter-spacing': serif ? 0.005 : 0,
        'text-max-width': 7,
        'text-padding': 4,
        'symbol-sort-key': ['get', 'symbolrank'],
      },
      'paint': {
        'text-color': [
          'case',
          [
            'to-boolean',
            ['get', 'capital'],
          ],
          rgbaMapbox(p.nomsCapitales),
          rgbaMapbox(p.nomsVilles),
        ],
        'text-opacity': PaletteFond.opaciteVilles,
        'text-halo-color': halo,
        'text-halo-width': 1.5,
        'text-halo-blur': 0.5,
      },
    },
    {
      'id': coucheNomsPays,
      'type': 'symbol',
      'source': 'composite',
      'source-layer': 'place_label',
      'minzoom': 1.6,
      'maxzoom': 7.4,
      'filter': filtreNomsPays(const []),
      'layout': {
        'text-field': nom,
        'text-font': policePays,
        'text-size': p.taillePays,
        'text-letter-spacing': p.espacePays,
        'text-transform': p.paysEnCapitales ? 'uppercase' : 'none',
        'text-max-width': 8,
        'symbol-sort-key': ['get', 'symbolrank'],
      },
      'paint': {
        'text-color': rgbaMapbox(p.nomsPays),
        'text-opacity': zoom({1.6: 0, 2.1: 1, 6.6: 1, 7.4: 0}),
        'text-halo-color': halo,
        'text-halo-width': 1,
      },
    },
    // Les mers, et les continents, au niveau Monde.
    {
      'id': 'fond-noms-mers',
      'type': 'symbol',
      'source': 'composite',
      'source-layer': 'natural_label',
      'maxzoom': 3.2,
      'filter': [
        'match',
        ['get', 'class'],
        ['ocean', 'sea', 'continent'],
        true,
        false,
      ],
      'layout': {
        'text-field': nom,
        'text-font': policeMers,
        'text-size': p.tailleMers,
        'text-letter-spacing': p.espaceMers,
        'text-transform': p.mersEnCapitales ? 'uppercase' : 'none',
        'text-max-width': 8,
      },
      'paint': {
        'text-color': rgbaMapbox(p.nomsMers),
        'text-opacity': zoom({0: p.opaciteMers, 2.4: p.opaciteMers, 3.2: 0}),
      },
    },
  ];

  return jsonEncode({
    'version': 8,
    'name': 'Tabl · carte des tables',
    'projection': {'name': 'mercator'},
    'glyphs': 'mapbox://fonts/mapbox/{fontstack}/{range}.pbf',
    'sources': {
      'composite': {
        'type': 'vector',
        'url': 'mapbox://mapbox.mapbox-streets-v8',
      },
      // Le contour des pays où il y a des tables (couche posée par la
      // carte des tables).
      sourcePays: {
        'type': 'vector',
        'url': 'mapbox://mapbox.country-boundaries-v1',
      },
    },
    'layers': couches,
  });
}

/// La source des contours des pays (`country_boundaries`, avec leur code
/// ISO).
const sourcePays = 'tabl-pays';

/// Le nom des pays : seulement ceux où il y a des tables, entourés par la
/// carte des tables, qui lui donne leurs codes ISO (retour d'un testeur,
/// 2026-12-20 : tous les pays nommés noyaient les siens).
const coucheNomsPays = 'fond-noms-pays';

List<Object> filtreNomsPays(List<String> codes) => [
  'all',
  [
    '==',
    ['get', 'class'],
    'country',
  ],
  [
    'in',
    ['get', 'iso_3166_1'],
    ['literal', codes],
  ],
];

/// Une frontière disputée est dessinée plusieurs fois par Mapbox, une par
/// point de vue : `worldview` vaut alors la liste de ceux qui partagent ce
/// tracé (« AR,CN,IN,JP,MA,RS,RU,US » pour la Grèce), et « all » partout
/// ailleurs. On garde celui de « US », en le cherchant dans la liste :
/// attendu tout seul, il oubliait la Grèce, la Turquie, le Maroc, le Japon…
const unSeulPointDeVue = [
  'any',
  [
    '==',
    ['get', 'worldview'],
    'all',
  ],
  [
    'in',
    'US',
    ['get', 'worldview'],
  ],
];

/// Les noms des images des textures, que la carte ajoute au style.
const imageMotif = 'tabl-motif';
const imageHachures = 'tabl-hachures';

/// La police des noms de villes du fond : celle des étoiles de la vue Moi.
List<String> policeNomsVilles(PaletteFond p) =>
    p.police == PoliceFond.serif ? _serif : _sans;

/// Les langues dont Mapbox donne les noms (`name_fr`…) ; les autres
/// gardent le nom local.
const _languesMapbox = {'fr', 'en', 'de', 'es', 'it', 'pt'};

const _sans = ['DIN Pro Medium', 'Arial Unicode MS Regular'];
const _sansFin = ['DIN Pro Regular', 'Arial Unicode MS Regular'];
const _sansGras = ['DIN Pro Bold', 'Arial Unicode MS Regular'];
const _serif = ['Source Serif Pro Semibold', 'Arial Unicode MS Regular'];
const _serifItalique = ['PT Serif Italic', 'Arial Unicode MS Regular'];

class _Routes {
  const _Routes(
    this.nom,
    this.classes,
    this.largeur,
    this.apparition, {
    this.autoroute = false,
  });

  final String nom;
  final List<String> classes;
  final Map<double, double> largeur;
  final Map<double, double> apparition;
  final bool autoroute;
}

/// Une couleur pour un style ou une expression Mapbox : une chaîne
/// `rgba(…)`, jamais l'entier ARGB des propriétés simples.
String rgbaMapbox(Color c) {
  int canal(double v) => (v * 255).round();
  return 'rgba(${canal(c.r)}, ${canal(c.g)}, ${canal(c.b)}, '
      '${c.a.toStringAsFixed(3)})';
}

/// Les images des textures de [p] : son motif ([imageMotif]) et les
/// hachures de son eau ([imageHachures]), dessinées à [echelle], par nom.
Future<Map<String, ui.Image>> imagesFondCarte(
  PaletteFond p, {
  double echelle = 3,
}) async {
  final images = <String, ui.Image>{};
  if (p.motif case final motif?) {
    images[imageMotif] = await _dessinerMotif(motif, echelle);
  }
  if (p.hachures case final h?) {
    images[imageHachures] = await _dessiner(4, 4, echelle, (toile) {
      // Une ligne de 1 point tous les 4.
      toile.drawRect(const Rect.fromLTWH(0, 3, 4, 1), Paint()..color = h);
    });
  }
  return images;
}

Future<ui.Image> _dessinerMotif(MotifFond motif, double echelle) {
  // Un carreau assez grand pour que le grain ne se répète pas à l'œil.
  const cote = 96.0;
  final hasard = math.Random(7);
  return _dessiner(cote, cote, echelle, (toile) {
    switch (motif) {
      case MotifFond.lin:
        for (var i = 0; i < 900; i++) {
          final a = hasard.nextDouble() * 0.07;
          toile.drawRect(
            Rect.fromLTWH(
              hasard.nextDouble() * cote,
              hasard.nextDouble() * cote,
              0.6 + hasard.nextDouble() * 0.6,
              0.6 + hasard.nextDouble() * 0.6,
            ),
            Paint()..color = Color.fromRGBO(107, 89, 64, a),
          );
        }
      case MotifFond.craie:
      case MotifFond.craieNuit:
        final nuit = motif == MotifFond.craieNuit;
        for (var i = 0; i < 1400; i++) {
          final a = hasard.nextDouble() * (nuit ? 0.06 : 0.08);
          toile.drawRect(
            Rect.fromLTWH(
              hasard.nextDouble() * cote,
              hasard.nextDouble() * cote,
              0.5 + hasard.nextDouble(),
              0.5 + hasard.nextDouble() * 0.5,
            ),
            Paint()
              ..color = nuit
                  ? Color.fromRGBO(235, 245, 237, a)
                  : Color.fromRGBO(51, 69, 61, a),
          );
        }
    }
  });
}

Future<ui.Image> _dessiner(
  double largeur,
  double hauteur,
  double echelle,
  void Function(Canvas toile) dessin,
) {
  final enregistreur = ui.PictureRecorder();
  final toile = Canvas(enregistreur)..scale(echelle);
  dessin(toile);
  return enregistreur.endRecording().toImage(
    (largeur * echelle).round(),
    (hauteur * echelle).round(),
  );
}
