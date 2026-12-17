import 'dart:math' as math;

/// Le regroupement des tables par zoom, comme « Supercluster » (celui de la
/// maquette) : à chaque zoom entier, les tables qui se toucheraient à
/// l'écran (à moins de [rayon] points) forment un groupe, d'au moins
/// [minimum] tables ; un groupe d'un zoom est fait des groupes du zoom
/// d'en dessous. Calculé une fois pour toutes les tables ; lire un zoom
/// ([noeuds]) ne coûte rien.
///
/// Les positions sont celles de Web Mercator, entre 0 et 1 : un point
/// vaut 1 / (512 × 2^zoom) à l'échelle de Mapbox.
class RegroupementTables {
  RegroupementTables(
    List<({double x, double y})> points, {
    required this.rayon,
    required this.zoomMax,
    this.minimum = 3,
  }) {
    var niveau = [
      for (final (i, p) in points.indexed) NoeudTables._seul(i, p.x, p.y),
    ];
    _niveaux = List.filled(zoomMax + 2, const []);
    _niveaux[zoomMax + 1] = niveau;
    for (var z = zoomMax; z >= 0; z--) {
      niveau = _regrouper(niveau, z);
      _niveaux[z] = niveau;
    }
  }

  /// Distance à l'écran (en points) sous laquelle les tables se regroupent.
  final double rayon;

  /// Au-delà de ce zoom, chaque table est seule.
  final int zoomMax;
  final int minimum;

  late final List<List<NoeudTables>> _niveaux;

  /// Les groupes et les tables seules au zoom [z] (entier) : au-delà de
  /// [zoomMax], chaque table.
  List<NoeudTables> noeuds(int z) => _niveaux[z.clamp(0, zoomMax + 1)];

  List<NoeudTables> _regrouper(List<NoeudTables> points, int z) {
    final r = rayon / (512 * math.pow(2, z));
    // Une grille de la taille du rayon : les voisins d'un point sont dans
    // sa case et les huit autour.
    final grille = <int, List<int>>{};
    int cle(int cx, int cy) => cx * 1000003 + cy;
    for (final (i, p) in points.indexed) {
      grille
          .putIfAbsent(cle((p.x / r).floor(), (p.y / r).floor()), () => [])
          .add(i);
    }
    final vu = List.filled(points.length, false);
    final resultat = <NoeudTables>[];
    for (final (i, p) in points.indexed) {
      if (vu[i]) continue;
      vu[i] = true;
      final cx = (p.x / r).floor(), cy = (p.y / r).floor();
      final voisins = <int>[];
      for (var dx = -1; dx <= 1; dx++) {
        for (var dy = -1; dy <= 1; dy++) {
          for (final j in grille[cle(cx + dx, cy + dy)] ?? const <int>[]) {
            if (vu[j]) continue;
            final q = points[j];
            final ex = q.x - p.x, ey = q.y - p.y;
            if (ex * ex + ey * ey <= r * r) voisins.add(j);
          }
        }
      }
      var nombre = p.tables.length;
      for (final j in voisins) {
        nombre += points[j].tables.length;
      }
      if (voisins.isNotEmpty && nombre >= minimum) {
        var sx = p.x * p.tables.length, sy = p.y * p.tables.length;
        final tables = [...p.tables];
        for (final j in voisins) {
          vu[j] = true;
          final q = points[j];
          sx += q.x * q.tables.length;
          sy += q.y * q.tables.length;
          tables.addAll(q.tables);
        }
        resultat.add(NoeudTables._(tables, sx / nombre, sy / nombre));
      } else {
        resultat.add(p);
        // Trop peu pour un groupe : ses voisins restent seuls aussi.
        for (final j in voisins) {
          vu[j] = true;
          resultat.add(points[j]);
        }
      }
    }
    return resultat;
  }
}

/// Une table seule, ou un groupe de tables, à un zoom.
class NoeudTables {
  NoeudTables._(this.tables, this.x, this.y);
  NoeudTables._seul(int table, this.x, this.y) : tables = [table];

  /// Les indices des tables qu'il réunit (une seule : une table seule).
  final List<int> tables;

  /// Sa position (Web Mercator, entre 0 et 1) : le milieu de ses tables.
  final double x;
  final double y;

  bool get groupe => tables.length > 1;
}

/// La position Web Mercator (entre 0 et 1) d'une latitude et d'une
/// longitude.
({double x, double y}) mercator(double latitude, double longitude) {
  final s = math.sin(latitude.clamp(-85.0511, 85.0511) * math.pi / 180);
  return (
    x: (longitude + 180) / 360,
    y: 0.5 - 0.25 * math.log((1 + s) / (1 - s)) / math.pi,
  );
}

/// La latitude et la longitude d'une position Web Mercator.
({double latitude, double longitude}) depuisMercator(double x, double y) {
  final n = math.pi - 2 * math.pi * y;
  return (
    latitude: 180 / math.pi * math.atan(0.5 * (math.exp(n) - math.exp(-n))),
    longitude: x * 360 - 180,
  );
}
