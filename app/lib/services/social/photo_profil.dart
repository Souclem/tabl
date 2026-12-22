import 'package:supabase_flutter/supabase_flutter.dart';

/// L'adresse publique d'une photo de profil à partir de son chemin dans
/// le bucket `avatars` (colonne `profils.photo_url`), ou `null` s'il n'y
/// en a pas — l'app affiche alors l'initiale du pseudo.
///
/// [miniature] : la copie de 132 × 132 px rangée dans un sous-dossier
/// `mini/` à côté de l'original (même nom) — ~5 fois plus légère, pour la
/// carte et les petits avatars.
String? urlPhotoProfil(
  SupabaseClient client,
  String? chemin, {
  bool miniature = false,
}) {
  if (chemin == null || chemin.isEmpty) return null;
  return client.storage
      .from('avatars')
      .getPublicUrl(miniature ? cheminMiniature(chemin) : chemin);
}

/// `demo/portrait_001.jpg` → `demo/mini/portrait_001.jpg`.
String cheminMiniature(String chemin) {
  final separateur = chemin.lastIndexOf('/');
  return separateur == -1
      ? 'mini/$chemin'
      : '${chemin.substring(0, separateur)}/mini/${chemin.substring(separateur + 1)}';
}

/// Les visages qu'une fonction de la base rend pour un restaurant, en deux
/// listes de même ordre (`visages_pseudos`, `visages_photos`) : chaque
/// pseudo avec l'adresse de sa photo de profil en miniature, ou sans
/// photo quand il n'en a pas.
List<({String pseudo, String? photoUrl})> visagesDeLigne(
  SupabaseClient client,
  Map<String, dynamic> ligne,
) {
  final pseudos = (ligne['visages_pseudos'] as List?)?.cast<String>();
  final photos = (ligne['visages_photos'] as List?)?.cast<String?>();
  return [
    for (final (i, pseudo) in (pseudos ?? const <String>[]).indexed)
      (
        pseudo: pseudo,
        photoUrl: urlPhotoProfil(
          client,
          photos?.elementAtOrNull(i),
          miniature: true,
        ),
      ),
  ];
}
