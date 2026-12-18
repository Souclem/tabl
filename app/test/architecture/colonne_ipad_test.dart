import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Sur un iPad, le contenu d'un écran garde la largeur où il se lit,
/// centré (`TablColonne`, docs/regles.md, « iOS et Android ») : chaque
/// écran qui pose son `Scaffold` y passe son contenu. Seuls les écrans en
/// plein écran (caméra, photos et vidéos, le cadre des onglets) s'en
/// passent ; la carte de l'Explorer reste d'un bord à l'autre, mais sa
/// liste et sa barre sont dans la colonne.
void main() {
  const pleinEcran = {
    'lib/ecrans/ecran_camera.dart',
    'lib/ecrans/ecran_viewer_instants.dart',
    'lib/ecrans/ecran_principal.dart',
  };

  test('chaque écran passe son contenu par TablColonne', () {
    final sans = [
      for (final fichier
          in Directory('lib/ecrans')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart')))
        if (!pleinEcran.contains(fichier.path) &&
            fichier.readAsStringSync().contains('Scaffold(') &&
            !fichier.readAsStringSync().contains('TablColonne('))
          fichier.path,
    ];
    expect(
      sans,
      isEmpty,
      reason:
          'Envelopper le body du Scaffold : TablColonne(child: …), '
          "ou l'ajouter aux écrans en plein écran s'il l'est vraiment.",
    );
  });
}
