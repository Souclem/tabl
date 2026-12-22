import 'package:flutter/material.dart';

import '../../theme/menu_fiche.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';
import '../bulles_personnes.dart';
import '../nombre_qui_monte.dart';

import '../../l10n/textes.dart';

// Sous les notes de la fiche d'un restaurant (maquette « 39a ») : le prix
// et ce que ceux qui y sont allés ont vu, les proches, l'adresse.

/// L'icône d'une info, par sa clé ; `null` : un mot à la place (halal,
/// casher).
IconData? iconeInfoFiche(String cle) => switch (cle) {
  'calme' => Icons.volume_down_outlined,
  'anime' => Icons.celebration_outlined,
  'musique' => Icons.music_note_rounded,
  'romantique' => Icons.favorite_border_rounded,
  'decontracte' => Icons.weekend_outlined,
  'entreeSansMarche' => Icons.accessible_rounded,
  'toilettesAdaptees' => Icons.wc_rounded,
  'boucleAuditive' => Icons.hearing_rounded,
  'enfantsBienvenus' => Icons.family_restroom_rounded,
  'chaiseHaute' => Icons.chair_alt_outlined,
  'menuEnfant' => Icons.child_care_rounded,
  'terrasse' => Icons.deck_outlined,
  'chiensAcceptes' => Icons.pets_rounded,
  'groupes' => Icons.groups_outlined,
  'parking' => Icons.local_parking_rounded,
  'reservationConseillee' => Icons.event_available_outlined,
  'carteDesVins' => Icons.wine_bar_outlined,
  'vinNature' => Icons.grass_rounded,
  'vinBio' => Icons.compost_rounded,
  'cocktails' => Icons.local_bar_outlined,
  'bieresArtisanales' => Icons.sports_bar_outlined,
  'vegetarien' => Icons.eco_outlined,
  'vegan' => Icons.spa_outlined,
  'sansGluten' => Icons.grain_rounded,
  _ => null,
};

/// Une carte pleine de la fiche.
class TablCarteFiche extends StatelessWidget {
  const TablCarteFiche({
    super.key,
    required this.child,
    this.padding,
    this.arrondi = TablTokens.arrondiL,
  });

  final Widget child;
  final EdgeInsets? padding;
  final double arrondi;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: c.plein,
        borderRadius: BorderRadius.circular(arrondi),
        border: Border.all(color: c.bordFin),
        boxShadow: c.ombreCarte,
      ),
      child: child,
    );
  }
}

/// Un bouton de la fiche : une pilule d'encre, ou seulement cerclée
/// ([contour]). `onPresse: null` : pâle.
class TablBoutonFiche extends StatelessWidget {
  const TablBoutonFiche({
    super.key,
    required this.libelle,
    required this.onPresse,
    this.icone,
    this.contour = false,
    this.hauteur = 46,
  });

