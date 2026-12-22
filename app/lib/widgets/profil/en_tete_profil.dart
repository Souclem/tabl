import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tokens.dart';
import '../guide.dart';
import '../zoom_photo.dart';

import '../../l10n/textes.dart';

/// Un chiffre du haut de profil : abonnés, abonnements, restaurants,
/// expériences.
class CompteurProfil {
  const CompteurProfil({
    required this.nombre,
    required this.libelle,
    this.onPresse,
    this.pastille = false,
  });

  /// `null` tant qu'il n'est pas connu : un tiret s'affiche.
  final int? nombre;

  /// « abonnés », « restaurants »…
  final String libelle;

  /// Ouvre la liste correspondante ; `null` : pas touchable.
  final VoidCallback? onPresse;

  /// Le point d'accent : des demandes attendent une réponse.
  final bool pastille;
}

/// Le haut d'un profil, le sien comme celui d'un autre, fait pour être
/// le `flexibleSpace` d'une `SliverAppBar` épinglée : la couverture (ses
/// chiffres, voir `TablCouvertureStatistiques`) qui glisse moins vite que
/// le reste puis s'efface, la page qui mord sur son bas avec la photo de
/// profil, le prénom, abonnés · abonnements, et « 40 restaurants · 83
/// expériences ». En défilant, le tout se range en une barre compacte :
/// la photo et le prénom ne sont jamais remplacés, ils glissent et
/// rétrécissent jusqu'à elle.
///
/// Composant pur : la couverture, les chiffres et l'action (« Suivre »…)
/// arrivent prêts ; les gestes repartent par callbacks.
class TablEnTeteProfil extends StatelessWidget {
  const TablEnTeteProfil({
    super.key,
    required this.pseudo,
    required this.couverture,
    required this.hauteurCouverture,
    required this.abonnes,
    required this.abonnements,
    required this.chiffres,
    this.couvertureSombre = false,
    this.photoUrl,
    this.onModifier,
    this.action,
    this.coin,
    this.boutons,
    this.avecRetour = false,
  });

  final String pseudo;
  final String? photoUrl;

  /// La couverture, de [hauteurCouverture] de haut ; la page mord sur
  /// ses [morsure] derniers points.
  final Widget couverture;
  final double hauteurCouverture;

  /// Couverture sombre : l'heure et la batterie en clair par-dessus.
  final bool couvertureSombre;

  /// « 12 abonnés · 30 abonnements », à toucher.
  final CompteurProfil abonnes;
  final CompteurProfil abonnements;

  /// « 40 restaurants · 83 expériences ».
  final List<CompteurProfil> chiffres;

  /// Pastille crayon sur la photo (son propre profil) ; `null` : aucune.
  final VoidCallback? onModifier;

  /// Sous les chiffres (« Suivre », « Abonné »…).
  final Widget? action;

  /// Posé en haut à droite de la page, à côté de la photo (« + Souvenir »
  /// sur son propre profil) ; s'efface avec les chiffres en défilant.
  final Widget? coin;

  /// Les boutons posés en haut à droite (« Ma carte », « ⋯ ») ;
  /// `surCouverture` : encore sur la couverture, pas sur la barre rangée.
  final Widget Function(bool surCouverture)? boutons;

  /// Un bouton retour occupe la gauche de la barre compacte.
  final bool avecRetour;

  /// Ce que la page (arrondie) recouvre du bas de la couverture.
  static const double morsure = 28;

  /// La photo et son anneau, de la couleur de la page.
  static const double _photo = 80 + 2 * _anneau;
  static const double _anneau = 4;

  /// La photo, rangée dans la barre compacte.
  static const double _petite = 32;
  static const double _hauteurNom = 36;
  static const double _hauteurIdentite =
      _photo / 2 + 10 + 36 + 4 + 22 + 12 + 32;

  /// La hauteur des boutons posés en haut à droite.
  static const double hauteurBoutons = 38;

  /// Le [coin], sous le haut de la page.
  static const double _hautCoin = 14;
  static const double _hauteurAction = TablTokens.hauteurBouton + 16;
  static const double _margeBas = 18;

  /// La hauteur dépliée à donner à la `SliverAppBar`, qui y ajoute
  /// elle-même la barre d'état (déjà comptée dans [hauteurCouverture]).
  static double hauteurDepliee(
    BuildContext context, {
    required double hauteurCouverture,
    required bool avecAction,
  }) =>
      hauteurCouverture -
      MediaQuery.paddingOf(context).top -
      morsure +
      _hauteurIdentite +
      (avecAction ? _hauteurAction : 0) +
      _margeBas;

