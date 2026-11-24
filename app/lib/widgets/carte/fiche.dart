import 'package:flutter/material.dart';

import '../../theme/apparence.dart';
import '../../theme/tokens.dart';
import '../bouton_verre.dart';
import '../bulles_personnes.dart';
import 'explorer.dart';

/// Une petite étiquette de section, en capitales espacées
/// (« AVIS DU CERCLE »).
class TablEtiquetteFiche extends StatelessWidget {
  const TablEtiquetteFiche({
    super.key,
    required this.texte,
    this.enAccent = false,
  });

  final String texte;
  final bool enAccent;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Text(
      texte.toUpperCase(),
      style: enAccent ? c.rubrique.copyWith(color: c.accentTexte) : c.rubrique,
    );
  }
}

/// Une case de la fiche : une carte pleine.
class _Case extends StatelessWidget {
  const _Case({required this.child, this.onPresse, this.remplissage});

  final Widget child;
  final VoidCallback? onPresse;
  final EdgeInsets? remplissage;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final contenu = Container(
      padding: remplissage ?? const EdgeInsets.all(TablTokens.espaceM),
      decoration: BoxDecoration(
        color: c.pleinBas,
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        border: Border.all(color: c.bordFin),
      ),
      child: child,
    );
    if (onPresse == null) return contenu;
    return GestureDetector(onTap: onPresse, child: contenu);
  }
}

/// Le haut de la fiche : la photo en grand sous un voile qui se fond dans
/// le fond de la page, le retour, le marque-page (en verre sombre, sur la
/// photo), le nom et où c'est ; une mention en accent quand c'est l'une de
/// mes adresses.
class TablHerosFiche extends StatelessWidget {
  const TablHerosFiche({
    super.key,
    required this.nom,
    required this.sousTitre,
    required this.photoUrl,
    required this.onRetour,
    this.mention,
    this.onMarquePage,
    this.gardee = false,
  });

  final String nom;

  /// "Liège · 19 rue Hors-Château".
  final String sousTitre;
  final String? photoUrl;

  /// "Votre adresse · 7 fois".
  final String? mention;
  final VoidCallback onRetour;

  /// Garde ou retire l'adresse de mes envies ; `null` : pas de marque-page.
  final VoidCallback? onMarquePage;

