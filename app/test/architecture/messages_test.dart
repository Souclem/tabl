import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Ce qui s'affiche un instant par-dessus un écran passe par
/// `lib/widgets/messages.dart` (docs/regles.md, « Messages et
/// confirmations ») : `afficherMessage`, `afficherErreur`,
/// `demanderConfirmation`, `TablDialogue`. Un `SnackBar` ou un
/// `AlertDialog` écrit ailleurs reprenait le style de Material, chacun le
/// sien.
void main() {
  test('aucun message ni boîte de dialogue en dehors de messages.dart', () {
    final interdit = RegExp(
      r'\b(SnackBar|AlertDialog|SimpleDialog|CupertinoAlertDialog)\(|'
      r'\b(showSnackBar|showDialog|showCupertinoDialog|showGeneralDialog)\b|'
      r'\bScaffoldMessenger\.',
    );
    final coupables = <String>[];
    final fichiers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) =>
              f.path.endsWith('.dart') &&
              !f.path.endsWith('widgets/messages.dart'),
        );
    for (final fichier in fichiers) {
      final lignes = fichier.readAsLinesSync();
      for (var i = 0; i < lignes.length; i++) {
        final ligne = lignes[i].trimLeft();
        if (ligne.startsWith('//')) continue;
        if (interdit.hasMatch(ligne)) coupables.add('${fichier.path}:${i + 1}');
      }
    }
    expect(
      coupables,
      isEmpty,
      reason:
          'Passer par afficherMessage, afficherErreur, demanderConfirmation '
          'ou TablDialogue (lib/widgets/messages.dart).',
    );
  });
}
