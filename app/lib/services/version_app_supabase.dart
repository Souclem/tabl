import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'version_app.dart';

/// Adossé à la table `version_app` : une seule ligne, lisible sans compte
/// pour qu'une version trop ancienne se bloque même déconnectée
/// (migration `20261125050000_version_minimale.sql`).
class VersionAppServiceSupabase implements VersionAppService {
  VersionAppServiceSupabase(this._client);

  final SupabaseClient _client;

  @override
  Future<ExigenceVersion?> exigence() async {
    try {
      final ligne = await _client
          .from('version_app')
          .select('build_minimal, lien_ios, lien_android')
          .maybeSingle();
      if (ligne == null) return null;
      final lien =
          (Platform.isIOS ? ligne['lien_ios'] : ligne['lien_android'])
              as String?;
      return ExigenceVersion(
        buildMinimal: ligne['build_minimal'] as int,
        lien: lien == null ? null : Uri.tryParse(lien),
      );
    } catch (e) {
      debugPrint('Version minimale : $e');
      return null;
    }
  }

  @override
  Future<int?> buildInstalle() async {
    try {
      return int.tryParse((await PackageInfo.fromPlatform()).buildNumber);
    } catch (e) {
      debugPrint('Numéro de build : $e');
      return null;
    }
  }

  @override
  Future<void> ouvrir(Uri lien) =>
      launchUrl(lien, mode: LaunchMode.externalApplication);
}
