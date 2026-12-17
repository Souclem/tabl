import 'package:url_launcher/url_launcher.dart';

import '../../l10n/textes.dart';

/// Les textes légaux en ligne : Apple et Google exigent qu'on puisse les
/// lire depuis l'app (Réglages, et les mentions de l'accueil et de
/// l'inscription). `null` tant qu'ils ne sont pas publiés
/// (docs/decisions.md, « Confidentialité et conditions ») : l'app n'en
/// montre alors pas le lien.
abstract final class LiensLegaux {
  static const String? conditions = null;
  static const String? confidentialite = null;

  /// Ouvre [adresse] dans le navigateur posé sur l'app (on y revient
  /// d'un geste).
  static Future<void> ouvrir(String adresse) =>
      launchUrl(Uri.parse(adresse), mode: LaunchMode.inAppBrowserView);

  /// Les deux liens d'une phrase « vous acceptez nos Conditions
  /// d'utilisation et notre Politique de confidentialité » ; sans action
  /// tant que le texte n'est pas en ligne.
  static List<({String libelle, void Function()? onTap})> get dansUnePhrase => [
    (libelle: tr.conditionsDUtilisation, onTap: _ouvrirSi(conditions)),
    (libelle: tr.politiqueDeConfidentialite, onTap: _ouvrirSi(confidentialite)),
  ];

  static void Function()? _ouvrirSi(String? adresse) =>
      adresse == null ? null : () => ouvrir(adresse);
}
