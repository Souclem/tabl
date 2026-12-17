import 'dart:async';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// Un serveur qui ne répond jamais, ou tout de suite.
class _Serveur extends http.BaseClient {
  _Serveur({this.repond = false});

  final bool repond;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest requete) {
    if (!repond) return Completer<http.StreamedResponse>().future;
    return Future.value(http.StreamedResponse(Stream.value([]), 200));
  }
}

void main() {
  final client = ClientAvecDelai(
    lecture: const Duration(milliseconds: 50),
    fonction: const Duration(milliseconds: 80),
    envoiFichier: const Duration(milliseconds: 120),
    interieur: _Serveur(),
  );
  http.Request requete(String methode, String chemin) =>
      http.Request(methode, Uri.parse('https://x.supabase.co$chemin'));

  test('chaque genre de requête a son délai', () {
    expect(
      client.delaiPour(requete('GET', '/rest/v1/souvenirs')),
      const Duration(milliseconds: 50),
    );
    expect(
      client.delaiPour(requete('POST', '/functions/v1/supprimer-compte')),
      const Duration(milliseconds: 80),
    );
    expect(
      client.delaiPour(requete('POST', '/storage/v1/object/souvenirs/a/b.jpg')),
      const Duration(milliseconds: 120),
    );
    // Signer des liens : une lecture, pas un envoi.
    expect(
      client.delaiPour(requete('POST', '/storage/v1/object/sign/souvenirs')),
      const Duration(milliseconds: 50),
    );
  });

  test('sans réponse : une erreur réseau, pas une attente sans fin', () async {
    await expectLater(
      client.send(requete('GET', '/rest/v1/souvenirs')),
      throwsA(isA<http.ClientException>()),
    );
    try {
      await client.send(requete('GET', '/rest/v1/souvenirs'));
    } catch (e) {
      expect(estErreurReseau(e), isTrue);
    }
  });

  test('une réponse à temps passe telle quelle', () async {
    final rapide = ClientAvecDelai(interieur: _Serveur(repond: true));
    final reponse = await rapide.send(requete('GET', '/rest/v1/souvenirs'));
    expect(reponse.statusCode, 200);
  });

  test(
    'chaque écriture dans une table est comptée, jamais une lecture',
    () async {
      final etat = EtatReseau();
      final client = ClientAvecDelai(
        interieur: _Serveur(repond: true),
        etat: etat,
      );
      for (final (methode, chemin) in [
        ('GET', '/rest/v1/souvenirs'),
        ('POST', '/rest/v1/rpc/lieux_carte'),
        ('POST', '/storage/v1/object/sign/souvenirs'),
        ('POST', '/auth/v1/token'),
      ]) {
        await client.send(requete(methode, chemin));
      }
      expect(etat.ecritures, 0);
      await client.send(requete('POST', '/rest/v1/souvenirs'));
      await client.send(requete('PATCH', '/rest/v1/profils'));
      await client.send(requete('DELETE', '/rest/v1/restaurants_sauvegardes'));
      expect(etat.ecritures, 3);
    },
  );
}
