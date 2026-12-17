import 'dart:convert';
import 'dart:math' as math;

import 'package:app/services/carte/nouveautes_carte.dart';
import 'package:app/services/carte/regroupement_tables.dart';
import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Liège, au milieu de l'écran d'un téléphone.
const _lat = 50.64;
const _lng = 5.57;
const _largeur = 390.0;
const _hauteur = 844.0;
const _sure = (g: 0.0, h: 100.0, d: 390.0, b: 700.0);

TableCarte _table(
  String cle,
  double lat,
  double lng, {
  String ville = 'Liège',
  String? quartier,
  String? pays = 'Belgique',
  GrandeVille? grandeVille,
  bool nouvelle = false,
  bool faite = false,
}) => TableCarte(
  cle: cle,
  latitude: lat,
  longitude: lng,
  nom: cle,
  note: '4,5',
  valeurNote: 4.5,
  faite: faite,
  nouvelle: nouvelle,
  enregistree: false,
  vue: false,
  enVogue: false,
  etendue: false,
  personnes: 2,
  ville: ville,
  quartier: quartier,
  pays: pays,
  grandeVille: grandeVille,
);

PlaceurTables _placeur(List<TableCarte> tables) => PlaceurTables(
  tables,
  largeurEtiquette: (_, {required grande, required choisie}) =>
      choisie ? 120 : 54,
  largeurNom: (nom) => nom.length * 7.0,
);

VueTables _vue(double zoom, {double lat = _lat, double lng = _lng}) =>
    VueTables(
      latitude: lat,
      longitude: lng,
      zoom: zoom,
      largeur: _largeur,
      hauteur: _hauteur,
      sure: _sure,
    );

LieuCarte _lieu(
  String nom,
  String ville,
  double lat,
  double lng, {
  DateTime? premiere,
}) => LieuCarte(
  restaurantId: nom,
  nom: nom,
  ville: ville,
  latitude: lat,
  longitude: lng,
  amis: 1,
  visiteParMoi: premiere != null,
  maPremiereVisite: premiere,
);

/// Les bulles qui se touchent à l'écran, deux par deux.
List<String> _chevauchements(Iterable<BulleTables> bulles, double zoom) {
  final monde = 512 * math.pow(2, zoom);
  final liste = bulles.toList();
  return [
    for (final (i, a) in liste.indexed)
      for (final b in liste.skip(i + 1))
        if ((
              mercator(a.latitude, a.longitude),
              mercator(b.latitude, b.longitude),
            )
            case (final p, final q)
            when math.sqrt(math.pow(p.x - q.x, 2) + math.pow(p.y - q.y, 2)) *
                    monde <
                (a.diametre + b.diametre) / 2)
          '${a.nom ?? a.id} et ${b.nom ?? b.id}',
  ];
}

// Là où le propriétaire a vu des communes rangées en grille, à côté
// d'elles-mêmes.
const _communes = {
  'Liège': (50.633, 5.567, 15),
  'Seraing': (50.598, 5.510, 4),
  'Chaudfontaine': (50.583, 5.634, 2),
  'Trooz': (50.573, 5.690, 1),
  'Beyne-Heusay': (50.623, 5.655, 1),
  'Saint-Nicolas': (50.628, 5.534, 1),
  'Namur': (50.467, 4.867, 4),
  'Bruxelles': (50.847, 4.352, 2),
  'Anderlecht': (50.836, 4.314, 1),
  'Ganshoren': (50.871, 4.317, 1),
};

List<TableCarte> _tablesDesCommunes() => [
  for (final MapEntry(key: ville, value: (lat, lng, n)) in _communes.entries)
    for (var i = 0; i < n; i++)
      _table(
        '$ville $i',
        lat,
        lng,
        ville: ville,
        grandeVille: lng < 4.5
            ? _bruxelles
            : ville == 'Namur'
            ? null
            : _liege,
      ),
];

const _bruxelles = (nom: 'Bruxelles', latitude: 50.835, longitude: 4.331);
const _liege = (nom: 'Liège', latitude: 50.63, longitude: 5.58);

EndroitCarte _ville(
  String nom,
  double lat,
  double lng,
  int poids, {
  GrandeVille? grande,
  String pays = 'Belgique',
}) => EndroitCarte(
  cle: nom,
  nom: nom,
  latitude: lat,
  longitude: lng,
  poids: poids,
  grandeVille: grande,
  pays: pays,
);

