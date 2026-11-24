import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde-fou : l'app se branche sur Supabase à un seul endroit.
///
/// `main.dart` construit `ServicesSupabase` ; les écrans lisent les
/// services de l'app (`FournisseurServices.of(context)`) ou les reçoivent
/// en paramètre. Un écran qui construirait lui-même un service Supabase
/// (« `?? TableServiceSupabase(TablBackend.client)` ») redevient
/// intestable par ce chemin — c'était le cas de la cloche du Feed.
void main() {
  test('ni écran ni widget ne construit un service ni ne touche '
      'TablBackend', () {
    final fichiers = [
      for (final dossier in ['lib/ecrans', 'lib/navigation', 'lib/widgets'])
        ...Directory(dossier)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart')),
    ];
    final branchement = RegExp(
      r'TablBackend\.|\b\w+Supabase\(|PositionServiceGeolocator\(|'
      r'CameraServiceAppareil\(',
    );

    final coupables = <String>[
      for (final fichier in fichiers)
        for (final (numero, ligne) in fichier.readAsLinesSync().indexed)
          if (!ligne.trimLeft().startsWith('//') && branchement.hasMatch(ligne))
            '${fichier.path}:${numero + 1}',
    ];

    expect(
      coupables,
      isEmpty,
      reason:
          'Un service se lit dans FournisseurServices.of(context) (ou arrive '
          'en paramètre) ; seuls main.dart et services/ branchent Supabase. '
          'En tort : $coupables',
    );
  });
}
