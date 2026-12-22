import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/widgets/image_reseau.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// Une image de 1 × 1 pixel.
final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

/// Le vrai réseau (les tests posent un faux client qui répond 400).
class _VraiReseau extends HttpOverrides {}

/// Charge [image] jusqu'à sa première image décodée.
Future<void> _charger(ImageProvider image) {
  final fini = Completer<void>();
  image
      .resolve(ImageConfiguration.empty)
      .addListener(
        ImageStreamListener(
          (_, _) {
            if (!fini.isCompleted) fini.complete();
          },
          onError: (e, _) {
            if (!fini.isCompleted) fini.completeError(e);
          },
        ),
      );
  return fini.future;
}

void main() {
  const signe =
      'https://x.supabase.co/storage/v1/object/sign/souvenirs/u/m/1.jpg';

  test('un lien signé se reconnaît à son chemin, pas à sa signature', () {
    const a = ImageEnCache('$signe?token=premier');
    const b = ImageEnCache('$signe?token=second');
    expect(a.cle, signe);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });

  test('une adresse publique (photo de profil) reste entière', () {
    const url =
        'https://x.supabase.co/storage/v1/object/public/avatars/u.jpg?v=2';
    expect(const ImageEnCache(url).cle, url);
    expect(
      const ImageEnCache(url),
      isNot(
        const ImageEnCache(
          '${'https://x.supabase.co/storage/v1/object/public/avatars/u.jpg'}?v=3',
        ),
      ),
    );
  });

  test('le nom du fichier est stable et propre à chaque chemin', () {
    expect(empreinte(signe), empreinte(signe));
    expect(empreinte(signe), isNot(empreinte('${signe}x')));
    expect(empreinte(signe), matches(RegExp(r'^[0-9a-f]{16}$')));
  });

  test('la photo et son halo, demandés ensemble : un seul téléchargement, '
      'et les deux arrivent', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final serveur = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var demandes = 0;
    serveur.listen((requete) async {
      demandes++;
      // Un peu de réseau : la seconde demande arrive pendant la première.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      requete.response
        ..headers.contentType = ContentType('image', 'png')
        ..add(_pixel);
      await requete.response.close();
    });
    addTearDown(() => serveur.close(force: true));
    final url = 'http://127.0.0.1:${serveur.port}/plat.png';

    // Sans les surcharges HTTP des tests : un vrai client.
    await HttpOverrides.runWithHttpOverrides(
      () => Future.wait([
        _charger(ResizeImage(ImageEnCache(url), width: 600)),
        _charger(ResizeImage(ImageEnCache(url), width: 64)),
      ]).timeout(const Duration(seconds: 5)),
      _VraiReseau(),
    );
    expect(demandes, 1);
  });
}
