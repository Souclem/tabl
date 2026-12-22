import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ouvre la page de Tabl dans les réglages du téléphone, pour rendre une
/// autorisation refusée (la caméra…) : iOS ne la redemande jamais
/// lui-même. Sur iPhone par `app-settings:` ; sur Android par le canal
/// `tabl/reglages` (`MainActivity.kt`). Rend `false` si rien ne s'ouvre.
Future<bool> ouvrirReglagesTelephone() async {
  if (kIsWeb) return false;
  try {
    if (Platform.isIOS) return await launchUrl(Uri.parse('app-settings:'));
    if (Platform.isAndroid) {
      await const MethodChannel('tabl/reglages').invokeMethod<void>('ouvrir');
      return true;
    }
  } catch (e) {
    debugPrint('Réglages du téléphone : $e');
  }
  return false;
}
