import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

void main() {
  test('après le troisième moment, puis pas avant quatre mois', () async {
    var demandes = 0;
    var maintenant = DateTime(2026, 12, 18);
    final note = DemandeDeNote(
      memoire: MemoireDemandeDeNoteSimulee(),
      demander: () async => demandes++,
      maintenant: () => maintenant,
    );

    expect(await note.apresUnePublication(), isFalse);
    expect(await note.apresUnePublication(), isFalse);
    expect(await note.apresUnePublication(), isTrue);
    expect(demandes, 1);

    maintenant = maintenant.add(const Duration(days: 60));
    expect(await note.apresUnePublication(), isFalse);

    maintenant = maintenant.add(const Duration(days: 61));
    expect(await note.apresUnePublication(), isTrue);
    expect(demandes, 2);
  });

  test('éteinte, elle ne demande jamais rien', () async {
    final note = DemandeDeNote.eteinte();
    for (var i = 0; i < 5; i++) {
      await note.apresUnePublication();
    }
    // Rien à observer de plus : elle ne lance aucune fenêtre.
  });
}