  final String libelle;
  final VoidCallback? onPresse;
  final IconData? icone;
  final bool contour;
  final double hauteur;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final encre = contour ? c.texte : c.surTexte;
    return Semantics(
      button: true,
      enabled: onPresse != null,
      child: GestureDetector(
        onTap: onPresse,
        child: AnimatedContainer(
          duration: TablTokens.duree,
          height: hauteur,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: contour
                ? c.texte.withValues(alpha: 0)
                : c.texte.withValues(alpha: onPresse == null ? 0.35 : 1),
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
            border: Border.all(
              color: c.texte.withValues(alpha: contour ? 1 : 0),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone case final icone?) ...[
                Icon(icone, size: 18, color: encre),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  libelle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: c.nom.copyWith(color: encre, height: 1.2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une info affichée : sa clé (pour l'icône) et son nom court.
typedef InfoAffichee = ({String cle, String libelle, String court});

/// Le prix d'un plat (« €€ », sur quatre), et ce que ceux qui y sont allés
/// ont vu, chacun dans un rond coché. La toucher ouvre tout.
class TablPrixEtInfosFiche extends StatelessWidget {
  const TablPrixEtInfosFiche({
    super.key,
    this.prix,
    this.detailPrix,
    this.infos = const [],
    this.onVoir,
  });

  /// De 1 à 4 ; `null` : on ne sait pas.
  final int? prix;

  /// « 15–25 € ».
  final String? detailPrix;

  /// Les plus sûres d'abord : celles qui tiennent sur deux rangées sont
  /// montrées.
  final List<InfoAffichee> infos;
  final VoidCallback? onVoir;

  static const _largeurInfo = 60.0;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final prix = this.prix;
    return Semantics(
      button: onVoir != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onVoir,
        child: TablCarteFiche(
          arrondi: 22,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (prix != null)
                Semantics(
                  label: tr.prixDUnPlatValeur(
                    detailPrix ?? tr.prixSurQuatre(prix),
                  ),
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      Text(tr.plat, style: c.petit),
                      const SizedBox(width: 10),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '€' * prix),
                            TextSpan(
                              text: '€' * (4 - prix),
                              style: TextStyle(color: c.bordFort),
                            ),
                          ],
                        ),
                        style: TablMenuFicheStyles.prix.copyWith(
                          color: c.texte,
                        ),
                      ),
                      const Spacer(),
                      if (detailPrix case final detail?)
                        Text(
                          detail,
                          style: c.petit.copyWith(fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
              if (prix != null && infos.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Container(height: 1, color: c.bordFin),
                ),
              if (infos.isNotEmpty)
                LayoutBuilder(
                  builder: (context, contraintes) {
                    final parRangee = (contraintes.maxWidth / _largeurInfo)
                        .floor();
                    final largeur = contraintes.maxWidth / parRangee;
                    final places = parRangee * 2;
                    final montrees = infos.length <= places
                        ? infos
                        : infos.take(places - 1).toList();
                    final reste = infos.length - montrees.length;
                    return Wrap(
                      runSpacing: 10,
                      children: [
                        for (final info in montrees)
                          SizedBox(
                            width: largeur,
                            child: _RondInfo(
                              info: info,
                              fond: c.estSombre ? c.bordFin : c.tuileChaude,
                            ),
                          ),
                        if (reste > 0)
                          SizedBox(
                            width: largeur,
                            child: _Plus(texte: '+$reste', taille: 42),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le rond d'une info, son icône, sa coche verte et son nom dessous.
class _RondInfo extends StatelessWidget {
  const _RondInfo({required this.info, required this.fond});

  final InfoAffichee info;
  final Color fond;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      label: info.libelle,
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox.square(
            dimension: 42,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: TablRondInfo(cle: info.cle, fond: fond),
                ),
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: TablMenuFicheStyles.coche,
                      boxShadow: [BoxShadow(color: c.plein, spreadRadius: 2)],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 11,
                      color: TablMenuFicheStyles.surCoche,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                info.court,
                maxLines: 1,
                style: TablMenuFicheStyles.info.copyWith(color: c.texte),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Le rond d'une info : son icône, ou son nom en petites capitales.
class TablRondInfo extends StatelessWidget {
  const TablRondInfo({super.key, required this.cle, this.fond});

  final String cle;
  final Color? fond;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final icone = iconeInfoFiche(cle);
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fond ?? c.tuileChaude,
      ),
      child: icone != null
          ? Icon(icone, size: 23, color: c.texte)
          : Text(
              cle.toUpperCase(),
              style: TablMenuFicheStyles.motInfo.copyWith(color: c.texte),
            ),
    );
  }
}

/// « +3 », dans un rond cerclé.
class _Plus extends StatelessWidget {
  const _Plus({required this.texte, required this.taille});

  final String texte;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        width: taille,
        height: taille,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c.bordFort),
        ),
        child: Text(
          texte,
          style: c.petit.copyWith(
            fontWeight: FontWeight.w600,
            color: c.texteDoux,
          ),
        ),
      ),
    );
  }
}

/// « 12 proches y sont allés » : le nombre monte, leurs têtes (celles des
/// habitués cerclées d'or), et « Demander leur avis ».
class TablProchesFiche extends StatelessWidget {
  const TablProchesFiche({
    super.key,
    required this.nombre,
    required this.texte,
    required this.visages,
    this.nombreHabitues = 0,
    this.habitues,
    this.onVoir,
    this.libelleDemander,
    this.onDemander,
  });

  final int nombre;

  /// « proches y sont allés ».
  final String texte;

  /// Les plus fidèles d'abord : les [nombreHabitues] premiers sont cerclés
  /// d'or. Deux rangées au plus sont montrées.
  final List<BullePersonne> visages;
  final int nombreHabitues;

  /// « 4 habitués ».
  final String? habitues;

  /// La liste de qui y est allé.
  final VoidCallback? onVoir;

  /// « Demander son avis », s'ils ne sont qu'un.
  final String? libelleDemander;

  /// `null` : pas de bouton.
  final VoidCallback? onDemander;

  static const _visage = 34.0;
  static const _case = 42.0;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.texte.withValues(alpha: c.estSombre ? 0.06 : 0.04),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: onVoir != null,
            label: '$nombre $texte',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onVoir,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _titre(c),
                  if (visages.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _visages(c),
                  ],
                ],
              ),
            ),
          ),
          if (onDemander != null) ...[
            const SizedBox(height: 14),
            TablBoutonFiche(
              libelle: libelleDemander ?? tr.demanderLeurAvis,
              icone: Icons.chat_bubble_outline_rounded,
              onPresse: onDemander,
            ),
          ],
        ],
      ),
    );
  }

  Widget _titre(TablCouleurs c) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      TablAuRegard(
        builder: (context, vu) => TablNombreQuiMonte(
          '$nombre',
          actif: vu,
          style: TablMenuFicheStyles.compte.copyWith(color: c.texte),
        ),
      ),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          texte,
          style: c.pastille.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
      ),
      if (habitues case final habitues?) ...[
        const SizedBox(width: 8),
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: TablMenuFicheStyles.anneau,
                  width: 2.5,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              habitues,
              style: c.petit.copyWith(
                fontWeight: FontWeight.w600,
                color: c.texte,
              ),
            ),
          ],
        ),
      ],
    ],
  );

  Widget _visages(TablCouleurs c) => LayoutBuilder(
    builder: (context, contraintes) {
      final places = (contraintes.maxWidth / _case).floor() * 2;
      final tous = visages.length <= places && visages.length == nombre;
      final montres = tous ? visages : visages.take(places - 1).toList();
      final reste = nombre - montres.length;
      return Wrap(
        runSpacing: 6,
        children: [
          for (final (i, v) in montres.indexed)
            SizedBox.square(
              dimension: _case,
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      if (i < nombreHabitues)
                        const BoxShadow(
                          color: TablMenuFicheStyles.anneau,
                          spreadRadius: 3.5,
                        ),
                      BoxShadow(color: c.plein, spreadRadius: 1.5),
                    ],
                  ),
                  // Une tête : son profil ([BullePersonne.onPresse]) ;
                  // ailleurs, le cadre ouvre « Qui y est allé ».
                  child: TablVersProfil(
                    pseudo: v.pseudo,
                    onPresse: v.onPresse,
                    child: TablAvatar(
                      pseudo: v.pseudo,
                      photoUrl: v.photoUrl,
                      rayon: _visage / 2,
                    ),
                  ),
                ),
              ),
            ),
          if (reste > 0)
            SizedBox.square(
              dimension: _case,
              child: Center(
                child: _Plus(texte: '+$reste', taille: _visage + 2),
              ),
            ),
        ],
      );
    },
  );
}

