import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/souvenirs/filtre_reseau.dart';

void main() {
  test('mon réseau : moi, ceux que je suis, et ce qu\'on m\'adresse', () {
    expect(
      conditionSouvenirsDuReseau('moi', {'lea', 'emma'}),
      'auteur_id.in.(moi,lea,emma),visibilite.eq.seulement',
    );
  });

  test('sans personne suivie : mes moments et ceux qu\'on m\'adresse', () {
    // Jamais une liste vide (`in.()`) : je suis toujours dans mon réseau.
    expect(
      conditionSouvenirsDuReseau('moi', const {}),
      'auteur_id.in.(moi),visibilite.eq.seulement',
    );
  });
}
