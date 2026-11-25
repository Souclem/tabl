/// Ce que la base exige de l'app installée (table `version_app`).
class ExigenceVersion {
  const ExigenceVersion({required this.buildMinimal, this.lien});

  /// Le plus petit numéro de build accepté : le `+N` de `version:` dans le
  /// pubspec, qui augmente à chaque build, sur iOS comme sur Android.
  final int buildMinimal;

  /// Où se trouve la mise à jour sur ce téléphone (App Store ou
  /// TestFlight, Play Store) ; `null` : nulle part encore.
  final Uri? lien;
}

/// La version minimale : une version installée trop ancienne (une faille
/// corrigée depuis, une base qui a changé) se met à jour avant de servir.
abstract interface class VersionAppService {
  /// Ce que la base exige ; `null` quand elle ne répond pas (pas de
  /// réseau).
  Future<ExigenceVersion?> exigence();

  /// Le numéro de build de l'app installée ; `null` s'il est illisible.
  Future<int?> buildInstalle();

  /// Ouvre la mise à jour dans le magasin d'applications.
  Future<void> ouvrir(Uri lien);
}

/// L'app est-elle bloquée ? Tant que la base exige un build plus récent
/// que [buildInstalle]. Sans réponse de la base, rien ne change : une app
/// ouverte le reste, une app bloquée aussi (couper le réseau ne la
/// débloque pas). Un numéro de build illisible ne bloque jamais.
bool appBloquee({
  required bool bloqueeAvant,
  required int? buildInstalle,
  required ExigenceVersion? exigence,
}) {
  if (exigence == null) return bloqueeAvant;
  return buildInstalle != null && buildInstalle < exigence.buildMinimal;
}
