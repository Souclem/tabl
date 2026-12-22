import 'dart:io';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Garde-fou : chaque bulle des premiers pas montre un élément qui existe.
///
/// Une bulle dont la cible n'est pas à l'écran passe sans rien dire : sans
/// ce test, renommer ou retirer un `TablCible` ferait disparaître une
/// explication sans que personne ne le voie.
void main() {
  test('chaque cible des premiers pas est posée par un écran ou un widget', () {
    final code = [
      for (final dossier in ['lib/ecrans', 'lib/widgets'])
        for (final f
            in Directory(dossier)
                .listSync(recursive: true)
                .whereType<File>()
                .where((f) => f.path.endsWith('.dart')))
          f.readAsStringSync(),
    ].join('\n');

    final absentes = [
      for (final cible in ciblesGuide)
        if (!code.contains("'$cible'")) cible,
    ];

    expect(
      absentes,
      isEmpty,
      reason:
          'Une étape de services/onboarding/premiers_pas.dart montre une '
          'cible que plus rien ne pose (TablCible) : $absentes',
    );
  });
}
