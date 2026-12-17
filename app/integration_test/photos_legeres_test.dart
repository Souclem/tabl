import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/services/stockage/photos_legeres.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// La vraie réduction, sur l'appareil (le paquet passe par iOS) : une
// photo de 4032 × 3024 sort à 1440 px sur son petit côté, sa miniature à
// 600, toutes deux lisibles. La photo vient du petit serveur local des
// essais (scratchpad), sans rien envoyer à la base.
//   flutter test integration_test/photos_legeres_test.dart -d <Tabl Testeur>
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('une grande photo allégée, et sa miniature', (tester) async {
    await tester.runAsync(() async {
      final client = HttpClient();
      final reponse = await (await client.getUrl(
        Uri.parse('http://127.0.0.1:8799/grande_essai.jpg'),
      )).close();
      final octets = await consolidateHttpClientResponseBytes(reponse);
      client.close();

      final allegee = await allegerPhoto(octets);
      final vignette = allegee.vignette;
      expect(vignette, isNotNull);

      Future<(int, int)> taille(Uint8List o) async {
        final image = (await (await ui.instantiateImageCodec(
          o,
        )).getNextFrame()).image;
        return (image.width, image.height);
      }

      final (lp, hp) = await taille(allegee.photo);
      final (lv, hv) = await taille(vignette!);
      debugPrint(
        'PHOTOS : originale ${octets.length} o ; '
        'photo ${allegee.photo.length} o, $lp×$hp ; '
        'miniature ${vignette.length} o, $lv×$hv',
      );
      expect(hp, TaillesPhotos.cote);
      expect(hv, TaillesPhotos.coteVignette);
      expect(lp / hp, closeTo(4032 / 3024, 0.01));
      expect(allegee.photo.length, lessThan(octets.length));
      expect(vignette.length, lessThan(allegee.photo.length ~/ 3));
    });
  });
}
