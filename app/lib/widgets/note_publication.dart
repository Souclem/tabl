import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'souvenirs/verre_camera.dart';

import '../l10n/textes.dart';

/// Une ligne du détail de la note, prête à afficher : « La cuisine », ses
/// étoiles (1 à 5) et la note écrite (« 4,0 »).
typedef LigneNoteAffichee = ({String libelle, int etoiles, String note});

/// Le ressenti d'un moment, posé en haut à droite de sa photo, sur une
/// ligne : son émoji, la combientième fois l'auteur mange là (« 1ʳᵉ
/// fois », « 2ᵉ fois » ; rien hors restaurant) et le signe du détail,
/// dans une pilule de verre de la hauteur de celle de l'auteur et du
/// « ⋯ » ([hauteur]) ; l'émoji seul, un rond de cette taille. Le toucher
/// montre ou cache les notes données ([TablDetailNote]) ; sans
/// [onPresse], rien à détailler, ni signe ni geste.
///
/// Toujours la nuit : il est posé sur une photo.
class TablSceauRessenti extends StatelessWidget {
  const TablSceauRessenti({
    super.key,
    required this.emoji,
    this.visite,
    this.onPresse,
    this.ouvert = false,
  });

  /// Celle de tout ce qui est posé en haut de la photo.
  static const double hauteur = TablTokens.tailleRond;

  /// « 😍 ».
  final String emoji;

  /// « 1ʳᵉ fois », « 2ᵉ fois » ; `null` : hors restaurant.
  final String? visite;

  /// Le détail est ouvert.
  final bool ouvert;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.nuit;
    final visite = this.visite;
    final detaillable = onPresse != null;
    final seul = visite == null && !detaillable;
    return Semantics(
      button: detaillable,
      label: visite == null
          ? tr.ressentiEmoji(emoji)
          : tr.ressentiEmojiVisite(emoji, visite),
      hint: !detaillable
          ? null
          : ouvert
          ? tr.masquerLesNotes
          : tr.voirLesNotes,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: SizedBox(
          height: hauteur,
          width: seul ? hauteur : null,
          child: VerreCamera(
            arrondi: TablTokens.arrondiBouton,
            teinte: TablSurPhoto.verreRond,
            padding: EdgeInsets.fromLTRB(seul ? 0 : 9, 0, seul ? 0 : 11, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 20, height: 1.1)),
                if (visite != null) ...[
                  const SizedBox(width: 5),
                  Text(
                    visite,
                    style: c.detail.copyWith(
                      fontWeight: FontWeight.w600,
                      color: c.texte,
                      height: 1.1,
                    ),
                  ),
                ],
                if (detaillable) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.sort_rounded,
                    size: 15,
                    color: ouvert ? c.texte : c.texteDoux,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La note d'un moment (« 4 ★ ») dans une pilule de verre, posée sur sa
/// photo : les cartes des publications de la fiche d'un restaurant.
///
/// Toujours la nuit : elle est posée sur une photo.
class TablSceauNote extends StatelessWidget {
  const TablSceauNote({super.key, required this.note});

  static const double hauteur = 36;

  /// « 4 ».
  final String note;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.nuit;
    return Semantics(
      label: tr.noteYear(note),
      excludeSemantics: true,
      child: SizedBox(
        height: hauteur,
        child: VerreCamera(
          arrondi: TablTokens.arrondiBouton,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(note, style: c.titreFeuille.copyWith(height: 1)),
                const SizedBox(width: 2),
                Icon(Icons.star_rounded, size: 14, color: c.accentSurPhoto),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Le détail sous le ressenti : « Notes de Léa », puis chaque
/// catégorie et chaque plat avec ses étoiles. Sur la photo, en verre.
class TablDetailNote extends StatelessWidget {
  const TablDetailNote({super.key, required this.titre, required this.lignes});

  /// « Notes de Léa », « Vos notes ».
  final String titre;
  final List<LigneNoteAffichee> lignes;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.nuit;
    final texte = c.detail.copyWith(color: c.texte);
    return VerreCamera(
      arrondi: TablTokens.arrondiM,
      teinte: TablSurPhoto.verreRond,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            titre,
            style: c.petit.copyWith(
              fontWeight: FontWeight.w600,
              color: c.texteDoux,
            ),
          ),
          const SizedBox(height: 4),
          for (final ligne in lignes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      ligne.libelle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: texte,
                    ),
                  ),
                  const SizedBox(width: 10),
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: i <= ligne.etoiles
                          ? c.accentSurPhoto
                          : TablSurPhoto.ivoire26,
                    ),
                  SizedBox(
                    width: 30,
                    child: Text(
                      ligne.note,
                      textAlign: TextAlign.right,
                      style: texte.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