  @override
  Widget build(BuildContext context) {
    final reglages = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    final max = reglages?.maxExtent ?? 0;
    final actuel = reglages?.currentExtent ?? max;
    final min = reglages?.minExtent ?? 0;
    final replie = max - actuel;
    // 0 : déplié, 1 : rangé en barre compacte.
    final t = max <= min ? 0.0 : (replie / (max - min)).clamp(0.0, 1.0);
    final haut = MediaQuery.paddingOf(context).top;
    final c = TablCouleurs.of(context);

    // L'heure et la batterie : de la couleur de la couverture, puis de
    // celle du texte une fois la barre rangée sur le fond.
    final barreEtat = (t < 0.7 ? couvertureSombre : c.estSombre)
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    final hautPage = hauteurCouverture - morsure;
    // La largeur de la colonne où vit le profil (`TablColonne`) : sur un
    // iPad, la photo reste au milieu du profil, pas de l'écran.
    final largeur = math.min(
      MediaQuery.sizeOf(context).width,
      TablTokens.largeurColonne,
    );

    // La photo et le prénom glissent de leur place (la photo au milieu,
    // à cheval sur la couverture) jusqu'à la barre compacte : 0 dépliés,
    // 1 rangés.
    final e = Curves.easeInOutCubic.transform(
      ((t - 0.2) / 0.8).clamp(0.0, 1.0),
    );
    final gaucheBarre = avecRetour ? 64.0 : TablTokens.margeEcran;
    final cx = lerpDouble(largeur / 2, gaucheBarre + _petite / 2, e)!;
    final cy = lerpDouble(hautPage - replie, haut + kToolbarHeight / 2, e)!;
    final echellePhoto = lerpDouble(1, _petite / _photo, e)!;

    final styleGrand = c.titreAccueil.copyWith(
      height: 1.1,
      letterSpacing: -0.4,
    );
    final stylePetit = c.lieuPhoto;
    final rapport = (stylePetit.fontSize ?? 17) / (styleGrand.fontSize ?? 32);
    final nom = TextPainter(
      text: TextSpan(text: pseudo, style: styleGrand),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final largeurNom = nom.width;
    nom.dispose();
    final gaucheNomPetit = gaucheBarre + _petite + 10;
    // La place du prénom, à sa taille de départ.
    final placeGrande = largeur - 2 * TablTokens.margeEcran;
    final placePetite = (largeur - gaucheNomPetit - 64) / rapport;
    final placeNom = math.min(
      largeurNom,
      lerpDouble(placeGrande, placePetite, e)!,
    );
    // Vers la droite de la photo, quelle que soit sa taille en route :
    // jamais dessous.
    final xNom = lerpDouble(
      (largeur - math.min(largeurNom, placeGrande)) / 2,
      cx + echellePhoto * _photo / 2 + 10,
      e,
    )!;
    final cyNom = lerpDouble(
      hautPage - replie + _photo / 2 + 10 + _hauteurNom / 2,
      haut + kToolbarHeight / 2,
      e,
    )!;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: barreEtat,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: -replie * 0.5,
            height: hauteurCouverture,
            child: Opacity(
              opacity: (1 - t * 1.1).clamp(0.0, 1.0),
              child: IgnorePointer(ignoring: t > 0.3, child: couverture),
            ),
          ),
          // La page, arrondie, qui mord sur le bas de la couverture.
          Positioned(
            left: 0,
            right: 0,
            top: hautPage - replie,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.fond,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(morsure),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: c.fond.withValues(
                  alpha: ((t - 0.6) / 0.4).clamp(0.0, 1.0),
                ),
              ),
            ),
          ),
          Positioned(
            left: TablTokens.margeEcran,
            right: TablTokens.margeEcran,
            top: hautPage - _photo / 2 - replie,
            child: Opacity(
              opacity: (1 - t * 1.6).clamp(0.0, 1.0),
              child: IgnorePointer(
                ignoring: t > 0.5,
                child: _Identite(
                  abonnes: abonnes,
                  abonnements: abonnements,
                  chiffres: chiffres,
                  action: action,
                ),
              ),
            ),
          ),
          // Le prénom, puis la photo par-dessus : les mêmes du début à la
          // fin, qui se déplacent.
          Positioned(
            left: xNom,
            top: cyNom - _hauteurNom / 2,
            height: _hauteurNom,
            width: placeNom + 1,
            child: IgnorePointer(
              child: Transform.scale(
                scale: lerpDouble(1, rapport, e)!,
                alignment: Alignment.centerLeft,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    pseudo,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: styleGrand,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: cx - _photo / 2,
            top: cy - _photo / 2,
            width: _photo,
            height: _photo,
            child: Transform.scale(
              scale: echellePhoto,
              child: _PhotoCerclee(
                pseudo: pseudo,
                photoUrl: photoUrl,
                // Le crayon s'efface dès que la photo part.
                onModifier: e < 0.3 ? onModifier : null,
                pastille: (1 - e / 0.3).clamp(0.0, 1.0),
              ),
            ),
          ),
          if (coin != null)
            Positioned(
              top: hautPage - replie + _hautCoin,
              right: TablTokens.margeEcran,
              child: Opacity(
                opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                child: IgnorePointer(ignoring: t > 0.5, child: coin),
              ),
            ),
          if (boutons != null)
            Positioned(
              top: haut + (kToolbarHeight - hauteurBoutons) / 2,
              right: 14,
              child: boutons!(t < 0.6),
            ),
        ],
      ),
    );
  }
}

