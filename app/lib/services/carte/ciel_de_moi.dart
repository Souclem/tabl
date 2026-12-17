import 'dart:math' as math;

import '../../l10n/textes.dart';
import 'endroits_de_loin.dart';
import 'pays_du_monde.dart' show nomDuPays;

/// Quand la nuit tombe sur la vue Moi (en zooms de Mapbox) : à
/// [zoomNuitFinie] c'est encore la carte de tous les jours, avec ses
/// notes ; à [zoomNuitPleine], c'est le ciel.
const zoomNuitFinie = 9.0;
const zoomNuitPleine = 8.0;

/// À partir d'ici, mes tables laissent leur place aux étoiles.
const zoomPremieresEtoiles = 8.7;

/// « Ma carte » s'ouvre de si loin qu'on voit la Terre entière.
const zoomTerreEntiere = 0.85;

/// Les niveaux du ciel : un par zoom, de la Terre entière jusqu'à ce que
/// chaque restaurant soit à sa vraie place.
const niveauxCiel = 9;

/// Une ville où j'ai mangé, et ses restaurants.
typedef VilleDuCiel = ({EndroitCarte ville, List<TableDuCiel> tables});

typedef TableDuCiel = ({
  String cle,
  double latitude,
  double longitude,
  int repas,
  DateTime? premiere,
});

/// Des restaurants qui ne font qu'une petite galaxie vue de loin : une
/// ville, plusieurs, ou un pays.
class AmasDuCiel {
  AmasDuCiel({
    required this.cle,
    required this.nom,
    required this.latitude,
    required this.longitude,
    required this.tables,
    required this.villes,
    required this.pays,
    required this.rayon,
    required this.rang,
    required this.cadre,
    required this.parent,
  });

  final String cle;
  final String nom;
  final double latitude;
  final double longitude;
  final int tables;

  /// Combien de villes et de pays il réunit.
  final int villes;
  final int pays;

  /// La place que prennent ses étoiles, en points.
  final double rayon;

  /// Quand il s'allume, de 0 (mon premier restaurant) à 1 (le dernier).
  final double rang;

  /// Tout ce qu'il réunit.
  final ({double sud, double ouest, double nord, double est}) cadre;

  /// La galaxie qu'il rejoint au niveau d'avant (un cran plus loin), et
  /// s'il en est le plus grand : elle le continue, les autres s'y fondent.
  final int parent;
  bool principal = false;
}

/// Un lien entre deux galaxies d'un même niveau, de la plus ancienne vers la
/// plus récente. [dans] : le lien qu'il rejoint un cran plus loin (`null` :
/// ses deux bouts n'y font qu'un) ; [principal] : ce lien-là le continue,
/// les autres s'y fondent.
typedef LienDuCiel = ({int de, int vers, int? dans, bool principal});

/// Le ciel à un niveau de zoom : ses galaxies et les liens entre elles.
typedef NiveauDuCiel = ({List<AmasDuCiel> amas, List<LienDuCiel> liens});

/// Un restaurant où j'ai mangé. [amas] : sa galaxie, à chaque niveau.
class EtoileDeMoi {
  EtoileDeMoi(this.table, this.rang, this.amas);

  final TableDuCiel table;
  final double rang;
  final List<int> amas;
}

/// Mon ciel : chaque restaurant est une étoile. De loin, ceux d'une ville
/// tournent ensemble ; en s'approchant, les galaxies se séparent, puis
/// s'ouvrent jusqu'à ce que chaque étoile soit au-dessus de son restaurant.
class CielDeMoi {
  const CielDeMoi({
    required this.niveaux,
    required this.etoiles,
    required this.villes,
  });

  static const vide = CielDeMoi(niveaux: [], etoiles: [], villes: 0);

  final List<NiveauDuCiel> niveaux;
  final List<EtoileDeMoi> etoiles;
  final int villes;

  bool get estVide => etoiles.isEmpty;

  /// Les galaxies qu'on voit à ce zoom.
  List<AmasDuCiel> amasAu(double zoom) => niveaux.isEmpty
      ? const []
      : niveaux[zoom.round().clamp(0, niveaux.length - 1)].amas;
}

/// Entre deux galaxies, la place de se lire chacune.
const _ecartAmas = 16.0;

/// Une seule étoile tient en un point ; cent font une belle galaxie, qui
/// ne mange jamais ses voisines.
double _rayonAmas(int tables) =>
    tables < 2 ? 3 : math.min(30, 4.5 + 2.3 * math.sqrt(tables));

/// De si loin, une galaxie porte le nom de son pays ; un peu plus près,
/// seulement si elle en réunit plusieurs villes.
const _zoomPays = 3;
const _zoomPaysReunis = 5;

