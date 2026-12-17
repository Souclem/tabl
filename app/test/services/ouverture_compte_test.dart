import 'dart:async';
import 'dart:convert';

import 'package:app/services/auth/memoire_compte.dart';
import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class _Memoire implements MemoireCompte {
  Utilisateur? garde;

  @override
  Future<Utilisateur?> lire(String id) async => garde?.id == id ? garde : null;

  @override
  Future<void> retenir(Utilisateur utilisateur) async => garde = utilisateur;

  @override
  Future<void> oublier() async => garde = null;
}

const _moi = Utilisateur(id: 'moi', email: 'moi@x.be', pseudo: 'clem');

http.ClientException get _sansReseau =>
    http.ClientException('SocketException: Failed host lookup');

void main() {
  late _Memoire memoire;
  late int fermetures;

  setUp(() {
    memoire = _Memoire();
    fermetures = 0;
  });

  Future<Utilisateur?> ouvrir(Future<Utilisateur> Function() lireProfil) =>
      ouvrirCompte(
        id: 'moi',
        email: 'moi@x.be',
        pseudoDeSecours: 'clem_inscrit',
        memoire: memoire,
        lireProfil: lireProfil,
        fermerSession: () async => fermetures++,
        estDefinitif: (e) => e is StateError,
      );

  test('le compte retenu ouvre l’app sans attendre le profil', () async {
    memoire.garde = _moi;
    final profil = Completer<Utilisateur>();
    final ouvert = await ouvrir(() => profil.future);
    expect(ouvert?.pseudo, 'clem');
    // Le profil relu derrière remplace le compte retenu.
    profil.complete(
      const Utilisateur(id: 'moi', email: 'moi@x.be', pseudo: 'clement'),
    );
    await pumpEventQueue();
    expect(memoire.garde?.pseudo, 'clement');
    expect(fermetures, 0);
  });

  test('sans réseau, le compte retenu reste connecté', () async {
    memoire.garde = _moi;
    final ouvert = await ouvrir(() async => throw _sansReseau);
    await pumpEventQueue();
    expect(ouvert?.pseudo, 'clem');
    expect(fermetures, 0);
    expect(memoire.garde, isNotNull);
  });

  test('sans réseau ni compte retenu : l’app s’ouvre quand même', () async {
    final ouvert = await ouvrir(() async => throw _sansReseau);
    expect(ouvert?.id, 'moi');
    expect(ouvert?.pseudo, 'clem_inscrit');
    expect(fermetures, 0);
  });

  test('une panne passagère ne ferme pas la session retenue', () async {
    memoire.garde = _moi;
    await ouvrir(() async => throw Exception('500'));
    await pumpEventQueue();
    expect(fermetures, 0);
  });

  test('un profil introuvable ferme la session', () async {
    memoire.garde = _moi;
    await ouvrir(() async => throw StateError('profil introuvable'));
    await pumpEventQueue();
    expect(fermetures, 1);
    expect(memoire.garde, isNull);
  });

  test('sans compte retenu, une session refusée est fermée', () async {
    final ouvert = await ouvrir(() async => throw StateError('refus'));
    expect(ouvert, isNull);
    expect(fermetures, 1);
  });

  group('jetonDesDonnees', () {
    String jwt(DateTime expire) {
      String partie(Map<String, Object> json) =>
          base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
      return '${partie({'alg': 'HS256'})}.'
          '${partie({'sub': 'moi', 'exp': expire.millisecondsSinceEpoch ~/ 1000})}'
          '.signature';
    }

    Future<GoTrueClient> session(DateTime expire, http.Client reseau) async {
      final auth = GoTrueClient(
        url: 'https://x.supabase.co/auth/v1',
        httpClient: reseau,
        autoRefreshToken: false,
      );
      await auth.setInitialSession(
        jsonEncode({
          'access_token': jwt(expire),
          'token_type': 'bearer',
          'refresh_token': 'renouveler',
          'expires_in': 3600,
          'user': {
            'id': 'moi',
            'aud': 'authenticated',
            'created_at': '2026-01-01T00:00:00Z',
            'app_metadata': <String, Object>{},
            'user_metadata': <String, Object>{},
          },
        }),
      );
      return auth;
    }

    test('un jeton encore valable part tel quel', () async {
      final auth = await session(
        DateTime.now().add(const Duration(hours: 1)),
        _Coupe(),
      );
      expect(await jetonDesDonnees(auth), auth.currentSession?.accessToken);
    });

    test(
      'sans réseau, le jeton échu part tout de suite : la mémoire répondra',
      () async {
        final etat = EtatReseau();
        final auth = await session(
          DateTime.now().subtract(const Duration(hours: 5)),
          ClientAvecDelai(interieur: _Coupe(), etat: etat),
        );
        final ancien = auth.currentSession?.accessToken;
        final chrono = Stopwatch()..start();
        expect(
          await jetonDesDonnees(auth, sansReseau: etat.sansReseau),
          ancien,
        );
        // Le client de Supabase réessaie dix secondes : on ne l'attend pas.
        expect(chrono.elapsed, lessThan(const Duration(seconds: 2)));
        expect(etat.sansReseau.value, isTrue);
        // La session reste : le réseau qui manque ne déconnecte pas.
        expect(auth.currentSession?.accessToken, ancien);
        // Le réseau déjà dit absent : tout de suite.
        expect(
          await jetonDesDonnees(auth, sansReseau: etat.sansReseau),
          ancien,
        );
      },
    );
  });
}

/// Pas de réseau du tout.
class _Coupe extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest requete) async =>
      throw http.ClientException('SocketException: Failed host lookup');
}
