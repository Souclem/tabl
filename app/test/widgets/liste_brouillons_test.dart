import 'dart:typed_data';

import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('une ligne par brouillon : la toucher le reprend, la corbeille '
      'le supprime', (tester) async {
    final repris = <String>[];
    final supprimes = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TablListeBrouillons(
            brouillons: [
              (
                id: 'b1',
                image: MemoryImage(_pixel),
                titre: 'Bibo',
                detail: 'Aujourd\'hui · 2 photos',
              ),
            ],
            libelleSupprimer: 'Supprimer ce brouillon',
            onReprendre: repris.add,
            onSupprimer: supprimes.add,
          ),
        ),
      ),
    );

    expect(find.text('Nouveau moment'), findsNothing);
    await tester.tap(find.text('Bibo'));
    await tester.tap(find.byTooltip('Supprimer ce brouillon'));
    expect(repris, ['b1']);
    expect(supprimes, ['b1']);
  });
}

/// Une image d'un pixel (GIF transparent).
final _pixel = Uint8List.fromList([
  0x47,
  0x49,
  0x46,
  0x38,
  0x39,
  0x61,
  0x01,
  0x00,
  0x01,
  0x00,
  0x80,
  0x00,
  0x00,
  0x00,
  0x00,
  0x00,
  0xff,
  0xff,
  0xff,
  0x21,
  0xf9,
  0x04,
  0x01,
  0x00,
  0x00,
  0x00,
  0x00,
  0x2c,
  0x00,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x01,
  0x00,
  0x00,
  0x02,
  0x02,
  0x44,
  0x01,
  0x00,
  0x3b,
]);
