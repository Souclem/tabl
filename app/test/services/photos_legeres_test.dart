import 'dart:typed_data';

import 'package:app/services/stockage/photos_legeres.dart';
import 'package:flutter_test/flutter_test.dart';

// Les photos envoyées sont allégées, leur miniature à côté (2026-12-17).

/// Un JPEG minimal : SOI, puis EOI.
final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);

void main() {
  test('la miniature : le nom entier de la photo, « -vignette.jpg » au bout '
      '(la base en retrouve la photo d’origine)', () {
    expect(cheminVignette('moi/moment-0.jpg'), 'moi/moment-0.jpg-vignette.jpg');
    expect(avecVignettes(['a/1.jpg']), ['a/1.jpg', 'a/1.jpg-vignette.jpg']);
  });

  test('la photo réduite à son côté, et sa miniature à la sienne', () async {
    final demandes = <(int, int)>[];
    final grosse = Uint8List(10000)..setAll(0, _jpeg);
    final allegee = await allegerPhoto(
      grosse,
      reduire: (octets, {required cote, required qualite}) async {
        demandes.add((cote, qualite));
        return _jpeg;
      },
    );
    expect(demandes, [
      (TaillesPhotos.cote, TaillesPhotos.qualite),
      (TaillesPhotos.coteVignette, TaillesPhotos.qualiteVignette),
    ]);
    expect(allegee.photo.length, lessThan(grosse.length));
    expect(allegee.vignette, isNotNull);
  });

  test(
    'sans miniature quand on n’en veut pas (une recette, un instant)',
    () async {
      final allegee = await allegerPhoto(
        _jpeg,
        avecVignette: false,
        reduire: (octets, {required cote, required qualite}) async => octets,
      );
      expect(allegee.vignette, isNull);
    },
  );

  test('l’appareil ne sait pas la réduire : elle part comme avant, sans '
      'miniature', () async {
    final allegee = await allegerPhoto(
      _jpeg,
      reduire: (octets, {required cote, required qualite}) =>
          throw UnsupportedError('pas ici'),
    );
    expect(allegee.photo, _jpeg);
    expect(allegee.vignette, isNull);
  });
}
