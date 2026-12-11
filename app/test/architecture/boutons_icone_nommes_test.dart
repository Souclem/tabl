import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Un bouton fait d'une icône seule a un nom pour VoiceOver et TalkBack
/// (docs/regles.md, « Textes et interface ») : son `tooltip`, ou un
/// `Semantics(label: …)` qui l'enveloppe. Sans lui, le lecteur d'écran
/// annonce seulement « bouton » : le retour, afficher le mot de passe…
/// étaient muets.
void main() {
  test('chaque IconButton a un nom', () {
    final coupables = <String>[];
    final fichiers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final fichier in fichiers) {
      final source = fichier.readAsStringSync();
      for (final m in RegExp(r'\bIconButton(?:\.\w+)?\(').allMatches(source)) {
        // L'appel entier, parenthèses équilibrées.
        var i = m.end;
        var profondeur = 1;
        while (profondeur > 0 && i < source.length) {
          if (source[i] == '(') profondeur++;
          if (source[i] == ')') profondeur--;
          i++;
        }
        final appel = source.substring(m.start, i);
        final avant = source.substring(
          m.start < 160 ? 0 : m.start - 160,
          m.start,
        );
        final nomme =
            appel.contains('tooltip:') ||
            RegExp(r'Semantics\([^()]*label:').hasMatch(avant);
        if (!nomme) {
          final ligne = '\n'.allMatches(source.substring(0, m.start)).length;
          coupables.add('${fichier.path}:${ligne + 1}');
        }
      }
    }
    expect(
      coupables,
      isEmpty,
      reason: 'Donner un tooltip (« Retour », « Envoyer »…) à ces boutons.',
    );
  });
}