/// Ces endroits, vus à [zoom], chaque groupe par son nom.
Map<String, int> _vusDeLoin(List<EndroitCarte> endroits, double zoom) => {
  for (final g in reunirDeLoin(
    endroits,
    monde: 512 * math.pow(2, zoom).toDouble(),
    taille: (_) => 40,
  ))
    g.lieu.nom: g.poids,
};

void main() {
  test('les niveaux de zoom de la maquette, à l’échelle de Mapbox', () {
    expect(bandeDeZoom(1.6), 0);
    expect(bandeDeZoom(5.4), 1);
    expect(bandeDeZoom(11.2), 2);
    expect(bandeDeZoom(13.4), 3);
  });

  test('de près, chaque table a son étiquette, la pointe vers elle', () {
    final placeur = _placeur([
      _table('a', _lat, _lng),
      _table('b', _lat, _lng + 0.0012),
    ]);
    final reperes = placeur.placer(_vue(16));
    final etiquettes = reperes.whereType<EtiquetteTable>().toList();
    expect(etiquettes.map((e) => e.table.cle), unorderedEquals(['a', 'b']));
    expect(etiquettes.every((e) => e.sens == SensEtiquette.haut), isTrue);
  });

  test('sous la recherche, l’étiquette passe en dessous de sa table', () {
    // À 120 points du haut de l'écran : au-dessus, elle irait sous la
    // recherche (100 points).
    final lat = _lat + (_hauteur / 2 - 120) / 147100;
    final placeur = _placeur([_table('haut', lat, _lng)]);
    final e = placeur.placer(_vue(16)).whereType<EtiquetteTable>().single;
    expect(e.sens, SensEtiquette.bas);
  });

  test('une table seule qui passe le bord s’en va sans devenir une bulle', () {
    final placeur = _placeur([_table('a', _lat, _lng)]);
    const degresParPoint = 360 / (512 * 65536);
    // Vers chaque bord, et vers les coins, quart de point par quart de point.
    for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1)]) {
      for (var i = 0; i < 1800; i++) {
        final reperes = placeur.placer(
          _vue(
            16,
            lat: _lat + dy * i / 4 * degresParPoint * 0.634,
            lng: _lng + dx * i / 4 * degresParPoint,
          ),
        );
        expect(
          reperes.whereType<BulleTables>(),
          isEmpty,
          reason: 'vers ($dx, $dy), à ${i / 4} points',
        );
      }
    }
  });

  test('la table choisie montre son nom en plus', () {
    final placeur = _placeur([
      _table('a', _lat, _lng),
      _table('b', _lat, _lng + 0.0012),
    ]);
    final e = placeur
        .placer(_vue(16), choisie: 'b')
        .whereType<EtiquetteTable>()
        .firstWhere((e) => e.table.cle == 'b');
    expect(e.choisie, isTrue);
  });

  test('serrées, les tables se rangent dans une bulle qui les compte', () {
    final tables = [
      for (var i = 0; i < 12; i++)
        _table('t$i', _lat + i * 0.00004, _lng + i * 0.00005),
    ];
    final reperes = _placeur(tables).placer(_vue(12.5));
    final bulles = reperes.whereType<BulleTables>().toList();
    expect(bulles, isNotEmpty);
    final comptees =
        bulles.fold(0, (n, b) => n + b.tables) +
        reperes.whereType<EtiquetteTable>().length;
    expect(comptees, 12);
  });

  test('de loin, une bulle par ville, avec son nom', () {
    final tables = [
      for (var i = 0; i < 5; i++)
        _table('l$i', _lat + i * 0.002, _lng, ville: 'Liège'),
      for (var i = 0; i < 3; i++)
        _table('b$i', 50.85 + i * 0.002, 4.35, ville: 'Bruxelles'),
    ];
    final bulles = _placeur(
      tables,
    ).placer(_vue(7, lat: 50.7, lng: 4.9)).whereType<BulleTables>().toList();
    expect(
      {for (final b in bulles) b.nom: b.tables},
      {'Liège': 5, 'Bruxelles': 3},
    );
  });

  test('de loin, une ville est à sa vraie place ou dans sa voisine', () {
    final placeur = _placeur(_tablesDesCommunes());
    for (var zoom = 3.6; zoom < 11.8; zoom += 0.1) {
      final reperes = placeur.placer(_vue(zoom, lat: 50.65, lng: 5));
      final bulles = reperes.whereType<BulleTables>().toList();
      expect(_chevauchements(bulles, zoom), isEmpty, reason: 'zoom $zoom');
      for (final b in bulles) {
        final (lat, lng, _) = _communes[b.id.split(':').last]!;
        expect(b.latitude, closeTo(lat, 1e-9), reason: b.id);
        expect(b.longitude, closeTo(lng, 1e-9), reason: b.id);
      }
      // Rien ne se perd tant que tout est à l'écran, loin du bord.
      if (zoom < 7.2) {
        expect(
          bulles.fold(0, (n, b) => n + b.tables) +
              reperes.whereType<EtiquetteTable>().length,
          32,
          reason: '$zoom',
        );
      }
    }
  });

  test('la Belgique de loin : Liège et Bruxelles, pas leurs communes', () {
    final placeur = _placeur(_tablesDesCommunes());
    final bulles = placeur
        .placer(_vue(5.4, lat: 50.65, lng: 5))
        .whereType<BulleTables>();
    expect(
      {for (final b in bulles) b.nom: b.tables},
      {'Liège': 24, 'Namur': 4, 'Bruxelles': 4},
    );
  });

  group('le nom d’un groupe', () {
    final communes = [
      _ville('Anderlecht', 50.827, 4.299, 8, grande: _bruxelles),
      _ville('Ixelles', 50.818, 4.373, 5, grande: _bruxelles),
      _ville('Etterbeek', 50.835, 4.395, 4, grande: _bruxelles),
      _ville('Uccle', 50.805, 4.350, 4, grande: _bruxelles),
    ];
    final liege = _ville('Liège', 50.64, 5.57, 9, grande: _liege);

    test('mes tables un peu partout dans Bruxelles : « Bruxelles », en son '
        'centre', () {
      expect(_vusDeLoin([...communes, liege], 6), {
        'Bruxelles': 21,
        'Liège': 9,
      });
      final g = reunirDeLoin(
        [...communes, liege],
        monde: 512 * 64,
        taille: (_) => 40,
      ).first;
      expect(g.lieu.latitude, _bruxelles.latitude);
      expect(g.lieu.longitude, _bruxelles.longitude);
    });

    test('toutes à Anderlecht : « Anderlecht »', () {
      expect(_vusDeLoin([communes.first, liege], 6), {
        'Anderlecht': 8,
        'Liège': 9,
      });
      // Une seule ailleurs dans Bruxelles n'y change rien.
      final seule = _ville('Forest', 50.816, 4.337, 1, grande: _bruxelles);
      final presque = _ville(
        'Anderlecht',
        50.827,
        4.299,
        12,
        grande: _bruxelles,
      );
      expect(_vusDeLoin([presque, seule], 6), {'Anderlecht': 13});
    });

    test('la commune de Bruxelles a des tables : il se pose sur elles', () {
      final centre = _ville('Bruxelles', 50.847, 4.352, 3, grande: _bruxelles);
      final g = reunirDeLoin(
        [...communes, centre],
        monde: 512 * 64,
        taille: (_) => 40,
      ).single;
      expect(g.lieu.cle, 'Bruxelles');
      expect(g.lieu.latitude, 50.847);
    });

    test('deux communes voisines, le reste de la ville à côté : elles '
        'gardent le nom de la plus grande', () {
      final zoom = 10.2;
      final vus = _vusDeLoin([
        _ville('Bruxelles', 50.856, 4.335, 30, grande: _bruxelles),
        _ville('Ixelles', 50.805, 4.383, 7, grande: _bruxelles),
        _ville('Etterbeek', 50.812, 4.395, 6, grande: _bruxelles),
      ], zoom);
      expect(vus, {'Bruxelles': 30, 'Ixelles': 13});
    });

    test('tout un pays, sans ville qui domine : son nom, sur l’une de ses '
        'villes', () {
      final vus = [
        _ville('Liège', 50.64, 5.57, 9, grande: _liege),
        _ville('Bruxelles', 50.85, 4.35, 8, grande: _bruxelles),
        _ville('Gand', 51.05, 3.72, 4),
      ];
      expect(_vusDeLoin(vus, 2), {'Belgique': 21});
      final g = reunirDeLoin(vus, monde: 2048, taille: (_) => 40).single;
      expect(vus.map((v) => v.latitude), contains(g.lieu.latitude));
      // Une ville qui domine garde le sien.
      expect(
        _vusDeLoin([_ville('Liège', 50.64, 5.57, 40), ...vus.skip(1)], 2),
        {'Liège': 52},
      );
    });

    test('plusieurs quartiers d’une même ville : le nom de la ville', () {
      final ville = _ville('Liège', 50.64, 5.57, 9);
      EndroitCarte quartier(String nom, double lng, int n) => EndroitCarte(
        cle: 'Liège|$nom',
        nom: nom,
        latitude: 50.64,
        longitude: lng,
        poids: n,
        ville: ville,
      );
      final quartiers = [
        quartier('Carré', 5.570, 5),
        quartier('Guillemins', 5.574, 4),
      ];
      expect(_vusDeLoin(quartiers, 10), {'Liège': 9});
      expect(_vusDeLoin(quartiers, 15), {'Carré': 5, 'Guillemins': 4});
    });
  });

  test('deux villes du même nom, loin l’une de l’autre, en sont deux', () {
    final bulles = _placeur([
      _table('a', 50.633, 5.525, ville: 'Saint-Nicolas'),
      _table('b', 51.165, 4.143, ville: 'Saint-Nicolas'),
    ]).placer(_vue(7, lat: 50.9, lng: 4.9));
    expect([
      for (final e in bulles.cast<EtiquetteTable>())
        (e.table.latitude, e.table.longitude),
    ], unorderedEquals([(50.633, 5.525), (51.165, 4.143)]));
  });

  test('glisser la carte ne change pas les bulles de loin', () {
    final placeur = _placeur(_tablesDesCommunes());
    Map<String, Object> bulles(double lng) => {
      for (final r in placeur.placer(_vue(6, lat: 50.65, lng: lng)))
        r.id: switch (r) {
          BulleTables(:final tables) => tables,
          EtiquetteTable(:final sens, :final dx) => (sens, dx),
          CiblePays(:final pays) => pays,
        },
    };
    final depart = bulles(5);
    for (var lng = 4.6; lng < 5.4; lng += 0.05) {
      expect(bulles(lng), depart);
    }
  });

  test('toucher une bulle qui en réunit plusieurs la défait', () {
    final placeur = _placeur(_tablesDesCommunes());
    BulleTables liege(double zoom) => placeur
        .placer(_vue(zoom, lat: 50.633, lng: 5.567))
        .whereType<BulleTables>()
        .firstWhere((b) => b.nom == 'Liège');
    final avant = liege(5.4);
    expect(avant.zoomOuverture, inInclusiveRange(6.4, zoomVille));
    expect(liege(avant.zoomOuverture!).tables, lessThan(avant.tables));
  });

  test('de près, une bulle est au milieu de ses tables, sans en toucher '
      'une autre', () {
    // Une ville dense, tirée au hasard (toujours la même).
    final hasard = math.Random(4);
    double ecart() =>
        (hasard.nextDouble() + hasard.nextDouble() + hasard.nextDouble()) /
            1.5 -
        1;
    final tables = [
      for (var i = 0; i < 350; i++)
        _table(
          't$i',
          _lat + ecart() * 0.06,
          _lng + ecart() * 0.09,
          nouvelle: i % 17 == 0,
          faite: i % 5 == 0,
        ),
    ];
    final parCle = {for (final t in tables) t.cle: t};
    final placeur = _placeur(tables);
    for (var zoom = 11.9; zoom < 16; zoom += 0.3) {
      for (var i = 0; i < 12; i++) {
        final reperes = placeur.placer(
          _vue(zoom, lat: _lat + (i % 4) * 0.004, lng: _lng + (i ~/ 4) * 0.006),
        );
        final bulles = reperes.whereType<BulleTables>().toList();
        expect(_chevauchements(bulles, zoom), isEmpty, reason: 'zoom $zoom');
        for (final b in bulles) {
          final dedans = [for (final c in b.cles) parCle[c]!];
          final lng =
              dedans.fold(0.0, (s, t) => s + t.longitude) / dedans.length;
          expect(b.longitude, closeTo(lng, 1e-6));
        }
      }
    }
  });

  group('une table seule montre sa note, jamais une bulle « 1 »', () {
    // Des villes denses et des villages, dans toute la Belgique, tirés au
    // hasard (toujours les mêmes).
    final hasard = math.Random(7);
    double ecart() => hasard.nextDouble() + hasard.nextDouble() - 1;
    final tables = [
      for (final (ville, lat, lng, n) in const [
        ('Liège', 50.633, 5.567, 160),
        ('Bruxelles', 50.847, 4.352, 120),
        ('Gand', 51.054, 3.725, 30),
      ])
        for (var i = 0; i < n; i++)
          _table(
            '$ville $i',
            lat + ecart() * 0.05,
            lng + ecart() * 0.08,
            ville: ville,
            quartier: 'Q${i % 11}',
            nouvelle: i % 13 == 0,
          ),
      for (var i = 0; i < 70; i++)
        _table(
          'village $i',
          50.6 + ecart() * 0.8,
          4.7 + ecart() * 1.6,
          ville: 'Village $i',
          nouvelle: i % 9 == 0,
        ),
    ];
    final parCle = {for (final t in tables) t.cle: t};
    const centres = [
      (50.633, 5.567),
      (50.847, 4.352),
      (50.6, 4.7),
      (50.4, 5.0),
    ];

    /// Où est cette table à l'écran.
    (double, double) ecran(TableCarte t, VueTables v) {
      final monde = 512 * math.pow(2, v.zoom);
      final p = mercator(t.latitude, t.longitude);
      final c = mercator(v.latitude, v.longitude);
      return (
        _largeur / 2 + (p.x - c.x) * monde,
        _hauteur / 2 + (p.y - c.y) * monde,
      );
    }

    /// L'étiquette telle qu'on la voit, sans sa pointe.
    Boite boite(EtiquetteTable e, VueTables v) {
      final (x, y) = ecran(e.table, v);
      final l = e.choisie ? 120.0 : 54.0;
      final h = v.zoom >= zoomGrandesEtiquettes ? 29.0 : 26.0;
      final g = x - l / 2 + e.dx;
      return switch (e.sens) {
        SensEtiquette.haut => (g: g, h: y - h - 7, d: g + l, b: y - 7),
        SensEtiquette.bas => (g: g, h: y + 7, d: g + l, b: y + h + 7),
        SensEtiquette.droite => (
          g: x + 7,
          h: y - h / 2,
          d: x + 7 + l,
          b: y + h / 2,
        ),
        SensEtiquette.gauche => (
          g: x - 7 - l,
          h: y - h / 2,
          d: x - 7,
          b: y + h / 2,
        ),
      };
    }

    bool touche(Boite a, Boite b) =>
        a.g < b.d && a.d > b.g && a.h < b.b && a.b > b.h;

    test('à tous les zooms, rien ne se chevauche et rien ne se perd', () {
      final placeur = _placeur(tables);
      var seulesDeLoin = 0;
      for (var zoom = zoomLumieres; zoom < 16.5; zoom += 0.15) {
        for (final (lat, lng) in centres) {
          final v = _vue(zoom, lat: lat, lng: lng);
          final reperes = placeur.placer(v);
          final ou = 'zoom ${zoom.toStringAsFixed(2)}, $lat $lng';
          final bulles = reperes.whereType<BulleTables>().toList();
          final etiquettes = reperes.whereType<EtiquetteTable>().toList();
          if (bandeDeZoom(zoom) < 3) seulesDeLoin += etiquettes.length;
          final boites = [for (final e in etiquettes) boite(e, v)];
          for (final (i, a) in boites.indexed) {
            for (final b in boites.skip(i + 1)) {
              expect(touche(a, b), isFalse, reason: 'étiquettes, $ou');
            }
            for (final b in bulles) {
              final (x, y) = ecran(_table('', b.latitude, b.longitude), v);
              final r = b.diametre / 2;
              expect(
                touche(a, (g: x - r, h: y - r, d: x + r, b: y + r)),
                isFalse,
                reason: 'une étiquette et une bulle, $ou',
              );
            }
          }
          final montrees = {
            for (final b in bulles) ...b.cles,
            for (final e in etiquettes) e.table.cle,
          };
          for (final b in bulles) {
            expect(b.tables, greaterThan(1), reason: ou);
          }
          for (final t in parCle.values) {
            final (x, y) = ecran(t, v);
            if (x < 90 || x > 300 || y < 190 || y > 610) continue;
            expect(montrees, contains(t.cle), reason: ou);
          }
        }
      }
      expect(seulesDeLoin, greaterThan(100));
    });

    test('avec une table choisie, les autres gardent leur note', () {
      final placeur = _placeur(tables);
      for (var zoom = zoomLumieres; zoom < 16.5; zoom += 0.3) {
        for (final (i, (lat, lng)) in centres.indexed) {
          final v = _vue(zoom, lat: lat, lng: lng);
          final reperes = placeur.placer(v, choisie: 'village ${i * 5}');
          final montrees = {
            for (final b in reperes.whereType<BulleTables>()) ...b.cles,
            for (final e in reperes.whereType<EtiquetteTable>()) e.table.cle,
          };
          for (final t in parCle.values) {
            final (x, y) = ecran(t, v);
            if (x < 90 || x > 300 || y < 190 || y > 610) continue;
            expect(montrees, contains(t.cle), reason: 'zoom $zoom, $lat');
          }
        }
      }
    });

    test('touchée de loin : son nom, et le reste s’estompe', () {
      final reperes = _placeur([
        _table('seule', 50.4, 5.2, ville: 'Durbuy'),
        for (var i = 0; i < 4; i++) _table('l$i', _lat, _lng),
      ]).placer(_vue(7, lat: 50.5, lng: 5.2), choisie: 'seule');
      final e = reperes.whereType<EtiquetteTable>().single;
      expect(e.choisie, isTrue);
      expect(e.attenuee, isFalse);
      expect(reperes.whereType<BulleTables>().single.attenuee, isTrue);
    });
  });

  test('du monde entier, de quoi toucher chaque pays', () {
    final tables = [
      _table('l', _lat, _lng),
      _table('p', 48.86, 2.34, ville: 'Paris', pays: 'France'),
      _table('x', 10, 10, ville: '', pays: null),
    ];
    final cibles = _placeur(
      tables,
    ).placer(_vue(1.6, lat: 48, lng: 5)).whereType<CiblePays>().toList();
    expect(cibles.map((c) => c.pays), unorderedEquals(['Belgique', 'France']));
  });

  group('nouveautés', () {
    var maintenant = DateTime(2026, 12, 16, 12);
    NouveautesCarte nouveautes() =>
        NouveautesCarte(maintenant: () => maintenant);

    setUp(() {
      maintenant = DateTime(2026, 12, 16, 12);
      SharedPreferences.setMockInitialValues({});
    });

    test('suivre quelqu’un ne rend pas nouveaux ses anciens '
        'restaurants', () async {
      final n = nouveautes();
      await n.charger();
      n.connaitre({'avant': null, 'depuis': DateTime(2026, 12, 14)});
      expect(n.nouvelle('avant'), isFalse);
      expect(n.nouvelle('depuis'), isTrue);
      expect(n.nouvelle('jamais vue'), isFalse);
    });

    test('nouvelle jusqu’à ce qu’on l’ouvre, « vu » pendant vingt-quatre '
        'heures', () async {
      final n = nouveautes();
      await n.charger();
      n.connaitre({'b': DateTime(2026, 12, 14)});
      expect(n.vueRecemment('b'), isFalse);

      expect(n.ouvrir('b'), isTrue);
      expect(n.nouvelle('b'), isFalse);
      expect(n.vueRecemment('b'), isTrue);
      expect(n.ouvrir('b'), isFalse, reason: 'rien ne change à l’écran');

      // Passé minuit, toujours « vu ».
      maintenant = DateTime(2026, 12, 17, 11);
      expect(n.vueRecemment('b'), isTrue);
      maintenant = DateTime(2026, 12, 17, 13);
      expect(n.vueRecemment('b'), isFalse);
      expect(n.nouvelle('b'), isFalse);
    });

    test('nouvelle pendant trente jours seulement', () async {
      final n = nouveautes();
      await n.charger();
      n.connaitre({'c': DateTime(2026, 12, 16)});
      maintenant = DateTime(2026, 12, 16 + joursNouveaute - 1);
      expect(n.nouvelle('c'), isTrue);
      maintenant = DateTime(2026, 12, 16 + joursNouveaute);
      expect(n.nouvelle('c'), isFalse);
    });

    test('ce qui a été vu se retrouve au lancement suivant', () async {
      final n = nouveautes();
      await n.charger();
      n.ouvrir('d');
      await Future<void>.delayed(Duration.zero);
      final apres = nouveautes();
      await apres.charger();
      apres.connaitre({'d': DateTime(2026, 12, 15)});
      expect(apres.nouvelle('d'), isFalse);
      expect(apres.vueRecemment('d'), isTrue);
    });

    test('une table ouverte avec une version d’avant reste vue', () async {
      final jour = DateTime.utc(2026, 12, 10).difference(DateTime.utc(1970));
      SharedPreferences.setMockInitialValues({
        'carte_tables_ouvertes': jsonEncode({'e': jour.inDays}),
      });
      final n = nouveautes();
      await n.charger();
      n.connaitre({'e': DateTime(2026, 12, 9)});
      expect(n.nouvelle('e'), isFalse);
      expect(n.vueRecemment('e'), isFalse);
    });
  });

  group('présentateur', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('les pays des tables, pour leur contour', () async {
      final p = PresentateurTables(
        endroitsDe: (points) async => {
          for (final cle in points.keys)
            cle: (
              pays: cle == 'Septime' ? 'France' : 'Belgique',
              grandeVille: null,
            ),
        },
      );
      await p.lieux(
        [
          _lieu('Bibo', 'Liège', _lat, _lng),
          _lieu('Septime', 'Paris', 48.8, 2.3),
        ],
        mode: ModeExplorer.cercle,
        sansFiltre: true,
      );
      await Future<void>.delayed(Duration.zero);
      expect(p.paysAllumes, ['BE', 'FR']);
      expect(p.tables.map((t) => t.pays), ['Belgique', 'France']);
    });

    test('ma vue : mes étoiles, pas la lumière de mes amis', () async {
      final p = PresentateurTables(endroitsDe: (_) async => {});
      final lieux = [
        _lieu('Septime', 'Paris', 48.8, 2.3, premiere: DateTime(2024)),
        _lieu('Bibo', 'Liège', _lat, _lng, premiere: DateTime(2023)),
      ];
      List<dynamic> points(String geojson) =>
          (jsonDecode(geojson) as Map)['features'] as List;
      await p.lieux(lieux, mode: ModeExplorer.mesAdresses, sansFiltre: true);
      expect(p.moi, isTrue);
      expect(p.ciel.etoiles, hasLength(2));
      expect(p.ciel.villes, 2);
      expect(points(p.lumieres), isEmpty);
      await p.lieux(lieux, mode: ModeExplorer.cercle, sansFiltre: true);
      expect(p.moi, isFalse);
      expect(p.ciel.estVide, isTrue);
      expect(points(p.lumieres), hasLength(2));
    });
  });

  group('mon ciel, de loin', () {
    VilleDuCiel ville(
      String nom,
      double lat,
      double lng,
      int tables, {
      String pays = 'Belgique',
      int annee = 2020,
    }) => (
      ville: _ville(nom, lat, lng, tables, pays: pays),
      tables: [
        for (var i = 0; i < tables; i++)
          (
            cle: '$nom-$i',
            latitude: lat + i * 0.0005,
            longitude: lng,
            repas: 1,
            premiere: DateTime(annee, 1, 1 + i),
          ),
      ],
    );
    final ciel = cielDeMoi([
      ville('Liège', 50.64, 5.57, 40, annee: 2018),
      ville('Bruxelles', 50.85, 4.35, 12, annee: 2019),
      ville('Paris', 48.86, 2.35, 3, pays: 'France', annee: 2017),
      ville('Tokyo', 35.69, 139.69, 1, pays: 'Japon', annee: 2023),
    ]);

    test('chaque restaurant est une étoile, à chaque niveau dans une '
        'galaxie', () {
      expect(ciel.etoiles, hasLength(56));
      for (final (z, n) in ciel.niveaux.indexed) {
        expect(n.amas.fold(0, (t, a) => t + a.tables), 56, reason: 'zoom $z');
        for (final e in ciel.etoiles) {
          expect(e.amas[z], lessThan(n.amas.length));
        }
      }
    });

    test('les villes trop proches ne font qu’une galaxie, qui s’ouvre en '
        's’approchant', () {
      expect(ciel.amasAu(0).length, lessThan(4));
      final pres = ciel.amasAu(8);
      expect(pres.map((a) => a.nom), ['Liège', 'Bruxelles', 'Paris', 'Tokyo']);
      // La galaxie touchée s'ouvre sur tout ce qu'elle réunit.
      final plusieurs = ciel.niveaux
          .expand((n) => n.amas)
          .firstWhere((a) => a.tables > 40 && a.tables < 56);
      expect(plusieurs.cadre.ouest, lessThan(4.5));
      expect(plusieurs.cadre.est, greaterThan(5.5));
    });

    test('elles s’allument dans l’ordre où je les ai découvertes, et les '
        'liens vont de l’ancienne à la nouvelle', () {
      expect(ciel.etoiles.first.table.cle, 'Paris-0');
      expect(ciel.etoiles.last.table.cle, 'Tokyo-0');
      for (final n in ciel.niveaux.where((n) => n.amas.length > 1)) {
        expect(n.liens, isNotEmpty);
      }
      final pres = ciel.niveaux.last;
      for (final l in pres.liens) {
        expect(pres.amas[l.de].rang, lessThanOrEqualTo(pres.amas[l.vers].rang));
      }
    });

    test('en s’éloignant, des liens se rejoignent : aucun n’apparaît, aucun '
        'ne disparaît', () {
      final h = math.Random(9);
      final ciel = cielDeMoi([
        for (var i = 0; i < 70; i++)
          ville(
            'Ville $i',
            40 + 14 * h.nextDouble(),
            -4 + 20 * h.nextDouble(),
            1 + h.nextInt(6),
            annee: 2010 + h.nextInt(15),
          ),
      ]);
      for (var z = niveauxCiel - 1; z > 0; z--) {
        final ici = ciel.niveaux[z], loin = ciel.niveaux[z - 1];
        for (final a in ici.amas) {
          expect(a.parent, lessThan(loin.amas.length));
        }
        final continues = <int>[];
        for (final l in ici.liens) {
          final pa = ici.amas[l.de].parent, pb = ici.amas[l.vers].parent;
          if (l.dans case final d?) {
            final cible = loin.liens[d];
            expect({cible.de, cible.vers}, {pa, pb}, reason: 'zoom $z');
            if (l.principal) continues.add(d);
          } else {
            expect(pa, pb, reason: 'zoom $z');
          }
        }
        // Chaque lien de loin en continue un de près, et un seul.
        expect(continues..sort(), [
          for (var i = 0; i < loin.liens.length; i++) i,
        ]);
        for (var i = 0; i < loin.amas.length; i++) {
          expect(
            ici.amas.where((a) => a.parent == i && a.principal).length,
            lessThanOrEqualTo(1),
          );
        }
      }
    });

    test('de loin, le pays plutôt que la ville ; jamais deux fois le même', () {
      final ciel = cielDeMoi([
        ville('Liège', 50.64, 5.57, 40),
        ville('Bruxelles', 50.85, 4.35, 12),
        ville('Maastricht', 50.85, 5.69, 5, pays: 'Pays-Bas'),
        ville('Paris', 48.86, 2.35, 12, pays: 'France'),
        ville('Nice', 43.70, 7.27, 3, pays: 'France'),
      ]);
      expect(ciel.amasAu(1).first.nom, 'Belgique');
      expect(ciel.amasAu(1).first.pays, greaterThan(1));
      expect(ciel.amasAu(8).map((a) => a.nom), contains('Liège'));
      for (final n in ciel.niveaux) {
        final noms = [for (final a in n.amas) a.nom];
        expect(noms.toSet(), hasLength(noms.length));
      }
    });

    test('peu de liens, mais tout se tient', () {
      final h = math.Random(4);
      final endroits = [
        for (var i = 0; i < 60; i++)
          (42 + 14 * h.nextDouble(), -5 + 25 * h.nextDouble()),
      ];
      final liens = liensLegers(endroits);
      expect(liens.length, inInclusiveRange(59, 59 + 12));
      final atteints = {0};
      for (var fois = 0; fois < 60; fois++) {
        for (final (a, b) in liens) {
          if (atteints.contains(a) || atteints.contains(b)) {
            atteints.addAll([a, b]);
          }
        }
      }
      expect(atteints, hasLength(60));
      expect(liensLegers([(50, 5)]), isEmpty);
      expect(liensLegers([(50, 5), (50, 5), (48, 2)]), hasLength(2));
    });

    test('ce que compte ma constellation, et rien sans restaurant', () {
      expect(compteursDuCiel(ciel, pays: 3), '56 tables · 4 villes · 3 pays');
      expect(compteursDuCiel(ciel, pays: 0), '56 tables · 4 villes');
      expect(compteursDuCiel(CielDeMoi.vide, pays: 0), '');
      expect(cielDeMoi(const []).estVide, isTrue);
      expect(CielDeMoi.vide.amasAu(3), isEmpty);
    });
  });

  test('l’adresse en avant sans l’avoir touchée n’estompe rien', () {
    final p = PresentateurTables(endroitsDe: (_) async => {});
    return p
        .lieux(
          [
            _lieu('Bibo', 'Liège', _lat, _lng),
            _lieu('Nonna', 'Liège', _lat + 0.004, _lng + 0.004),
          ],
          mode: ModeExplorer.cercle,
          sansFiltre: true,
        )
        .then((_) {
          p.mesures((t, {required grande, required choisie}) => 60, (_) => 60);
          final cle = p.tables.first.cle;
          List<EtiquetteTable> etiquettes({required bool estomper}) => p
              .placer(_vue(15), choisie: cle, estomper: estomper)
              .whereType<EtiquetteTable>()
              .toList();
          final enAvant = etiquettes(estomper: false);
          expect(enAvant.where((e) => e.choisie), hasLength(1));
          expect(enAvant.where((e) => e.attenuee), isEmpty);
          expect(
            etiquettes(estomper: true).where((e) => e.attenuee),
            hasLength(1),
          );
        });
  });
}
