import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('lignesNote', () {
    test('les catégories dans l\'ordre de la création, puis les plats', () {
      expect(
        lignesNote({
          'service': 4,
          'plat:Risotto': 5,
          'cuisine': 3,
          'plat:Tiramisu': 2,
        }),
        [
          (libelle: 'La cuisine', note: 3),
          (libelle: 'Service', note: 4),
          (libelle: 'Risotto', note: 5),
          (libelle: 'Tiramisu', note: 2),
        ],
      );
    });

    test('écarte les notes hors de 1 à 5 et les clés inconnues', () {
      expect(
        lignesNote({'cuisine': 0, 'ambiance': 6, 'dessert': 3, 'lieu': 5}),
        [(libelle: 'Lieu', note: 5)],
      );
    });
  });

  group('noteDuMoment', () {
    test('la moyenne de toutes les étoiles, plats compris', () {
      expect(noteDuMoment({'cuisine': 5, 'service': 4, 'plat:Risotto': 3}), 4);
    });

    test('rien de noté : pas de note', () {
      expect(noteDuMoment({}), isNull);
      expect(noteDuMoment({'cuisine': 0}), isNull);
    });
  });

  test('libelleNote : une décimale, à la française', () {
    expect(libelleNote(5), '5,0');
    expect(libelleNote(4.5), '4,5');
    expect(libelleNote(13 / 3), '4,3');
    expect(libelleNote(4.25), '4,3');
  });

  test('titreNotes : au nom de l\'auteur, « Vos notes » pour soi', () {
    expect(titreNotes('Léa', estAMoi: false), 'Notes de Léa');
    expect(titreNotes('Léa', estAMoi: true), 'Vos notes');
  });

  group('à la maison', () {
    const maison = LieuRestaurant(
      nom: 'Chez moi',
      ville: '',
      genre: GenreLieu.domicile,
    );
    const resto = LieuRestaurant(nom: 'Bibo', ville: 'Liège');

    test('ni service, ni lieu, ni qualité-prix, mais la présentation', () {
      expect(
        [for (final c in categoriesEtoilesPour(maison)) c.cle],
        ['cuisine', 'presentation', 'ambiance'],
      );
      expect(categoriesEtoilesPour(resto), categoriesEtoiles);
      expect(categoriesEtoilesPour(null), categoriesEtoiles);
    });

    test('une note de qualité-prix ne part pas d\'un repas à la maison', () {
      expect(
        notesPourBase({
          'cuisine': 4,
          'qualite_prix': 2,
          'presentation': 5,
        }, categories: categoriesEtoilesPour(maison)),
        {'cuisine': 4, 'presentation': 5},
      );
    });

    test('le détail lit la présentation, juste après la cuisine', () {
      expect(lignesNote({'ambiance': 3, 'presentation': 5, 'cuisine': 4}), [
        (libelle: 'La cuisine', note: 4),
        (libelle: 'Présentation', note: 5),
        (libelle: 'Ambiance', note: 3),
      ]);
    });
  });
}
