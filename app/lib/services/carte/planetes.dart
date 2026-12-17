import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../social/profil_public.dart';
import 'carte_des_tables.dart' show centreDesTables;
import 'ciel_de_moi.dart' show liensLegers;
import 'lieu_carte.dart';

/// Là où une personne a mangé, vu de si loin que des restaurants voisins ne
/// font qu'une étoile.
typedef EtoilePlanete = ({double latitude, double longitude, int tables});

/// La planète d'une personne que je suis : sa Terre, et ses étoiles.
class PlaneteDe {
  const PlaneteDe({
    required this.profil,
    required this.etoiles,
    required this.liens,
    required this.centre,
  });

  final ProfilPublic profil;

  /// La plus brillante d'abord : c'est elle qu'on voit de face.
  final List<EtoilePlanete> etoiles;
  final List<(int, int)> liens;

  /// Là où la regarder de face.
  final ({double latitude, double longitude}) centre;
}

/// Tout le monde y est ; au-delà, les personnes dont je vois le plus de
/// restaurants (une image par planète).
const nombreMaxPlanetes = 150;

const _etoilesMax = 24;

/// En degrés : plus près, deux restaurants font une seule étoile.
const _grain = 4.0;

/// Un lien de ma galaxie : deux planètes (leur rang dans
/// [MaGalaxie.planetes], [moiDansLaGalaxie] pour la mienne) qui vont dans
/// les mêmes restaurants, et de 0 à 1, à quel point.
typedef LienDeGalaxie = ({int de, int vers, double force});

const moiDansLaGalaxie = -1;

/// Ce qu'on voit plus loin que ma Terre : les personnes que je suis, autour
/// de moi.
class MaGalaxie {
  const MaGalaxie({
    required this.planetes,
    required this.liens,
    required this.places,
    required this.groupes,
  });

  static const vide = MaGalaxie(
    planetes: [],
    liens: [],
    places: [],
    groupes: [],
  );

  /// De la plus remplie à la moins remplie.
  final List<PlaneteDe> planetes;

  /// Peu de liens, les plus forts d'abord.
  final List<LienDeGalaxie> liens;

  /// Où flotte chaque planète ; moi au centre. Plus on a de restaurants en
  /// commun, plus on est près.
  final List<({double x, double y, double z})> places;

  /// Les personnes qui vont aux mêmes endroits baignent dans la même
  /// nébuleuse.
  final List<int> groupes;
}

/// Ma galaxie. Une personne dont je ne vois aucun restaurant n'y est pas.
/// [lieux] : la vue Amis, sans filtre (la base n'y met que ce que j'ai le
/// droit de voir).
MaGalaxie maGalaxie(
  Iterable<ProfilPublic> personnes,
  Iterable<LieuCarte> lieux,
) {
  final chez = <String, List<LieuCarte>>{};
  for (final l in lieux) {
    for (final id in l.idsVisages) {
      (chez[id] ??= []).add(l);
    }
  }
  final suivies =
      [
        for (final p in personnes)
          if (chez.containsKey(p.id)) p,
      ]..sort((a, b) {
        final n = chez[b.id]!.length.compareTo(chez[a.id]!.length);
        return n != 0 ? n : a.pseudo.compareTo(b.pseudo);
      });
  final montrees = suivies.take(nombreMaxPlanetes).toList();
  final liens = _liens(montrees, lieux, chez);
  return MaGalaxie(
    planetes: [for (final p in montrees) _planete(p, chez[p.id]!)],
    liens: liens,
    places: _placer(montrees.length, liens),
    groupes: _groupes(montrees.length, liens),
  );
}

