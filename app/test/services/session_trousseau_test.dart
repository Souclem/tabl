import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/services/auth/session_trousseau.dart';

void main() {
  const cle = 'sb-projet-auth-token';
  const trousseau = FlutterSecureStorage();

  test("une session d'avant passe dans le trousseau, et quitte les "
      'préférences : personne n’est déconnecté', () async {
    SharedPreferences.setMockInitialValues({cle: '{"jeton":"a"}'});
    FlutterSecureStorage.setMockInitialValues({});
    final session = SessionDansLeTrousseau(cle: cle);
    await session.initialize();

    expect(await session.hasAccessToken(), isTrue);
    expect(await session.accessToken(), '{"jeton":"a"}');
    expect((await SharedPreferences.getInstance()).getString(cle), isNull);
  });

  test(
    "une app réinstallée n'ouvre pas l'ancien compte resté au trousseau",
    () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({cle: '{"jeton":"vieux"}'});
      final session = SessionDansLeTrousseau(cle: cle);
      await session.initialize();

      expect(await session.hasAccessToken(), isFalse);
    },
  );

  test(
    'ensuite, la session reste au trousseau d’une ouverture à l’autre',
    () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      await SessionDansLeTrousseau(cle: cle).initialize();
      await SessionDansLeTrousseau(cle: cle).persistSession('{"jeton":"b"}');

      final rouverte = SessionDansLeTrousseau(cle: cle);
      await rouverte.initialize();
      expect(await rouverte.accessToken(), '{"jeton":"b"}');
      expect(await trousseau.read(key: cle), '{"jeton":"b"}');

      await rouverte.removePersistedSession();
      expect(await rouverte.hasAccessToken(), isFalse);
    },
  );

  test("un trousseau en erreur n'empêche pas l'app de s'ouvrir : pas de "
      'session', () async {
    SharedPreferences.setMockInitialValues({cle: '{"jeton":"a"}'});
    final session = SessionDansLeTrousseau(
      cle: cle,
      trousseau: _TrousseauEnPanne(),
    );
    await session.initialize();
    expect(await session.hasAccessToken(), isFalse);
    expect(await session.accessToken(), isNull);
    await session.persistSession('{"jeton":"b"}');
    await session.removePersistedSession();
  });
}

class _TrousseauEnPanne extends FlutterSecureStorage {
  Never _panne() => throw Exception('errSecInteractionNotAllowed');

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _panne();

  @override
  Future<bool> containsKey({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _panne();

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _panne();

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _panne();
}
