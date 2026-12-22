import 'dart:async';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// L'API de Google : compte ses appels, rend [lieux], ou tombe en panne.
class _Api implements ApiLieux {
  var appels = 0;
  var panne = false;
  Completer<void>? retenue;

  final lieux = const [
    LieuRestaurant(
      nom: 'Bibo',
      ville: 'Liège',
      latitude: 50.6445,
      longitude: 5.5745,
      annuaire: (source: 'google', id: 'ChIJbibo'),
    ),
  ];

  Future<List<LieuRestaurant>> _rendre() async {
    appels++;
    await retenue?.future;
    if (panne) throw StateError('réseau coupé');
    return lieux;
  }

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) => _rendre();

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) => _rendre();

  @override
  Future<List<LieuRestaurant>> lieuxDansZone(ZoneCarte zone) => _rendre();
}

void main() {
  late _Api api;
  late DateTime maintenant;
  late ApiLieuxEnMemoire memoire;

  setUp(() {
    api = _Api();
    maintenant = DateTime(2026, 12, 9, 12);
    memoire = ApiLieuxEnMemoire(api, maintenant: () => maintenant);
  });

  test('la même recherche : un seul appel, la distance recalculée', () async {
    await memoire.rechercher('Bibo', latitude: 50.6440, longitude: 5.5740);
    // Écrite autrement, à cent mètres de là.
    final lieux = await memoire.rechercher(
      ' bibo ',
      latitude: 50.6449,
      longitude: 5.5741,
    );
    expect(api.appels, 1);
    expect(memoire.appels, 1);
    expect(lieux.single.distanceM, closeTo(45, 10));
    await memoire.rechercher('Bibo Bar', latitude: 50.644, longitude: 5.574);
    // Loin d'ici : Google trie autrement.
    await memoire.rechercher('Bibo', latitude: 50.85, longitude: 4.35);
    expect(api.appels, 3);
  });

  test('deux demandes pareilles en même temps : un seul appel', () async {
    api.retenue = Completer<void>();
    final deux = [
      memoire.lieuxProches(latitude: 50.64, longitude: 5.57),
      memoire.lieuxProches(latitude: 50.64, longitude: 5.57),
    ];
    api.retenue!.complete();
    await deux.wait;
    expect(api.appels, 1);
  });

  test(
    'les mêmes alentours à vingt mètres près ; plus loin, un appel',
    () async {
      await memoire.lieuxProches(latitude: 50.6400, longitude: 5.5700);
      await memoire.lieuxProches(latitude: 50.64005, longitude: 5.57005);
      expect(api.appels, 1);
      await memoire.lieuxProches(latitude: 50.6410, longitude: 5.5700);
      expect(api.appels, 2);
      // Un autre rayon : une autre question.
      await memoire.lieuxProches(latitude: 50.64, longitude: 5.57, rayonM: 300);
      expect(api.appels, 3);
    },
  );

  test('la même zone de la carte : un seul appel', () async {
    const zone = ZoneCarte(sud: 50.63, ouest: 5.56, nord: 50.65, est: 5.58);
    await memoire.lieuxDansZone(zone);
    await memoire.lieuxDansZone(zone);
    expect(api.appels, 1);
  });

  test('au-delà de sa durée, redemandé', () async {
    await memoire.rechercher('Bibo');
    maintenant = maintenant.add(const Duration(minutes: 29));
    await memoire.rechercher('Bibo');
    expect(api.appels, 1);
    maintenant = maintenant.add(const Duration(minutes: 31));
    await memoire.rechercher('Bibo');
    expect(api.appels, 2);
  });

  test('une erreur n\'est pas gardée', () async {
    api.panne = true;
    await expectLater(memoire.rechercher('Bibo'), throwsStateError);
    api.panne = false;
    expect(await memoire.rechercher('Bibo'), hasLength(1));
    expect(api.appels, 2);
  });

  test('pleine : la moins récemment servie part', () async {
    memoire = ApiLieuxEnMemoire(api, taille: 2, maintenant: () => maintenant);
    await memoire.rechercher('a1');
    await memoire.rechercher('a2');
    await memoire.rechercher('a1');
    await memoire.rechercher('a3');
    expect(api.appels, 3);
    await memoire.rechercher('a1');
    expect(api.appels, 3);
    await memoire.rechercher('a2');
    expect(api.appels, 4);
  });
}
