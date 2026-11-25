import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Toute saisie a sa longueur maximale (docs/regles.md, « Tout texte écrit
/// par l'app a sa longueur maximale en base ») : la base l'impose, l'app
/// la tient aussi. `TablChampTexte` et `TablRechercheCreation` l'exigent
/// par leur constructeur (`longueurMax`). Un `TextField` nu la borne
/// (`maxLength`, `inputFormatters`) ou dit par un commentaire
/// « Longueur : » où elle est vérifiée.
void main() {
  test('chaque TextField de l’app dit sa longueur maximale', () {
    final sansLimite = <String>[];
    var vus = 0;
    final fichiers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final fichier in fichiers) {
      final source = fichier.readAsStringSync();
      final appels = RegExp(
        r'\b(TextField|TextFormField|CupertinoTextField)\(',
      ).allMatches(source);
      for (final m in appels) {
        vus++;
        final arguments = _arguments(source, m.end);
        if (!RegExp(
          r'maxLength:|inputFormatters:|// Longueur :',
        ).hasMatch(arguments)) {
          final ligne = '\n'.allMatches(source.substring(0, m.start)).length;
          sansLimite.add('${fichier.path}:${ligne + 1}');
        }
      }
    }
    expect(vus, greaterThan(5), reason: 'le balayage ne voit plus les champs');
    expect(
      sansLimite,
      isEmpty,
      reason:
          'Borner la saisie (maxLength, inputFormatters) ou écrire '
          '« // Longueur : … » pour dire où elle est vérifiée.',
    );
  });
}

/// Le texte entre la parenthèse ouverte en [debut] et celle qui la ferme.
String _arguments(String source, int debut) {
  var profondeur = 1;
  for (var i = debut; i < source.length; i++) {
    if (source[i] == '(') profondeur++;
    if (source[i] == ')' && --profondeur == 0) {
      return source.substring(debut, i);
    }
  }
  return source.substring(debut);
}
