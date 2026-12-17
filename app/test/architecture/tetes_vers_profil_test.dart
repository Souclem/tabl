import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Une tête touchée pile dessus ouvre toujours le profil de la personne
/// (docs/regles.md, « Textes et interface », 2026-12-17) : chaque
/// `TablAvatar` est enveloppé de `TablVersProfil`, ou un commentaire
/// « Profil : … » juste au-dessus dit pourquoi pas (la ligne entière
/// ouvre déjà le profil, un choix de personnes dans un formulaire, moi…).
/// Sans ça, le toucher tombait sur ce qui l'entoure : la publication, le
/// restaurant, la liste.
void main() {
  test('chaque tête mène au profil, ou dit pourquoi', () {
    final coupables = <String>[];
    final fichiers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.endsWith('widgets/avatar.dart'));
    for (final fichier in fichiers) {
      final source = fichier.readAsStringSync();
      for (final m in RegExp(r'\bTablAvatar\(').allMatches(source)) {
        final avant = source.substring(
          m.start < 700 ? 0 : m.start - 700,
          m.start,
        );
        final ok =
            avant.contains('TablVersProfil(') || avant.contains('// Profil :');
        if (!ok) {
          final ligne = '\n'.allMatches(source.substring(0, m.start)).length;
          coupables.add('${fichier.path}:${ligne + 1}');
        }
      }
    }
    expect(
      coupables,
      isEmpty,
      reason:
          'Envelopper ces têtes de TablVersProfil (son profil), ou dire '
          'au-dessus, par « // Profil : … », pourquoi elles n’y mènent pas.',
    );
  });
}
