import 'dart:convert';
import 'dart:math' as math;

import 'ciel_constellation.dart' show liensDenses;
import 'endroits_de_loin.dart';
import 'regroupement_tables.dart';

/// Mon ciel, de loin : mes villes en étoiles, et les liens qui les relient
/// (GeoJSON), pour chaque niveau de zoom.
typedef CielDeMoi = ({String etoiles, String liens});

/// Les niveaux du ciel, en zooms de Mapbox : la carte passe de l'un à
/// l'autre en fondu, jusqu'aux bulles des villes.
const niveauxCiel = [1, 2, 3, 4];

/// À moins de ça l'une de l'autre (en points de l'écran), deux étoiles n'en
/// font qu'une.
const _rayonEtoile = 18.0;

/// Au-delà, un lien mène ailleurs que sur l'écran : il s'efface, entre ces
/// deux longueurs (en points).
const _longueurPleine = 620.0;
const _longueurEteinte = 1150.0;

/// Le ciel de la Constellation, posé sur la carte : à chaque niveau, les
/// villes trop proches n'en font qu'une, au nom et à l'endroit de ce
/// qu'elles forment ([reunirDeLoin]), et se dédoublent quand on s'approche.
/// Les liens sont le maillage « Dense » ([liensDenses]), un peu courbes.
///
/// [villes] : celles où j'ai mangé, avec mes repas ([EndroitCarte.poids]).
/// Chaque étoile porte son niveau (`niv`), son nom, mes repas (`n`) et son
/// rayon (`r`) ; chaque lien, son niveau et sa force (`f`, de 0 à 1).
CielDeMoi cielDeMoi(Iterable<EndroitCarte> villes) {
  final etoiles = <Map<String, Object>>[];
  final liens = <Map<String, Object>>[];
  for (final niveau in niveauxCiel) {
    // La largeur du monde à ce niveau, en points.
    final monde = 512.0 * math.pow(2, niveau);
    final ciel = reunirDeLoin(
      villes,
      monde: monde,
      taille: (_) => _rayonEtoile,
    );
    for (final e in ciel) {
      etoiles.add({
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [e.lieu.longitude, e.lieu.latitude],
        },
        'properties': {
          'niv': niveau,
          'nom': e.lieu.nom,
          'n': e.poids,
          'r': double.parse(_rayon(e.poids).toStringAsFixed(2)),
        },
      });
    }
    for (final (a, b) in liensDenses([
      for (final e in ciel) (e.merc.x, e.merc.y),
    ])) {
      final de = ciel[a].merc, vers = ciel[b].merc;
      final dx = vers.x - de.x, dy = vers.y - de.y;
      final longueur = math.sqrt(dx * dx + dy * dy) * monde;
      final force =
          1 -
          ((longueur - _longueurPleine) / (_longueurEteinte - _longueurPleine))
              .clamp(0.0, 1.0);
      if (force <= 0.02) continue;
      liens.add({
        'type': 'Feature',
        'geometry': {'type': 'LineString', 'coordinates': _arc(de, vers)},
        'properties': {
          'niv': niveau,
          'f': double.parse(force.toStringAsFixed(2)),
        },
      });
    }
  }
  return (etoiles: _collection(etoiles), liens: _collection(liens));
}

/// Comme dans la Constellation : un repas, une petite étoile ; cent, la
/// plus grande.
double _rayon(int repas) => math.min(9, 1.4 + 0.75 * math.sqrt(repas));

/// De [a] à [b], un trait qui se bombe un peu vers le nord, comme un vol.
List<List<double>> _arc(({double x, double y}) a, ({double x, double y}) b) {
  const points = 24;
  final dx = b.x - a.x, dy = b.y - a.y;
  // La perpendiculaire, du côté du nord (y grandit vers le sud).
  final (nx, ny) = dx >= 0 ? (dy, -dx) : (-dy, dx);
  final cx = (a.x + b.x) / 2 + nx * 0.14;
  final cy = (a.y + b.y) / 2 + ny * 0.14;
  return [
    for (var i = 0; i <= points; i++)
      () {
        final t = i / points, u = 1 - t;
        final p = depuisMercator(
          u * u * a.x + 2 * u * t * cx + t * t * b.x,
          u * u * a.y + 2 * u * t * cy + t * t * b.y,
        );
        return [p.longitude, p.latitude];
      }(),
  ];
}

String _collection(List<Map<String, Object>> elements) =>
    jsonEncode({'type': 'FeatureCollection', 'features': elements});
