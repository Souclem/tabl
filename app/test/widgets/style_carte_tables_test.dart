import 'dart:convert';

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
}