class _Identite extends StatelessWidget {
  const _Identite({
    required this.abonnes,
    required this.abonnements,
    required this.chiffres,
    required this.action,
  });

  final CompteurProfil abonnes;
  final CompteurProfil abonnements;
  final List<CompteurProfil> chiffres;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // La photo et le prénom sont posés à part, par-dessus : ils
        // glissent jusqu'à la barre compacte (voir [TablEnTeteProfil]).
        const SizedBox(
          width: TablEnTeteProfil._photo,
          height: TablEnTeteProfil._photo,
        ),
        const SizedBox(height: 10),
        const SizedBox(height: TablEnTeteProfil._hauteurNom),
        const SizedBox(height: 4),
        SizedBox(
          height: 22,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Lien(compteur: abonnes),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('·', style: c.detail),
              ),
              TablCible(
                id: 'compteur-abonnements',
                rayon: 10,
                marge: 4,
                child: _Lien(compteur: abonnements),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 32,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              for (var i = 0; i < chiffres.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '·',
                      style: c.detail.copyWith(color: c.accentTexte),
                    ),
                  ),
                _Chiffre(compteur: chiffres[i]),
              ],
            ],
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: action!),
        ],
      ],
    );
  }
}

/// « 12 abonnés », à toucher ; le point d'accent si des demandes
/// attendent.
class _Lien extends StatelessWidget {
  const _Lien({required this.compteur});

  final CompteurProfil compteur;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final nombre = compteur.nombre;
    final texte = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: nombre == null ? '—' : '$nombre',
                style: c.detail.copyWith(
                  color: c.texte,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(text: ' ${compteur.libelle}'),
            ],
          ),
          style: c.detail,
        ),
        if (compteur.pastille) ...[
          const SizedBox(width: 5),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: c.accentTexte,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
    final libelle = '${nombre ?? ''} ${compteur.libelle}';
    if (compteur.onPresse == null) {
      return Semantics(label: libelle, excludeSemantics: true, child: texte);
    }
    return Semantics(
      button: true,
      label: libelle,
      excludeSemantics: true,
      child: InkWell(
        onTap: compteur.onPresse,
        borderRadius: BorderRadius.circular(TablTokens.arrondiS),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: texte,
        ),
      ),
    );
  }
}

/// « 40 restaurants » : le chiffre monte jusqu'à sa valeur à l'arrivée.
class _Chiffre extends StatelessWidget {
  const _Chiffre({required this.compteur});

  final CompteurProfil compteur;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final nombre = compteur.nombre;
    return Semantics(
      label: '${nombre ?? ''} ${compteur.libelle}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (nombre ?? 0).toDouble()),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (context, valeur, _) => Text(
              nombre == null ? '—' : '${valeur.round()}',
              style: c.titreEcran.copyWith(
                height: 1.1,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(compteur.libelle, style: c.detail),
        ],
      ),
    );
  }
}

/// La photo de profil, dans un anneau sobre de la couleur de la page,
/// avec une ombre légère ; la pastille crayon pour modifier son profil.
class _PhotoCerclee extends StatelessWidget {
  const _PhotoCerclee({
    required this.pseudo,
    required this.photoUrl,
    required this.onModifier,
    this.pastille = 1,
  });

  final String pseudo;
  final String? photoUrl;
  final VoidCallback? onModifier;

  /// L'opacité du crayon (il s'efface quand la photo se range).
  final double pastille;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    const taille = TablEnTeteProfil._photo;
    return SizedBox(
      width: taille,
      height: taille,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.fond,
              boxShadow: c.ombreCarte,
            ),
            child: Padding(
              padding: const EdgeInsets.all(TablEnTeteProfil._anneau),
              child: TablAvatarAgrandissable(
                pseudo: pseudo,
                photoUrl: photoUrl,
                rayon: taille / 2 - TablEnTeteProfil._anneau,
              ),
            ),
          ),
          if (onModifier != null)
            Positioned(
              right: -6,
              bottom: -2,
              child: Opacity(
                opacity: pastille,
                child: Semantics(
                  button: true,
                  label: tr.modifierLeProfil,
                  excludeSemantics: true,
                  child: Material(
                    color: c.plein,
                    shape: CircleBorder(
                      side: BorderSide(color: c.fond, width: 3),
                    ),
                    child: InkWell(
                      onTap: onModifier,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: Icon(
                          Icons.edit_rounded,
                          size: 15,
                          color: c.texte,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