  /// L'adresse est dans mes envies : marque-page plein, en accent.
  final bool gardee;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final haut = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: 300 + haut,
      child: Stack(
        fit: StackFit.expand,
        children: [
          TablPhotoLieu(
            nom: nom,
            url: photoUrl,
            taille: null,
            rayon: 0,
            tailleLettre: 140,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.3, 0.62, 1],
                // Le voile du haut protège les ronds posés sur la photo ; le
                // bas se fond dans la page, où le nom se pose.
                colors: [
                  TablSurPhoto.voile.withValues(alpha: 0.55),
                  TablSurPhoto.voile.withValues(alpha: 0),
                  c.fond.withValues(alpha: 0.2),
                  c.fond,
                ],
              ),
            ),
          ),
          Positioned(
            top: haut + TablTokens.espaceS,
            left: TablTokens.espaceM,
            child: TablNuit(
              child: TablBoutonVerre(
                icone: Icons.arrow_back_rounded,
                libelle: 'Retour',
                onPresse: onRetour,
              ),
            ),
          ),
          if (onMarquePage != null)
            Positioned(
              top: haut + TablTokens.espaceS,
              right: TablTokens.espaceM,
              child: TablNuit(
                child: TablBoutonVerre(
                  icone: gardee
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  libelle: gardee
                      ? 'Retirer de mes envies'
                      : 'Garder pour plus tard',
                  enAccent: gardee,
                  onPresse: onMarquePage!,
                ),
              ),
            ),
          Positioned(
            left: TablTokens.espaceM,
            right: TablTokens.espaceM,
            bottom: TablTokens.espaceM,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mention != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        TablTokens.arrondiBouton,
                      ),
                      color: c.plein,
                      border: Border.all(
                        color: c.accentTexte.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      mention!.toUpperCase(),
                      style: c.rubrique.copyWith(color: c.accentTexte),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  nom,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: c.titreAccueil.copyWith(
                    height: 1.05,
                    letterSpacing: -0.6,
                    shadows: [
                      Shadow(
                        color: c.fond.withValues(alpha: 0.7),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                ),
                if (sousTitre.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    sousTitre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: c.detail.copyWith(color: c.texteDoux),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Une action de la fiche (« Garder », « Proposer », « Carte ») : une
/// icône au-dessus de son nom.
class ActionFiche {
  const ActionFiche({
    required this.icone,
    required this.libelle,
    required this.onPresse,
    this.active = false,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback onPresse;

  /// Déjà faite (« Gardée ») : en accent.
  final bool active;
}

class TablActionsFiche extends StatelessWidget {
  const TablActionsFiche({super.key, required this.actions});

  final List<ActionFiche> actions;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Row(
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: TablTokens.espaceS),
          Expanded(
            child: Semantics(
              button: true,
              label: actions[i].libelle,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: actions[i].onPresse,
                child: Container(
                  height: 58,
                  decoration: BoxDecoration(
                    color: actions[i].active
                        ? c.accentTexte.withValues(alpha: 0.1)
                        : c.pleinBas,
                    borderRadius: BorderRadius.circular(TablTokens.arrondiM),
                    border: Border.all(
                      color: actions[i].active
                          ? c.accentTexte.withValues(alpha: 0.45)
                          : c.bordFin,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        actions[i].icone,
                        size: 18,
                        color: actions[i].active ? c.accentTexte : c.texte,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        actions[i].libelle,
                        style: c.petit.copyWith(
                          fontWeight: FontWeight.w600,
                          color: actions[i].active ? c.accentTexte : c.texte,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// L'avis du cercle (« 4,7 / 5 😍 »), à gauche, et à droite qui le
/// connaît et qui y retourne.
class TablAvisCercle extends StatelessWidget {
  const TablAvisCercle({
    super.key,
    required this.note,
    required this.emoji,
    required this.detailAvis,
    required this.connaissent,
    required this.visagesConnaissent,
    required this.yRetournent,
    required this.onConnaissent,
    required this.onYRetournent,
  });

  /// "4,7", `null` sans avis.
  final String? note;
  final String? emoji;

  /// "3 avis · 1 passage sans avis".
  final String detailAvis;
  final int connaissent;
  final List<BullePersonne> visagesConnaissent;
  final int yRetournent;
  final VoidCallback? onConnaissent;
  final VoidCallback? onYRetournent;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Case(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TablEtiquetteFiche(
                    texte: 'Avis du cercle',
                    enAccent: true,
                  ),
                  const Spacer(),
                  if (note != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(note!, style: c.titreAccueil.copyWith(height: 1)),
                        Text(' / 5', style: c.detail),
                        if (emoji != null) ...[
                          const SizedBox(width: 6),
                          Text(emoji!, style: const TextStyle(fontSize: 20)),
                        ],
                      ],
                    )
                  else
                    Text('Pas encore d\'avis', style: c.lieuPhoto),
                  const SizedBox(height: 6),
                  Text(detailAvis, style: c.petit),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Case(
                    onPresse: onConnaissent,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$connaissent',
                              style: c.titreEcran.copyWith(height: 1),
                            ),
                            const SizedBox(width: 6),
                            TablEtiquetteFiche(
                              texte: connaissent == 1
                                  ? 'connaît'
                                  : 'connaissent',
                            ),
                          ],
                        ),
                        if (visagesConnaissent.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              TablBullesPersonnes(
                                bulles: visagesConnaissent,
                                taille: 22,
                              ),
                              const Spacer(),
                              if (onConnaissent != null)
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: c.texteDetail,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _Case(
                    onPresse: onYRetournent,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$yRetournent',
                              style: c.titreEcran.copyWith(height: 1),
                            ),
                            const SizedBox(width: 6),
                            TablEtiquetteFiche(
                              texte: yRetournent == 1
                                  ? 'y retourne'
                                  : 'y retournent',
                            ),
                          ],
                        ),
                        if (onYRetournent != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text('Voir qui', style: c.petit),
                              const Spacer(),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: c.texteDetail,
                              ),
                            ],
                          ),
                        ],
                      ],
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

/// « Première découverte » : qui de mon cercle y est allé le premier.
class TablPremiereDecouverte extends StatelessWidget {
  const TablPremiereDecouverte({
    super.key,
    required this.visage,
    required this.annee,
    this.onPresse,
  });

  final BullePersonne visage;
  final String annee;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return _Case(
      onPresse: onPresse,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.accentTexte.withValues(alpha: 0.5)),
            ),
            child: Icon(Icons.explore_outlined, size: 17, color: c.accentTexte),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TablEtiquetteFiche(
                  texte: 'Première découverte',
                  enAccent: true,
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    TablBullesPersonnes(bulles: [visage], taille: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        visage.pseudo,
                        overflow: TextOverflow.ellipsis,
                        style: c.titreFeuille,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            annee,
            style: c.nom.copyWith(
              letterSpacing: 1,
              color: c.accentTexte.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mon histoire ici : combien de fois, depuis quand je n'y suis pas
/// retourné — ou « Pas encore dans votre histoire ».
class TablMonHistoireFiche extends StatelessWidget {
  const TablMonHistoireFiche({
    super.key,
    required this.fois,
    required this.depuis,
    required this.detail,
  });

  final int fois;

  /// ("2", "mois") depuis la dernière fois ; `null` : aujourd'hui.
  final ({String nombre, String unite})? depuis;

  /// "Depuis janvier 2026 · dernière fois le 21 août 2026".
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    if (fois == 0) {
      return _Case(
        child: Text(
          'Pas encore dans votre histoire.',
          style: c.corps.copyWith(color: c.texteDetail),
        ),
      );
    }
    final d = depuis;
    return _Case(
      remplissage: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$fois', style: c.titreAccueil.copyWith(height: 1)),
                    const SizedBox(height: 4),
                    const TablEtiquetteFiche(texte: 'fois ici'),
                  ],
                ),
                const SizedBox(width: 16),
                VerticalDivider(width: 1, color: c.bord),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d == null ? 'Aujourd\'hui' : '${d.nombre} ${d.unite}',
                        style: c.titreAccueil.copyWith(height: 1),
                      ),
                      const SizedBox(height: 4),
                      TablEtiquetteFiche(
                        texte: d == null
                            ? 'votre dernière fois'
                            : 'depuis votre dernière fois',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (detail.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(detail, style: c.petit),
          ],
        ],
      ),
    );
  }
}

/// « Ce qui ressort » : chaque impression, combien de fois elle a été
/// dite, et un trait d'accent à sa mesure.
class TablCeQuiRessort extends StatelessWidget {
  const TablCeQuiRessort({super.key, required this.impressions});

  final List<({String libelle, int fois})> impressions;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final max = impressions.isEmpty
        ? 1
        : impressions.map((i) => i.fois).reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final i in impressions)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(i.libelle, style: c.corps)),
                    Text(
                      i.fois == 1 ? '1 fois' : '${i.fois} fois',
                      style: c.petit,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: i.fois / max,
                    minHeight: 2,
                    backgroundColor: c.bordFin,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