/// L'adresse et l'itinéraire (maquette « 39a ») : où c'est, à quelle
/// distance ; puis à pied ou en voiture, combien de temps, et
/// « Itinéraire ».
class TablAdresseFiche extends StatelessWidget {
  const TablAdresseFiche({
    super.key,
    required this.adresse,
    this.ville = '',
    this.distance,
    this.dureeAPied,
    this.dureeEnVoiture,
    this.aPied = true,
    this.onChoisirAPied,
    this.onItineraire,
  });

  final String adresse;

  /// En gras devant l'adresse ; vide : l'adresse seule.
  final String ville;

  /// « 1,2 km » ; `null` : on ne sait pas d'où je pars.
  final String? distance;

  /// « 15 min » ; `null` : « À pied », « En voiture ».
  final String? dureeAPied;
  final String? dureeEnVoiture;

  /// Le trajet choisi : à pied, sinon en voiture.
  final bool aPied;
  final ValueChanged<bool>? onChoisirAPied;

  /// `null` : on ne sait pas comment y aller (ni choix ni bouton).
  final VoidCallback? onItineraire;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final distance = this.distance;
    final onItineraire = this.onItineraire;
    return TablCarteFiche(
      arrondi: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onItineraire,
            child: Row(
              children: [
                Icon(Icons.place_outlined, size: 18, color: c.accentTexte),
                const SizedBox(width: 7),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (ville.isNotEmpty)
                          TextSpan(
                            text: adresse.isEmpty ? ville : '$ville · ',
                            style: c.nom,
                          ),
                        TextSpan(text: adresse, style: c.detail),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (distance != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    distance,
                    style: c.petit.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
          if (onItineraire != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: c.texte.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ModeTrajet(
                            icone: Icons.directions_walk_rounded,
                            libelle: dureeAPied ?? tr.aPied,
                            semantique: tr.aPied,
                            choisi: aPied,
                            onPresse: onChoisirAPied == null
                                ? null
                                : () => onChoisirAPied!(true),
                          ),
                        ),
                        Expanded(
                          child: _ModeTrajet(
                            icone: Icons.directions_car_rounded,
                            libelle: dureeEnVoiture ?? tr.enVoiture,
                            semantique: tr.enVoiture,
                            choisi: !aPied,
                            onPresse: onChoisirAPied == null
                                ? null
                                : () => onChoisirAPied!(false),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TablBoutonFiche(
                  libelle: tr.itineraire,
                  icone: Icons.near_me_rounded,
                  onPresse: onItineraire,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// À pied ou en voiture : une moitié du choix, blanche une fois choisie.
class _ModeTrajet extends StatelessWidget {
  const _ModeTrajet({
    required this.icone,
    required this.libelle,
    required this.semantique,
    required this.choisi,
    required this.onPresse,
  });

  final IconData icone;
  final String libelle;
  final String semantique;
  final bool choisi;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      selected: choisi,
      label: libelle == semantique ? semantique : '$semantique, $libelle',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: AnimatedContainer(
          duration: TablTokens.dureeCourte,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: choisi ? c.plein : c.plein.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(20),
            boxShadow: choisi ? c.ombreCarte : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icone, size: 17, color: c.texte),
                const SizedBox(width: 5),
                Text(libelle, style: c.nom.copyWith(height: 1.2)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
