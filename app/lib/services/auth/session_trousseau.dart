import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// La session de connexion (ses jetons) dans le trousseau d'iOS et le
/// Keystore d'Android, plutôt que dans les préférences ordinaires, lisibles
/// par qui copie le dossier de l'app (audit de sécurité du 2026-11-25 ;
/// paquet accordé le 2026-12-17). Posée par `TablBackend.demarrer`.
///
/// - Seulement sur ce téléphone (`first_unlock_this_device`) : ni
///   sauvegarde ni autre appareil, comme sur Android
///   (`regles_sauvegarde.xml`).
/// - Le trousseau d'iOS survit à la suppression de l'app : à la première
///   ouverture d'une installation neuve, la session qu'il garde encore est
///   oubliée (sinon une app réinstallée s'ouvrait sur l'ancien compte).
/// - Une session gardée par une version d'avant dans les préférences y
///   passe une fois, puis en est effacée : personne n'est déconnecté par
///   la mise à jour.
class SessionDansLeTrousseau extends LocalStorage {
  SessionDansLeTrousseau({required this.cle, FlutterSecureStorage? trousseau})
    : _trousseau =
          trousseau ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  /// La clé de Supabase (`sb-<projet>-auth-token`), la même que dans les
  /// préférences des versions d'avant.
  final String cle;
  final FlutterSecureStorage _trousseau;

  /// Posé dans les préférences (effacées avec l'app) : cette installation
  /// a déjà vu son trousseau.
  static const _installation = 'session_trousseau_installee';

  /// Une erreur du trousseau (iOS refuse parfois de le lire, appareil
  /// verrouillé ou signature) ne bloque jamais l'ouverture de l'app :
  /// elle compte comme « pas de session », et l'on se reconnecte.
  Future<T> _sansBloquer<T>(Future<T> Function() lire, T sinon) async {
    try {
      return await lire();
    } catch (e) {
      debugPrint('SessionDansLeTrousseau : $e');
      return sinon;
    }
  }

  @override
  Future<void> initialize() => _sansBloquer(() async {
    final preferences = await SharedPreferences.getInstance();
    if (!(preferences.getBool(_installation) ?? false)) {
      await _trousseau.delete(key: cle);
      await preferences.setBool(_installation, true);
    }
    final ancienne = preferences.getString(cle);
    if (ancienne != null) {
      if (!await _trousseau.containsKey(key: cle)) {
        await _trousseau.write(key: cle, value: ancienne);
      }
      await preferences.remove(cle);
    }
  }, null);

  @override
  Future<bool> hasAccessToken() =>
      _sansBloquer(() => _trousseau.containsKey(key: cle), false);

  @override
  Future<String?> accessToken() =>
      _sansBloquer(() => _trousseau.read(key: cle), null);

  @override
  Future<void> removePersistedSession() =>
      _sansBloquer(() => _trousseau.delete(key: cle), null);

  @override
  Future<void> persistSession(String persistSessionString) => _sansBloquer(
    () => _trousseau.write(key: cle, value: persistSessionString),
    null,
  );
}
