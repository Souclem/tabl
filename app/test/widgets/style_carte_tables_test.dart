import 'dart:convert';
import 'dart:ui';

import 'package:app/widgets/carte/style_fond_carte.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chaque fond de carte donne un style complet, de jour et de nuit', () {
    for (final style in StyleCarte.values) {
      for (final sombre in [false, true]) {
        final json =
            jsonDecode(styleCarteTables(style.palette(sombre: sombre)))
                as Map<String, dynamic>;
        final couches = [
          for (final c in json['layers'] as List) (c as Map)['id'] as String,
        ];
        final raison = '${style.name}, ${sombre ? 'nuit' : 'jour'}';
        expect(couches.toSet().length, couches.length, reason: raison);
        expect(couches, contains(coucheReperes), reason: raison);
        expect(couches.last, coucheReperes, reason: raison);
        final sources = json['sources'] as Map<String, dynamic>;
        for (final c in json['layers'] as List) {
          final source = (c as Map)['source'];
          if (source != null) {
            expect(sources, contains(source), reason: '$raison : $source');
          }
        }
      }
    }
  });

  test('les pays ne sont nommés que là où il y a des tables, et les '
      'villes du fond à peine', () {
    final json =
        jsonDecode(
              styleCarteTables(StyleCarte.values.first.palette(sombre: false)),
            )
            as Map<String, dynamic>;
    Map couche(String id) =>
        (json['layers'] as List).cast<Map>().firstWhere((c) => c['id'] == id);
    // Au départ, aucun : la carte des tables donne les siens.
    expect(couche(coucheNomsPays)['filter'], filtreNomsPays(const []));
    expect(jsonEncode(filtreNomsPays(['BE', 'GR'])), contains('"BE","GR"'));
    expect(
      (couche('fond-noms-villes')['paint'] as Map)['text-opacity'],
      lessThan(0.6),
    );
  });

  test('une couleur pour Mapbox : une chaîne rgba, jamais un entier', () {
    expect(rgbaMapbox(const Color(0xFF102030)), 'rgba(16, 32, 48, 1.000)');
    expect(rgbaMapbox(const Color(0x80FFFFFF)), 'rgba(255, 255, 255, 0.502)');
  });
}