/// Deux personnes sont liées par les restaurants où elles sont allées
/// toutes les deux (deux au moins). Un endroit où tout le monde va compte
/// moins ; chacune garde ses deux liens les plus forts, moi mes cinq.
List<LienDeGalaxie> _liens(
  List<ProfilPublic> qui,
  Iterable<LieuCarte> lieux,
  Map<String, List<LieuCarte>> chez,
) {
  final rang = {for (final (i, p) in qui.indexed) p.id: i};
  final communs = <(int, int), ({int n, double poids})>{};
  for (final l in lieux) {
    final la = [
      if (l.visiteParMoi) moiDansLaGalaxie,
      for (final id in l.idsVisages.toSet()) ?rang[id],
    ]..sort();
    for (var i = 0; i < la.length; i++) {
      for (var j = i + 1; j < la.length; j++) {
        final avant = communs[(la[i], la[j])] ?? (n: 0, poids: 0.0);
        communs[(la[i], la[j])] = (
          n: avant.n + 1,
          poids: avant.poids + 1 / math.sqrt(la.length - 1),
        );
      }
    }
  }
  int tables(int i) => chez[qui[i].id]!.length;
  final notes =
      [
        for (final MapEntry(key: (a, b), value: c) in communs.entries)
          if (c.n >= 2)
            (
              de: a,
              vers: b,
              // Deux gros mangeurs se croisent forcément un peu.
              force:
                  c.poids /
                  math.sqrt(
                    4 + (a < 0 ? tables(b) : math.min(tables(a), tables(b))),
                  ),
            ),
      ]..sort((a, b) {
        final n = b.force.compareTo(a.force);
        if (n != 0) return n;
        return a.de != b.de ? a.de.compareTo(b.de) : a.vers.compareTo(b.vers);
      });
  if (notes.isEmpty) return const [];
  final plusFort = notes.first.force;
  final gardes = <LienDeGalaxie>[];
  final combien = <int, int>{};
  for (final l in notes) {
    final plein =
        (combien[l.de] ?? 0) >= (l.de < 0 ? 5 : 2) ||
        (combien[l.vers] ?? 0) >= 2;
    if (plein) continue;
    for (final i in [l.de, l.vers]) {
      combien[i] = (combien[i] ?? 0) + 1;
    }
    gardes.add((
      de: l.de,
      vers: l.vers,
      force: math.pow(l.force / plusFort, 0.7).toDouble(),
    ));
  }
  return gardes;
}

List<int> _groupes(int n, List<LienDeGalaxie> liens) {
  final groupe = [for (var i = 0; i < n; i++) i];
  final max = (n ~/ 4).clamp(3, 9);
  for (final l in liens) {
    if (l.de < 0) continue;
    final a = groupe[l.de], b = groupe[l.vers];
    if (a == b) continue;
    if (groupe.where((g) => g == a || g == b).length > max) continue;
    for (var i = 0; i < n; i++) {
      if (groupe[i] == b) groupe[i] = a;
    }
  }
  final rangs = <int, int>{};
  return [for (final g in groupe) rangs.putIfAbsent(g, () => rangs.length)];
}

/// Les liens tirent, les planètes se repoussent, et chacune cherche sa
/// distance à moi : rien ne s'aligne. Toujours pareil pour les mêmes
/// personnes.
List<({double x, double y, double z})> _placer(
  int n,
  List<LienDeGalaxie> liens,
) {
  final h = math.Random(11);
  final large = 150 + 34 * math.sqrt(n);
  final avecMoi = {
    for (final l in liens)
      if (l.de < 0) l.vers: l.force,
  };
  final distance = [
    for (var i = 0; i < n; i++)
      switch (avecMoi[i]) {
        final f? => 178 - 62 * f,
        null => 135 + (large - 135) * math.sqrt(h.nextDouble()),
      },
  ];
  final p = [
    for (var i = 0; i < n; i++)
      () {
        final haut = h.nextDouble() * 2 - 1, a = h.nextDouble() * 2 * math.pi;
        final r = math.sqrt(1 - haut * haut);
        return [
          r * math.cos(a) * distance[i],
          haut * distance[i],
          r * math.sin(a) * distance[i],
        ];
      }(),
  ];
  void pousser(int a, int b, double voulu, double raideur) {
    final d = [for (var k = 0; k < 3; k++) p[b][k] - p[a][k]];
    final l = math.max(1.0, math.sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2]));
    final f = (l - voulu) / l * raideur;
    for (var k = 0; k < 3; k++) {
      p[a][k] += d[k] * f;
      p[b][k] -= d[k] * f;
    }
  }

  for (var tour = 0; tour < 260; tour++) {
    for (final l in liens) {
      if (l.de >= 0) pousser(l.de, l.vers, 150 - 48 * l.force, 0.06);
    }
    for (var a = 0; a < n; a++) {
      for (var b = a + 1; b < n; b++) {
        final dx = p[a][0] - p[b][0], dy = p[a][1] - p[b][1];
        final dz = p[a][2] - p[b][2];
        // De face, la profondeur sépare moins.
        if (dx * dx + dy * dy + dz * dz * 0.25 < 118 * 118) {
          pousser(a, b, 130, 0.12);
        }
      }
      // Au premier regard, personne n'est caché derrière moi.
      final face = math.sqrt(p[a][0] * p[a][0] + p[a][1] * p[a][1]);
      if (face < 105) {
        final f = 1 + (105 / math.max(face, 1) - 1) * 0.2;
        p[a][0] *= f;
        p[a][1] *= f;
        p[a][2] *= 0.94;
      }
      final l = math.sqrt(
        p[a][0] * p[a][0] + p[a][1] * p[a][1] + p[a][2] * p[a][2],
      );
      final f = 1 + (distance[a] / math.max(l, 1) - 1) * 0.1;
      for (var k = 0; k < 3; k++) {
        p[a][k] *= f;
      }
    }
  }
  // Un téléphone est plus haut que large.
  return [for (final q in p) (x: q[0] * 0.74, y: q[1] * 1.32, z: q[2])];
}