/// « Belgique » plutôt que « Liège », vu de loin ([total] : mes tables dans
/// chaque pays) : le pays où elle a le plus de tables, si l'essentiel de
/// celles que j'y ai sont bien là. `null` : le nom de l'endroit.
String? _nomDeLoin(
  int zoom,
  GroupeEndroits g,
  int Function(EndroitCarte) tablesDe,
  Map<String, int> total,
) {
  if (zoom > _zoomPaysReunis) return null;
  final villes = {for (final e in g.membres) e.ville.cle}.length;
  if (zoom > _zoomPays && villes < 2) return null;
  final ici = <String, int>{};
  for (final e in g.membres) {
    if (e.pays case final p?) ici[p] = (ici[p] ?? 0) + tablesDe(e);
  }
  if (ici.isEmpty) return null;
  final (pays, n) = ici.entries
      .map((e) => (e.key, e.value))
      .reduce((a, b) => b.$2 > a.$2 ? b : a);
  final part = zoom > _zoomPays ? 0.9 : 0.5;
  return n > part * total[pays]! ? nomDuPays(pays) : null;
}

CielDeMoi cielDeMoi(List<VilleDuCiel> villes) {
  if (villes.isEmpty) return CielDeMoi.vide;
  // L'ordre où je les ai découverts : celui où ils s'allument.
  final toutes =
      <(TableDuCiel, String)>[
        for (final v in villes)
          for (final t in v.tables) (t, v.ville.cle),
      ]..sort((a, b) {
        final da = a.$1.premiere, db = b.$1.premiere;
        final n = da == null || db == null
            ? (da == null ? 1 : 0) - (db == null ? 1 : 0)
            : da.compareTo(db);
        return n != 0 ? n : a.$1.cle.compareTo(b.$1.cle);
      });
  if (toutes.isEmpty) return CielDeMoi.vide;
  final dernier = math.max(1, toutes.length - 1);
  final parVille = <String, List<int>>{};
  for (final (i, (_, ville)) in toutes.indexed) {
    (parVille[ville] ??= []).add(i);
  }

  final etoiles = [
    for (final (i, (t, _)) in toutes.indexed) EtoileDeMoi(t, i / dernier, []),
  ];
  final parNiveau = <List<AmasDuCiel>>[];
  int tablesDe(EndroitCarte e) => parVille[e.cle]?.length ?? 0;
  final parPays = <String, int>{};
  for (final v in villes) {
    if (v.ville.pays case final p?) {
      parPays[p] = (parPays[p] ?? 0) + tablesDe(v.ville);
    }
  }
  for (var zoom = 0; zoom < niveauxCiel; zoom++) {
    int tables(GroupeEndroits g) =>
        g.membres.fold(0, (n, e) => n + tablesDe(e));
    final groupes = reunirDeLoin(
      [for (final v in villes) v.ville],
      monde: 512.0 * math.pow(2, zoom),
      taille: (g) => 2 * _rayonAmas(tables(g)),
      ecart: _ecartAmas,
    );
    final amas = <AmasDuCiel>[];
    for (final (k, g) in groupes.indexed) {
      final miennes = [for (final e in g.membres) ...?parVille[e.cle]]..sort();
      if (miennes.isEmpty) continue;
      // Où vont la plupart de ses étoiles, un cran plus loin.
      var parent = 0;
      if (zoom > 0) {
        final voix = <int, int>{};
        for (final i in miennes) {
          voix.update(
            etoiles[i].amas[zoom - 1],
            (n) => n + 1,
            ifAbsent: () => 1,
          );
        }
        parent = voix.entries.reduce((a, b) => b.value > a.value ? b : a).key;
      }
      var sud = 90.0, nord = -90.0, ouest = 180.0, est = -180.0;
      for (final i in miennes) {
        etoiles[i].amas.add(amas.length);
        final t = etoiles[i].table;
        sud = math.min(sud, t.latitude);
        nord = math.max(nord, t.latitude);
        ouest = math.min(ouest, t.longitude);
        est = math.max(est, t.longitude);
      }
      amas.add(
        AmasDuCiel(
          cle: '$zoom:$k:${g.lieu.cle}',
          nom: _nomDeLoin(zoom, g, tablesDe, parPays) ?? g.lieu.nom,
          latitude: g.lieu.latitude,
          longitude: g.lieu.longitude,
          tables: miennes.length,
          villes: {for (final e in g.membres) e.ville.cle}.length,
          pays: {for (final e in g.membres) ?e.pays}.length,
          rayon: _rayonAmas(miennes.length),
          rang: etoiles[miennes.first].rang,
          cadre: (sud: sud, ouest: ouest, nord: nord, est: est),
          parent: parent,
        ),
      );
    }
    final premiers = <int, AmasDuCiel>{};
    for (final a in amas) {
      final p = premiers[a.parent];
      if (p == null || a.tables > p.tables) premiers[a.parent] = a;
    }
    for (final a in premiers.values) {
      a.principal = true;
    }
    parNiveau.add(amas);
  }

  // Un seul réseau, tracé de près ; chaque niveau plus loin le replie, sans
  // rien y ajouter : en s'éloignant, des liens se rejoignent, jamais un
  // lien n'apparaît ni ne disparaît.
  final amas = parNiveau.last;
  var liens = [
    for (final (a, b) in liensLegers([
      for (final a in amas) (a.latitude, a.longitude),
    ]))
      amas[a].rang <= amas[b].rang ? (a, b) : (b, a),
  ];
  // Du plus ancien au plus récent : c'est le plus ancien qui continue.
  double naissance((int, int) l) => math.max(amas[l.$1].rang, amas[l.$2].rang);
  liens.sort((a, b) => naissance(a).compareTo(naissance(b)));
  final niveaux = <NiveauDuCiel>[];
  for (var zoom = niveauxCiel - 1; zoom >= 0; zoom--) {
    final amas = parNiveau[zoom];
    final plusLoin = <(int, int)>[];
    final replies = <LienDuCiel>[];
    for (final (a, b) in liens) {
      final pa = amas[a].parent, pb = amas[b].parent;
      if (zoom == 0 || pa == pb) {
        replies.add((de: a, vers: b, dans: null, principal: false));
        continue;
      }
      final deja = plusLoin.indexWhere((l) => l == (pa, pb) || l == (pb, pa));
      if (deja < 0) plusLoin.add((pa, pb));
      replies.add((
        de: a,
        vers: b,
        dans: deja < 0 ? plusLoin.length - 1 : deja,
        principal: deja < 0,
      ));
    }
    niveaux.insert(0, (amas: amas, liens: replies));
    liens = plusLoin;
  }
  return CielDeMoi(niveaux: niveaux, etoiles: etoiles, villes: villes.length);
}

