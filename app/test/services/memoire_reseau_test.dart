import 'dart:convert';
import 'dart:io';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// Un jeton de connexion (non signé : seule sa charge compte ici).
String jeton(String compte) {
  String partie(Map<String, Object> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${partie({'alg': 'HS256'})}.'
      '${partie({'sub': compte, 'role': 'authenticated'})}.signature';
}

/// La base : répond [corps], ou rien du tout ([coupe] : pas de réseau).
class _Base extends http.BaseClient {
  bool coupe = false;
  int statut = 200;
  String corps = '[{"id":1}]';
  final recues = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest requete) async {
    recues.add(requete);
    if (coupe) {
      throw http.ClientException(
        'SocketException: Failed host lookup',
        requete.url,
      );
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(corps)),
      statut,
      headers: {'content-type': 'application/json', 'content-range': '0-0/1'},
    );
  }
}

http.Request requete(
  String methode,
  String chemin, {
  String? compte = 'moi',
  String corps = '',
}) {
  final r = http.Request(methode, Uri.parse('https://x.supabase.co$chemin'));
  if (compte != null) r.headers['Authorization'] = 'Bearer ${jeton(compte)}';
  if (corps.isNotEmpty) r.body = corps;
  return r;
}

void main() {
  late Directory dossier;
  late _Base base;
  late EtatReseau etat;
  late DateTime maintenant;
  late ClientAvecDelai client;
  late MemoireReseau memoire;

  setUp(() async {
    dossier = await Directory.systemTemp.createTemp('memoire_reseau');
    base = _Base();
    etat = EtatReseau();
    maintenant = DateTime(2026, 12, 14, 12);
    client = ClientAvecDelai(
      interieur: base,
      etat: etat,
      memoire: memoire = MemoireReseau(
        dossier: () async => dossier,
        maintenant: () => maintenant,
      ),
    );
  });

  tearDown(() async {
    // Les écritures parties sans être attendues : finies avant d'effacer
    // (sinon « Directory not empty », de temps en temps).
    await memoire.ecrituresFinies;
    if (await dossier.exists()) await dossier.delete(recursive: true);
  });

  Future<String> lire(http.BaseRequest r) async =>
      (await http.Response.fromStream(await client.send(r))).body;

  Future<void> attendreEcriture() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  group('cleDeLecture', () {
    test('une lecture de table, une fonction qui lit, des liens signés', () {
      expect(
        cleDeLecture(requete('GET', '/rest/v1/souvenirs?id=eq.1')),
        isNotNull,
      );
      expect(cleDeLecture(requete('HEAD', '/rest/v1/abonnements')), isNotNull);
      expect(
        cleDeLecture(
          requete('POST', '/rest/v1/rpc/fil_du_reseau', corps: '{}'),
        ),
        isNotNull,
      );
      expect(
        cleDeLecture(
          requete('POST', '/storage/v1/object/sign/souvenirs', corps: '{}'),
        ),
        isNotNull,
      );
    });

    test('jamais une écriture, la connexion ni une fonction Edge', () {
      expect(
        cleDeLecture(requete('POST', '/rest/v1/souvenirs', corps: '{}')),
        isNull,
      );
      expect(
        cleDeLecture(requete('PATCH', '/rest/v1/profils?id=eq.1')),
        isNull,
      );
      expect(
        cleDeLecture(requete('DELETE', '/rest/v1/souvenirs?id=eq.1')),
        isNull,
      );
      expect(
        cleDeLecture(
          requete('POST', '/rest/v1/rpc/enregistrer_appareil', corps: '{}'),
        ),
        isNull,
      );
      expect(
        cleDeLecture(requete('POST', '/rest/v1/rpc/fonction_inconnue')),
        isNull,
      );
      expect(
        cleDeLecture(
          requete('POST', '/auth/v1/token?grant_type=refresh_token'),
        ),
        isNull,
      );
      expect(cleDeLecture(requete('POST', '/functions/v1/notifier')), isNull);
      expect(
        cleDeLecture(requete('POST', '/storage/v1/object/souvenirs/a.jpg')),
        isNull,
      );
    });

    test('sans compte, rien n’est gardé', () {
      expect(
        cleDeLecture(requete('GET', '/rest/v1/version_app', compte: null)),
        isNull,
      );
      final r = requete('GET', '/rest/v1/version_app', compte: null)
        ..headers['Authorization'] = 'Bearer sb_publishable_abc';
      expect(cleDeLecture(r), isNull);
    });

    test('par compte, par adresse, par corps et par plage', () {
      final a = cleDeLecture(requete('GET', '/rest/v1/souvenirs'));
      expect(
        cleDeLecture(requete('GET', '/rest/v1/souvenirs', compte: 'autre')),
        isNot(a),
      );
      expect(
        cleDeLecture(requete('GET', '/rest/v1/souvenirs?limit=5')),
        isNot(a),
      );
      expect(
        cleDeLecture(
          requete('POST', '/rest/v1/rpc/fil_du_reseau', corps: '{"p":1}'),
        ),
        isNot(
          cleDeLecture(
            requete('POST', '/rest/v1/rpc/fil_du_reseau', corps: '{"p":2}'),
          ),
        ),
      );
      final plage = requete('GET', '/rest/v1/souvenirs')
        ..headers['Range'] = '0-9';
      expect(cleDeLecture(plage), isNot(a));
      // Le jeton change à chaque renouvellement, le compte non.
      expect(cleDeLecture(requete('GET', '/rest/v1/souvenirs')), a);
    });
  });

  group('sans réseau', () {
    test('la dernière lecture répond, et le réseau est dit absent', () async {
      expect(await lire(requete('GET', '/rest/v1/souvenirs')), '[{"id":1}]');
      await attendreEcriture();
      expect(etat.sansReseau.value, isFalse);

      base.coupe = true;
      final reponse = await client.send(requete('GET', '/rest/v1/souvenirs'));
      expect(reponse.statusCode, 200);
      expect(reponse.headers['content-range'], '0-0/1');
      expect((await http.Response.fromStream(reponse)).body, '[{"id":1}]');
      expect(etat.sansReseau.value, isTrue);

      base.coupe = false;
      base.corps = '[{"id":2}]';
      expect(await lire(requete('GET', '/rest/v1/souvenirs')), '[{"id":2}]');
      expect(etat.sansReseau.value, isFalse);
    });

    test('une fonction qui lit répond aussi, avec le même corps', () async {
      final r = requete(
        'POST',
        '/rest/v1/rpc/fil_du_reseau',
        corps: '{"p_limite":50}',
      );
      await lire(r);
      await attendreEcriture();
      base.coupe = true;
      expect(
        await lire(
          requete(
            'POST',
            '/rest/v1/rpc/fil_du_reseau',
            corps: '{"p_limite":50}',
          ),
        ),
        '[{"id":1}]',
      );
      await expectLater(
        client.send(
          requete(
            'POST',
            '/rest/v1/rpc/fil_du_reseau',
            corps: '{"p_limite":10}',
          ),
        ),
        throwsA(isA<http.ClientException>()),
      );
    });

    test('une écriture échoue toujours : jamais un faux succès', () async {
      base.coupe = true;
      await expectLater(
        client.send(requete('POST', '/rest/v1/souvenirs', corps: '{}')),
        throwsA(isA<http.ClientException>()),
      );
      expect(etat.sansReseau.value, isTrue);
    });

    test('rien de gardé : l’erreur réseau, comme avant', () async {
      base.coupe = true;
      await expectLater(
        client.send(requete('GET', '/rest/v1/listes')),
        throwsA(isA<http.ClientException>()),
      );
    });

    test('un autre compte ne voit rien de ce qui a été lu', () async {
      await lire(requete('GET', '/rest/v1/souvenirs'));
      await attendreEcriture();
      base.coupe = true;
      await expectLater(
        client.send(requete('GET', '/rest/v1/souvenirs', compte: 'autre')),
        throwsA(isA<http.ClientException>()),
      );
    });

    test('une erreur de la base n’est pas gardée', () async {
      base.statut = 500;
      await lire(requete('GET', '/rest/v1/souvenirs'));
      await attendreEcriture();
      base.coupe = true;
      await expectLater(
        client.send(requete('GET', '/rest/v1/souvenirs')),
        throwsA(isA<http.ClientException>()),
      );
    });

    test('au-delà d’une semaine, plus rien n’est remontré', () async {
      await lire(requete('GET', '/rest/v1/souvenirs'));
      await attendreEcriture();
      base.coupe = true;
      maintenant = maintenant.add(const Duration(days: 6));
      expect(await lire(requete('GET', '/rest/v1/souvenirs')), '[{"id":1}]');
      maintenant = maintenant.add(const Duration(days: 2));
      await expectLater(
        client.send(requete('GET', '/rest/v1/souvenirs')),
        throwsA(isA<http.ClientException>()),
      );
    });

    test('à la déconnexion juste après une lecture : l’écriture en '
        'cours ne laisse rien au compte suivant', () async {
      await lire(requete('GET', '/rest/v1/souvenirs'));
      // Sans attendre l'écriture : on se déconnecte aussitôt.
      await client.memoire!.toutEffacer();
      expect(await dossier.exists(), isFalse);
      base.coupe = true;
      await expectLater(
        client.send(requete('GET', '/rest/v1/souvenirs')),
        throwsA(isA<http.ClientException>()),
      );
    });

    test('à la déconnexion, tout part', () async {
      await lire(requete('GET', '/rest/v1/souvenirs'));
      await attendreEcriture();
      await client.memoire!.toutEffacer();
      base.coupe = true;
      await expectLater(
        client.send(requete('GET', '/rest/v1/souvenirs')),
        throwsA(isA<http.ClientException>()),
      );
    });
  });
}
