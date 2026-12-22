import 'dart:convert';
import 'dart:io';

import 'package:app/services/carte/iso_pays.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('chaque pays des contours du monde a son code ISO', () {
    final regions =
        jsonDecode(File('assets/carte/regions.json').readAsStringSync())
            as Map<String, dynamic>;
    final pays = {
      for (final n in regions['noms'] as List)
        if (n is List && n.isNotEmpty) n.first as String,
    };
    expect(pays, isNotEmpty);
    expect(pays.difference({...isoDesPays.keys, ...paysSansCode}), isEmpty);
  });

  test('le pays d’un point, jamais en pleine mer', () async {
    final endroits = await endroitsDesPoints({
      'liege': (latitude: 50.64, longitude: 5.57),
      'paris': (latitude: 48.86, longitude: 2.34),
      'santorin': (latitude: 36.376, longitude: 25.485),
      'atlantique': (latitude: 40, longitude: -40),
    });
    expect(endroits.map((cle, e) => MapEntry(cle, e.pays)), {
      'liege': 'Belgique',
      'paris': 'France',
      'santorin': 'Grèce',
      'atlantique': null,
    });
  });

  test('la grande ville d’un point : ses communes, pas ses voisines', () async {
    final endroits = await endroitsDesPoints({
      for (final MapEntry(key: ville, value: (lat, lng)) in const {
        'Anderlecht': (50.827, 4.299),
        'Ixelles': (50.818, 4.373),
        'Woluwe-Saint-Lambert': (50.848, 4.429),
        'Wemmel': (50.901, 4.312),
        'Zaventem': (50.873, 4.449),
        'Wavre': (50.717, 4.608),
        'Louvain': (50.877, 4.703),
        'Herstal': (50.679, 5.617),
        'Chaudfontaine': (50.588, 5.628),
        'Durbuy': (50.354, 5.457),
        'Versailles': (48.805, 2.12),
        'Chessy': (48.87, 2.78),
      }.entries)
        ville: (latitude: lat, longitude: lng),
    });
    expect(endroits.map((ville, e) => MapEntry(ville, e.grandeVille?.nom)), {
      'Anderlecht': 'Bruxelles',
      'Ixelles': 'Bruxelles',
      'Woluwe-Saint-Lambert': 'Bruxelles',
      'Wemmel': 'Bruxelles',
      'Zaventem': 'Bruxelles',
      'Wavre': null,
      'Louvain': null,
      'Herstal': 'Liège',
      'Chaudfontaine': 'Liège',
      'Durbuy': null,
      'Versailles': 'Paris',
      'Chessy': null,
    });
  });
}
