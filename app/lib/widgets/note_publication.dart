import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'souvenirs/verre_camera.dart';

/// Une ligne du détail de la note, prête à afficher : « La cuisine », ses
/// étoiles (1 à 5) et la note écrite (« 4,0 »).
typedef LigneNoteAffichee = ({String libelle, int etoiles, String note});

/// La note d'un moment, posée en haut à droite de sa photo : « 4 ★ »
/// dans une pilule de verre, toujours de la même taille. Au-dessus, à
/// cheval sur son bord comme une couronne, une bande ivoire dit la
/// combientième fois l'auteur y mange (« Découverte », « 2ᵉ fois ») ;
/// hors restaurant, pas de bande. La flèche dit qu'on peut le toucher : il
/// montre ou cache le détail ([TablDetailNote]) ; sans [onPresse], rien à
/// détailler, pas de flèche.
///
/// Toujours la nuit : il est posé sur une photo.
class TablSceauNote extends StatelessWidget {
  const TablSceauNote({
    super.key,
    required this.note,
    this.onPresse,
    this.couronne,
    this.ouvert = false,
  });

  /// Sa hauteur, celle de la pilule de l'auteur, sur la même ligne : la
  /// couronne déborde au-dessus sans la changer.
  static const double hauteur = 36;

  /// La bande de la couronne, et ce qui en dépasse au-dessus du sceau.
  static const double _hauteurBande = 16;
  static const double _depassementBande = 9;

  /// « 4 ».
  final String note;

  /// « Découverte », « 2ᵉ fois » ; `null` : pas de couronne.
  final String? couronne;

  /// Le détail est ouvert : la flèche se retourne.
  final bool ouvert;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.nuit;
    final couronne = this.couronne;
    final detaillable = onPresse != null;
    final pilule = SizedBox(
      height: hauteur,
      child: VerreCamera(
        arrondi: TablTokens.arrondiBouton,
        padding: EdgeInsets.fromLTRB(12, 0, detaillable ? 6 : 12, 0),
        child: Center(
          widthFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(note, style: c.titreFeuille.copyWith(height: 1)),
              const SizedBox(width: 2),
              Icon(Icons.star_rounded, size: 14, color: c.accentSurPhoto),
              if (detaillable) ...[
                const SizedBox(width: 2),
                AnimatedRotation(
                  turns: ouvert ? 0.5 : 0,
                  duration: TablTokens.dureeCourte,
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: c.texteDoux,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: detaillable,
      label: couronne == null ? 'Note $note' : 'Note $note, $couronne',
      hint: !detaillable
          ? null
          : ouvert
          ? 'Masquer le détail'
          : 'Voir le détail',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: couronne == null
            ? pilule
            // La bande peut être plus large que la pilule : le sceau prend
            // la plus grande des deux, pour qu'elle reste entière sur la
            // photo, et la pilule garde sa taille, centrée dessous.
            : Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  pilule,
                  Transform.translate(
                    offset: const Offset(0, -_depassementBande),
                    child: _Bande(couronne),
                  ),
                ],
              ),
      ),
    );
  }
}

/// La couronne : « DÉCOUVERTE » en petites capitales d'encre sur une
/// bande ivoire, hors de la pilule.
class _Bande extends StatelessWidget {
  const _Bande(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Container(
      height: TablSceauNote._hauteurBande,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: TablSurPhoto.ivoire,
        borderRadius: BorderRadius.circular(TablTokens.espaceXs),
        boxShadow: [
          BoxShadow(
            color: TablSurPhoto.encre.withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        texte.toUpperCase(),
        maxLines: 1,
        style: c.libelleOnglet.copyWith(
          color: TablSurPhoto.encre,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          height: 1,
        ),
      ),
    );
  }
}

/// Le détail de la note sous le sceau : « Notes de Léa », puis chaque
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
