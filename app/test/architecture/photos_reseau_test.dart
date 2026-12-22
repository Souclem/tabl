import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde-fou : toute photo venue du réseau passe par `TablImageReseau`
/// (`widgets/image_reseau.dart`). `Image.network` décode la photo en
/// pleine résolution et ne la garde pas sur le téléphone : l'album d'un
/// profil vidait la mémoire des images et des photos restaient vides.
void main() {
  test('aucun Image.network ni NetworkImage hors de image_reseau.dart', () {
    final motif = RegExp(r'\bImage\.network\(|\bNetworkImage\(');
    final coupables = <String>[
      for (final fichier in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>())
        if (fichier.path.endsWith('.dart') &&
            !fichier.path.endsWith('image_reseau.dart') &&
            motif.hasMatch(fichier.readAsStringSync()))
          fichier.path,
    ];
    expect(
      coupables,
      isEmpty,
      reason:
          'Une photo du réseau : TablImageReseau (ou ImageEnCache pour un '
          'ImageProvider). Fichiers en tort : $coupables',
    );
  });
}