PlaneteDe _planete(ProfilPublic profil, List<LieuCarte> lieux) {
  final etoiles = etoilesDeLoin([
    for (final l in lieux) (latitude: l.latitude, longitude: l.longitude),
  ]);
  return PlaneteDe(
    profil: profil,
    etoiles: etoiles,
    liens: liensLegers([for (final e in etoiles) (e.latitude, e.longitude)]),
    centre: centreDesTables([
      for (final l in lieux) (latitude: l.latitude, longitude: l.longitude),
    ]),
  );
}

List<EtoilePlanete> etoilesDeLoin(
  Iterable<({double latitude, double longitude})> endroits,
) {
  final cases = <(int, int), List<({double latitude, double longitude})>>{};
  for (final e in endroits) {
    final cle = ((e.latitude / _grain).round(), (e.longitude / _grain).round());
    (cases[cle] ??= []).add(e);
  }
  final etoiles = [
    for (final c in cases.values)
      (
        latitude: c.fold(0.0, (n, e) => n + e.latitude) / c.length,
        longitude: c.fold(0.0, (n, e) => n + e.longitude) / c.length,
        tables: c.length,
      ),
  ]..sort((a, b) => b.tables.compareTo(a.tables));
  return etoiles.take(_etoilesMax).toList();
}

/// Les côtes du monde (latitude, longitude, latitude…), assez fines pour une
/// planète dans la main. Lues hors du fil de l'interface.
Future<List<Float64List>> chargerTerres([AssetBundle? bundle]) async => compute(
  terresDepuisJson,
  await (bundle ?? rootBundle).loadString('assets/carte/terres.json'),
);

/// [lon×100, lat×100, …] par tracé. Les îlots et les détails qu'on ne
/// verrait pas sont laissés de côté.
List<Float64List> terresDepuisJson(String json) {
  const pas = 0.7, petite = 1.6;
  final terres = <Float64List>[];
  for (final trace in (jsonDecode(json) as List).cast<List>()) {
    final points = <double>[];
    var haut = -90.0, bas = 90.0, gauche = 180.0, droite = -180.0;
    for (var i = 0; i + 1 < trace.length; i += 2) {
      final lng = (trace[i] as num) / 100, lat = (trace[i + 1] as num) / 100;
      haut = math.max(haut, lat);
      bas = math.min(bas, lat);
      gauche = math.min(gauche, lng);
      droite = math.max(droite, lng);
      if (points.isEmpty ||
          (points[points.length - 2] - lat).abs() + (points.last - lng).abs() >=
              pas) {
        points
          ..add(lat)
          ..add(lng);
      }
    }
    if (points.length >= 6 && (haut - bas) + (droite - gauche) >= petite) {
      terres.add(Float64List.fromList(points));
    }
  }
  return terres;
}
