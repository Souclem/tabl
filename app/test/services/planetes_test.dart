import 'dart:io';
import 'dart:math' as math;

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

ProfilPublic _personne(String id) =>
    ProfilPublic(id: id, pseudo: 'p$id', statut: StatutAbonnement.abonne);

LieuCarte _lieu(double lat, double lng, List<String> qui) => LieuCarte(
  restaurantId: '$lat,$lng',
  nom: 'Table',
  ville: '',
  latitude: lat,
  longitude: lng,
  idsVisages: qui,
);

void main() {
  test('une planète par personne suivie dont je vois un restaurant', () {
    final planetes = maGalaxie(
      [_personne('a'), _personne('b'), _personne('sans rien')],
      [
        _lieu(50.6, 5.5, ['a', 'b']),
        _lieu(50.7, 5.6, ['b']),
        _lieu(35.6, 139.6, ['b']),
        // Quelqu'un que je ne suis pas n'a pas sa planète.
        _lieu(40, 3, ['inconnu']),
      ],
    ).planetes;
    expect(planetes.map((p) => p.profil.id), ['b', 'a']);
    final b = planetes.first;
    // Deux restaurants voisins : une étoile, la plus brillante d'abord.
    expect(b.etoiles.map((e) => e.tables), [2, 1]);
    expect(b.liens, hasLength(1));
    expect(b.centre.longitude, inInclusiveRange(5.5, 139.6));
    expect(planetes.last.liens, isEmpty);
  });

  test('pas plus de planètes qu’on ne peut en regarder', () {
    final ids = [for (var i = 0; i < 200; i++) '$i'];
    final planetes = maGalaxie(ids.map(_personne), [
      _lieu(50, 5, ids),
    ]).planetes;
    expect(planetes, hasLength(nombreMaxPlanetes));
  });

  test('les mêmes restaurants rapprochent et relient', () {
    final g = maGalaxie(
      [for (final i in 'abcdefgh'.split('')) _personne(i)],
      [
        for (var i = 0; i < 9; i++) _lieu(50.0 + i, 5, ['a', 'b']),
        for (var i = 0; i < 3; i++) _lieu(40.0 + i, 5, ['c', 'd']),
        // Une seule fois au même endroit : le hasard.
        _lieu(30, 5, ['e', 'f']),
        for (final i in 'gh'.split('')) _lieu(20, i.length + 7, [i]),
      ],
    );
    int rang(String id) => g.planetes.indexWhere((p) => p.profil.id == id);
    double ecart(String a, String b) {
      final p = g.places[rang(a)], q = g.places[rang(b)];
      return math.sqrt(
        math.pow(p.x - q.x, 2) +
            math.pow(p.y - q.y, 2) +
            math.pow(p.z - q.z, 2),
      );
    }

    expect(g.liens, hasLength(2));
    expect({g.liens.first.de, g.liens.first.vers}, {rang('a'), rang('b')});
    expect(g.liens.first.force, greaterThan(g.liens.last.force));
    expect(g.groupes[rang('a')], g.groupes[rang('b')]);
    expect(g.groupes[rang('a')], isNot(g.groupes[rang('c')]));
    expect(ecart('a', 'b'), lessThan(ecart('a', 'e')));
    // Personne sur personne.
    for (final a in 'abcdefgh'.split('')) {
      for (final b in 'abcdefgh'.split('')) {
        if (a != b) expect(ecart(a, b), greaterThan(60), reason: '$a $b');
      }
    }
  });

  test('les côtes embarquées se lisent, allégées', () {
    final terres = terresDepuisJson(
      File('assets/carte/terres.json').readAsStringSync(),
    );
    final points = terres.fold(0, (n, t) => n + t.length ~/ 2);
    expect(terres.length, greaterThan(50));
    expect(points, lessThan(12000));
    expect(
      terres.every((t) => t[0].abs() <= 90 && t[1].abs() <= 180.1),
      isTrue,
    );
  });
}