/// Les liens entre ces endroits (latitude, longitude) : peu, pour qu'on
/// puisse suivre chacun du regard.
///
/// · Le réseau le plus court qui les relie tous ;
/// · plus quelques boucles, là où aller d'un voisin à l'autre demandait un
///   long détour ; jamais plus de trois liens par endroit pour elles, ni
///   deux liens presque côte à côte.
List<(int, int)> liensLegers(List<(double, double)> endroits) {
  final n = endroits.length;
  if (n < 2) return [];
  final p = [
    for (final (lat, lng) in endroits)
      () {
        final phi = lat * math.pi / 180, lambda = lng * math.pi / 180;
        return (
          math.cos(phi) * math.sin(lambda),
          math.sin(phi),
          math.cos(phi) * math.cos(lambda),
        );
      }(),
  ];
  double scalaire(int o, int a, int b) =>
      (p[a].$1 - p[o].$1) * (p[b].$1 - p[o].$1) +
      (p[a].$2 - p[o].$2) * (p[b].$2 - p[o].$2) +
      (p[a].$3 - p[o].$3) * (p[b].$3 - p[o].$3);
  double d(int a, int b) => math.sqrt(scalaire(a, b, b));

  final paires = [
    for (var a = 0; a < n; a++)
      for (var b = a + 1; b < n; b++) (a, b, d(a, b)),
  ]..sort((x, y) => x.$3.compareTo(y.$3));
  final voisins = List.generate(n, (_) => <int>[]);
  final liens = <(int, int)>[];
  void relier(int a, int b) {
    voisins[a].add(b);
    voisins[b].add(a);
    liens.add((a, b));
  }

  final groupe = List.generate(n, (i) => i);
  int chef(int i) {
    while (groupe[i] != i) {
      i = groupe[i] = groupe[groupe[i]];
    }
    return i;
  }

  for (final (a, b, _) in paires) {
    final ca = chef(a), cb = chef(b);
    if (ca == cb) continue;
    groupe[ca] = cb;
    relier(a, b);
  }

  /// Le chemin de [a] à [b] par les liens dépasse-t-il [max] ?
  bool detour(int a, int b, double max) {
    final loin = List.filled(n, double.infinity)..[a] = 0;
    final faits = List.filled(n, false);
    while (true) {
      var i = -1;
      for (var k = 0; k < n; k++) {
        if (!faits[k] && loin[k] <= max && (i < 0 || loin[k] < loin[i])) i = k;
      }
      if (i < 0) return true;
      if (i == b) return false;
      faits[i] = true;
      for (final v in voisins[i]) {
        loin[v] = math.min(loin[v], loin[i] + d(i, v));
      }
    }
  }

  bool aLEcart(int a, int b) =>
      voisins[a].every((v) => scalaire(a, b, v) < 0.7 * d(a, b) * d(a, v));

  var boucles = n ~/ 5;
  for (final (a, b, l) in paires) {
    if (boucles == 0) break;
    if (l == 0 || voisins[a].length > 2 || voisins[b].length > 2) continue;
    if (!aLEcart(a, b) || !aLEcart(b, a)) continue;
    // Quelqu'un entre les deux : c'est par lui qu'on passe.
    var libre = true;
    for (var k = 0; k < n && libre; k++) {
      if (k != a && k != b) libre = scalaire(k, a, b) >= 0;
    }
    if (!libre || !detour(a, b, 3.2 * l)) continue;
    relier(a, b);
    boucles--;
  }
  return liens;
}

/// « 298 tables · 55 villes · 9 pays ». [pays] : 0 tant qu'on ne le sait
/// pas.
String compteursDuCiel(CielDeMoi ciel, {required int pays}) => ciel.estVide
    ? ''
    : [
        tr.nbTablesCiel(ciel.etoiles.length),
        tr.nbVilles(ciel.villes),
        if (pays > 0) tr.nbPaysCiel(pays),
      ].join(' · ');
