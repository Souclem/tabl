import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'verre_camera.dart';

/// Hauteur des commandes du haut (« Plus tard », l'audience) : la place
/// du doigt, le texte est plus petit.
const _hauteurCommande = 40.0;

/// Un mot posé sur la photo (« Plus tard »), sans fond derrière : une ombre
/// suffit à le lire, rien ne cache la photo.
class TablBoutonTexteSurPhoto extends StatelessWidget {
  const TablBoutonTexteSurPhoto({
    super.key,
    required this.libelle,
    required this.onPresse,
  });

  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: SizedBox(
            height: _hauteurCommande,
            child: Center(
              widthFactor: 1,
              child: Text(
                libelle,
                maxLines: 1,
                style: TablTokens.policeCreation.copyWith(
                  fontSize: 16,
                  shadows: TablSurPhoto.ombreTexte,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Qui verra ce moment, posé sur la photo sans fond derrière ; un tap ouvre
/// la feuille « Qui peut voir ? ».
class TablBoutonAudience extends StatelessWidget {
  const TablBoutonAudience({
    super.key,
    required this.libelle,
    required this.restreinte,
    required this.onPresse,
  });

  final String libelle;
  final bool restreinte;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    const ombre = TablSurPhoto.ombreTexte;
    return Semantics(
      button: true,
      label: 'Qui peut voir ? $libelle',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: SizedBox(
              height: _hauteurCommande,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    restreinte
                        ? Icons.lock_outline_rounded
                        : Icons.public_rounded,
                    size: 19,
                    color: restreinte ? c.accentTexte : c.texte,
                    shadows: ombre,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      libelle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TablTokens.policeCreation.copyWith(
                        fontSize: 16,
                        shadows: ombre,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: c.texte,
                    shadows: ombre,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le bouton principal de la finalisation, dont le libellé suit l'étape
/// (« Publier », « Enregistrer ») : une
/// pilule de 50 px, à sa largeur (128 px au moins).
///
/// [grise] : l'action n'est pas encore permise (l'émotion manque) ; le
/// bouton reste touchable — l'écran s'en sert pour rappeler ce qui manque —
/// mais s'efface à moitié. [vitre] : une étape qui prépare la publication
/// plutôt que la publier, en verre plutôt qu'en or. [pastille] : un nombre
/// dans un rond d'accent, en haut à droite (« Brouillons » ②).
class TablBoutonPrincipalFinalisation extends StatelessWidget {
  const TablBoutonPrincipalFinalisation({
    super.key,
    required this.libelle,
    required this.onPresse,
    this.grise = false,
    this.vitre = false,
    this.enCours = false,
    this.pastille,
  });

  static const double hauteur = 50;

  final String libelle;
  final VoidCallback? onPresse;
  final bool grise;
  final bool vitre;
  final bool enCours;
  final String? pastille;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final texte = vitre ? c.texte : c.surAccent;
    final contenu = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 128),
      child: SizedBox(
        height: hauteur,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Center(
            widthFactor: 1,
            child: enCours
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: texte,
                    ),
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child: Text(
                      libelle,
                      key: ValueKey(libelle),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TablTokens.policeCreation.copyWith(
                        fontSize: 16,
                        color: texte,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
    final fond = vitre
        ? VerreCamera(arrondi: hauteur / 2, child: contenu)
        : DecoratedBox(
            decoration: BoxDecoration(
              color: c.accent,
              borderRadius: BorderRadius.circular(hauteur / 2),
              boxShadow: c.ombreBouton,
            ),
            child: contenu,
          );
    final nombre = pastille;
    return Semantics(
      button: true,
      enabled: !grise && !enCours,
      label: nombre == null ? libelle : '$libelle, $nombre',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enCours ? null : onPresse,
        child: AnimatedOpacity(
          opacity: grise ? 0.4 : 1,
          duration: const Duration(milliseconds: 200),
          child: nombre == null
              ? fond
              : Stack(
                  clipBehavior: Clip.none,
                  children: [
                    fond,
                    Positioned(top: -4, right: -2, child: _Pastille(nombre)),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Le nombre posé sur un bouton : un rond d'accent.
class _Pastille extends StatelessWidget {
  const _Pastille(this.nombre);

  final String nombre;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: c.accent,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        nombre,
        style: TablTokens.policeCreation.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: c.surAccent,
        ),
      ),
    );
  }
}
