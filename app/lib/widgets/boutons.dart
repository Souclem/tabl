import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'chargement.dart';

/// Le bouton d'un écran : en accent pour l'action principale (une seule
/// par écran), en plein ([secondaire]) pour les autres.
///
/// Passer `onPresse: null` le désactive. Passer `enCours: true` affiche
/// un indicateur de chargement et empêche les appuis multiples. Il prend
/// toute la largeur, sauf si [largeur] dit autre chose.
class TablBouton extends StatelessWidget {
  const TablBouton({
    super.key,
    required this.libelle,
    this.onPresse,
    this.enCours = false,
    this.secondaire = false,
    this.icone,
    this.largeur = double.infinity,
  });

  final String libelle;
  final VoidCallback? onPresse;
  final bool enCours;

  /// En plein (fond `plein`, bord `bord`) plutôt qu'en accent.
  final bool secondaire;
  final IconData? icone;

  /// `null` : la largeur du libellé (128 px au moins).
  final double? largeur;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final actif = onPresse != null && !enCours;
    final texte = secondaire ? c.texte : c.surAccent;
    final contenu = enCours
        ? SizedBox.square(
            dimension: 20,
            child: TablChargementLune(couleur: texte),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone case final icone?) ...[
                Icon(icone, size: 20),
                const SizedBox(width: TablTokens.espaceS),
              ],
              Flexible(child: Text(libelle, overflow: TextOverflow.ellipsis)),
            ],
          );
    // Désactivé, le bouton entier pâlit (voir l'opacité) en gardant sa
    // couleur : pas de seconde teinte « désactivée » par-dessus.
    final bouton = secondaire
        ? OutlinedButton(
            onPressed: actif ? onPresse : null,
            style: OutlinedButton.styleFrom(disabledForegroundColor: c.texte),
            child: contenu,
          )
        : FilledButton(
            onPressed: actif ? onPresse : null,
            style: FilledButton.styleFrom(
              disabledBackgroundColor: c.accent,
              disabledForegroundColor: c.surAccent,
            ),
            child: contenu,
          );
    return AnimatedOpacity(
      duration: TablTokens.dureeCourte,
      // Désactivé : le bouton entier pâlit, il garde sa couleur.
      opacity: onPresse == null ? 0.4 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
          boxShadow: secondaire || onPresse == null ? null : c.ombreBouton,
        ),
        child: SizedBox(
          width: largeur,
          height: TablTokens.hauteurBouton,
          child: bouton,
        ),
      ),
    );
  }
}

/// Habillages disponibles pour [TablBoutonSocial].
enum TablBoutonSocialStyle {
  /// Contour neutre (`bord`), fond `plein`.
  contour,

  /// Contour et texte dans la couleur d'accent : une action mise en avant
  /// sans être un bouton plein.
  contourAccent,

  /// Fond de la couleur du texte, texte de la couleur du fond : le bouton
  /// qui tranche sur la page.
  clair,

  /// Fond `plein`, sans contour.
  sombre,
}

/// Bouton d'authentification tierce (Apple, Google, e-mail…) : icône +
/// libellé, dans l'un des habillages de [TablBoutonSocialStyle]. Toujours
/// en bulle, de la hauteur d'un bouton.
class TablBoutonSocial extends StatelessWidget {
  const TablBoutonSocial({
    super.key,
    required this.libelle,
    required this.icone,
    this.onPresse,
    this.style = TablBoutonSocialStyle.contour,
  });

  final String libelle;
  final IconData icone;
  final VoidCallback? onPresse;
  final TablBoutonSocialStyle style;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final (fond, texte, bord) = switch (style) {
      TablBoutonSocialStyle.clair => (c.texte, c.surTexte, null),
      TablBoutonSocialStyle.sombre => (c.plein, c.texte, null),
      TablBoutonSocialStyle.contourAccent => (
        c.plein,
        c.accentTexte,
        c.accentTexte,
      ),
      TablBoutonSocialStyle.contour => (c.plein, c.texte, c.bord),
    };
    return SizedBox(
      width: double.infinity,
      height: TablTokens.hauteurBouton,
      child: OutlinedButton.icon(
        onPressed: onPresse,
        icon: Icon(icone, size: 20),
        label: Text(libelle),
        style: OutlinedButton.styleFrom(
          backgroundColor: fond,
          foregroundColor: texte,
          side: bord == null ? BorderSide.none : BorderSide(color: bord),
        ),
      ),
    );
  }
}

/// Un lien : du texte en accent, sans fond (« Mot de passe oublié ? »,
/// « Voir tout »). La zone touchable fait 44 px de haut.
class TablBoutonTexte extends StatelessWidget {
  const TablBoutonTexte({
    super.key,
    required this.libelle,
    this.onPresse,
    this.discret = false,
  });

  final String libelle;
  final VoidCallback? onPresse;

  /// En `texteDetail` plutôt qu'en accent : une action secondaire
  /// (« Plus tard », « Annuler »).
  final bool discret;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return TextButton(
      onPressed: onPresse,
      style: TextButton.styleFrom(
        foregroundColor: discret ? c.texteDetail : c.accentTexte,
        padding: const EdgeInsets.symmetric(horizontal: TablTokens.espaceXs),
        minimumSize: const Size(0, TablTokens.tailleRond),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(libelle),
    );
  }
}

/// Petit bouton de ligne (« Suivre », « Accepter », « Refuser »), 32 px :
/// en accent pour l'action attendue ([plein]), sinon en plein, bordé.
/// Assez petit pour tenir à droite d'une ligne. `onPresse: null` le grise.
class TablPetitBouton extends StatelessWidget {
  const TablPetitBouton({
    super.key,
    required this.libelle,
    required this.onPresse,
    this.plein = false,
  });

  final String libelle;
  final VoidCallback? onPresse;

  /// En accent plutôt qu'en plein.
  final bool plein;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      enabled: onPresse != null,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: AnimatedOpacity(
          duration: TablTokens.dureeCourte,
          opacity: onPresse == null ? 0.4 : 1,
          child: Padding(
            // 32 px dessinés, 44 px touchables.
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: plein ? c.accent : c.plein,
                borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
                border: plein ? null : Border.all(color: c.bord),
              ),
              // Large comme son texte, sauf si on l'étire ; un mot trop long
              // pour sa place (« Richiesta inviata » sur une suggestion) se
              // resserre au lieu de passer sur une ligne qu'on ne voit pas.
              child: Center(
                widthFactor: 1,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    libelle,
                    maxLines: 1,
                    style: c.detail.copyWith(
                      fontWeight: FontWeight.w600,
                      color: plein ? c.surAccent : c.texte,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
