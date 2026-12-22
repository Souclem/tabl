import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'image_reseau.dart';

import '../l10n/textes.dart';

/// La photo de profil d'une personne, ronde ; l'initiale de son pseudo
/// si elle n'en a pas (ou si la photo ne charge pas).
class TablAvatar extends StatelessWidget {
  const TablAvatar({
    super.key,
    required this.pseudo,
    required this.photoUrl,
    this.rayon = 12,
  });

  final String pseudo;
  final String? photoUrl;
  final double rayon;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final initiale = pseudo.isEmpty ? '?' : pseudo[0].toUpperCase();
    final repli = Text(
      initiale,
      style: c.detail.copyWith(
        fontSize: rayon * 0.9,
        color: c.surAccent,
        fontWeight: FontWeight.w600,
      ),
    );
    return CircleAvatar(
      radius: rayon,
      backgroundColor: c.accent,
      child: photoUrl == null
          ? repli
          : ClipOval(
              child: TablImageReseau(
                photoUrl!,
                width: rayon * 2,
                height: rayon * 2,
                erreur: Center(child: repli),
              ),
            ),
    );
  }
}

/// Une tête ou un pseudo qui mène au profil de la personne : le toucher
/// pile dessus ouvre toujours son profil, jamais ce qui l'entoure (la
/// publication, le restaurant, la liste ; règle du propriétaire,
/// 2026-12-17). Sans [onPresse] (moi, ou un compte qu'on ne peut pas
/// ouvrir), [child] seul : le toucher va à ce qui l'entoure.
class TablVersProfil extends StatelessWidget {
  const TablVersProfil({
    super.key,
    required this.pseudo,
    required this.onPresse,
    required this.child,
  });

  /// Pour VoiceOver : « Voir le profil de léa ».
  final String pseudo;
  final VoidCallback? onPresse;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onPresse = this.onPresse;
    if (onPresse == null) return child;
    return Semantics(
      button: true,
      label: tr.voirLeProfilDePseudo(pseudo),
      child: GestureDetector(
        // Plus profond que la carte qui l'entoure : c'est lui qui gagne.
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: child,
      ),
    );
  }
}
