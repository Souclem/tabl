import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Jamais une roue (docs/regles.md, « Textes et interface ») : un
/// chargement qui a sa place montre les formes grises de ce qui arrive
/// (`TablReflet`) ; sinon la petite lune qui passe par ses phases
/// (`TablChargementLune`, 2026-12-17). Il en restait vingt-cinq.
void main() {
  test('aucune CircularProgressIndicator hors de widgets/chargement.dart', () {
    final coupables = <String>[];
    for (final fichier
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !f.path.endsWith('widgets/chargement.dart'))) {
      final lignes = fichier.readAsLinesSync();
      for (final (i, ligne) in lignes.indexed) {
        // Une barre fine (recherche, import) reste permise : ce n'est pas
        // une roue.
        // Tirer pour rafraîchir : TablRafraichir (la lune), jamais la roue
        // de RefreshIndicator.
        if (ligne.contains('CircularProgressIndicator') ||
            ligne.contains('CupertinoActivityIndicator') ||
            ligne.contains('RefreshIndicator(')) {
          coupables.add('${fichier.path}:${i + 1}');
        }
      }
    }
    expect(
      coupables,
      isEmpty,
      reason: 'Une roue : TablChargementLune (ou des formes grises).',
    );
  });
}
