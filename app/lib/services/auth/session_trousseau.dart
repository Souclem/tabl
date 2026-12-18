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

  @override
  Future<void> initialize() async {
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
  }

  @override
  Future<bool> hasAccessToken() => _trousseau.containsKey(key: cle);

  @override
  Future<String?> accessToken() => _trousseau.read(key: cle);

  @override
  Future<void> removePersistedSession() => _trousseau.delete(key: cle);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _trousseau.write(key: cle, value: persistSessionString);
}
