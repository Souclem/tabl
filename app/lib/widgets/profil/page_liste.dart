import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/apercu_carte.dart';
import '../../theme/apparence.dart';
import '../../theme/listes.dart';
import '../../theme/tokens.dart';
import '../carte/carte_en_avant.dart';
import 'listes_profil.dart';

import '../../l10n/textes.dart';
import '../chargement.dart';

/// Le haut d'une liste : son [image] jusque sous la barre d'état, ses
/// boutons posés dessus. En défilant, elle laisse la place à une barre de
/// papier avec le [titre]. La page a le papier de l'Explorer
/// ([TablPageListe.fond]) : ses cartes s'y détachent.
class TablEnTeteListe extends StatelessWidget {
  const TablEnTeteListe({
    super.key,
    required this.titre,
    required this.image,
    required this.retour,
    this.actions = const [],
  });

  final String titre;
  final Widget image;
  final Widget retour;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _Delegue(this, MediaQuery.paddingOf(context).top),
  );
}

/// Le papier d'une page de liste.
abstract final class TablPageListe {
  static Color fond(BuildContext context) => TablApercuCarte.of(context).fond;
}

class _Delegue extends SliverPersistentHeaderDelegate {
  _Delegue(this.enTete, this.haut);

  final TablEnTeteListe enTete;
  final double haut;

  static const _barre = TablTokens.tailleRond + 2 * TablTokens.espaceXs;

  @override
  double get minExtent => haut + _barre;

  @override
  double get maxExtent => haut + TablImagesListes.enTete;

  @override
  bool shouldRebuild(_Delegue avant) =>
      avant.enTete != enTete || avant.haut != haut;

  @override
  Widget build(BuildContext context, double decalage, bool recouvre) {
    final c = TablCouleurs.of(context);
    final t = (decalage / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final surImage = t < 0.7;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: surImage ? TablCouleurs.nuit.barreEtat : c.barreEtat,
      child: ColoredBox(
        color: TablApercuCarte.of(context).fond,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (t < 1)
              Opacity(
                opacity: 1 - const Interval(0.5, 1).transform(t),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    minHeight: maxExtent,
                    maxHeight: maxExtent,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        enTete.image,
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: TablImagesListes.voileHaut,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              top: haut + TablTokens.espaceXs,
              left: TablTokens.margeEcran,
              right: TablTokens.margeEcran,
              child: TablNuit(
                active: surImage,
                child: Row(
                  children: [
                    enTete.retour,
                    const SizedBox(width: TablTokens.espaceS),
                    Expanded(
                      child: ExcludeSemantics(
                        child: Opacity(
                          opacity: const Interval(0.8, 1).transform(t),
                          child: Text(
                            enTete.titre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: c.nom,
                          ),
                        ),
                      ),
                    ),
                    for (final a in enTete.actions) ...[
                      const SizedBox(width: TablTokens.espaceS),
                      a,
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une adresse d'une liste, comme dans l'Explorer (tuile 40a) mise en
/// ligne : sa photo, son nom, sa cuisine et sa ville, les proches qui y
/// sont allés ; sa note à droite.
///
/// Composant pur : tout arrive prêt à afficher.
class TablCarteAdresse extends StatelessWidget {
  const TablCarteAdresse({
    super.key,
    required this.image,
    required this.nom,
    required this.detail,
    required this.onPresse,
    this.note,
    this.titreNote,
    this.visages = const [],
    this.proches,
    this.aTester = false,
    this.onPresseVisage,
    this.onPressePhoto,
  });

  final Widget image;
  final String nom;

  /// « Brasserie · Liège ».
  final String detail;

  /// « 4,8 », et de qui elle est (« Votre note ») ; `null` : pas de note.
  final String? note;
  final String? titreNote;

  /// Trois au plus, puis « 5 proches ».
  final List<({String pseudo, String? photoUrl})> visages;
  final String? proches;

  /// Enregistrée, pas encore essayée.
  final bool aTester;

  /// Toute la carte : la page du restaurant.
  final VoidCallback onPresse;

  /// Une tête touchée : son profil ; `null` : elle suit la carte.
  final ValueChanged<int>? onPresseVisage;

  /// La photo touchée : sa publication ; `null` : elle suit la carte.
  final VoidCallback? onPressePhoto;

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    final note = this.note;
    final proches = this.proches;
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        onTap: onPresse,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: a.pastille,
            borderRadius: BorderRadius.circular(TablApercuCarte.arrondiTuile),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            child: Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onPressePhoto,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      TablImagesListes.arrondiPhotoAdresse,
                    ),
                    child: SizedBox.square(
                      dimension: TablImagesListes.photoAdresse,
                      child: image,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nom,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: a.nomTuile,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: a.detailTuile,
                      ),
                      if (proches != null || aTester) ...[
                        const SizedBox(height: TablTokens.espaceS),
                        Wrap(
                          spacing: 7,
                          runSpacing: TablTokens.espaceXs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (visages.isNotEmpty)
                              TablVisagesApercu(
                                visages: visages,
                                taille: TablApercuCarte.visageTuile,
                                anneau: a.pastille,
                                onPresse: onPresseVisage,
                              ),
                            if (proches != null)
                              Text(proches, style: a.quiTuile),
                            if (aTester) const _ATester(),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(width: TablTokens.espaceS),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 88),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: TablNoteSurCinq(
                            note: note,
                            style: a.noteTuile,
                            styleSurCinq: a.surCinqTuile,
                          ),
                        ),
                        const SizedBox(height: TablTokens.espaceXs),
                        Text(
                          titreNote ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: a.titreNote,
                        ),
                      ],
                    ),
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

class _ATester extends StatelessWidget {
  const _ATester();

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.accentTexte.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TablTokens.espaceS,
          vertical: 3,
        ),
        child: Text(tr.aTester, style: c.petit.copyWith(color: c.accentTexte)),
      ),
    );
  }
}

/// Une photo à choisir pour la couverture d'une liste : son [rang] (« 1 »
/// est la grande), ou un rond vide.
class TablPhotoAChoisir extends StatelessWidget {
  const TablPhotoAChoisir({
    super.key,
    required this.url,
    required this.libelle,
    required this.rang,
    required this.onPresse,
  });

  final String url;

  /// « Photo 3 », pour les lecteurs d'écran.
  final String libelle;
  final int? rang;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final rang = this.rang;
    return Semantics(
      button: true,
      selected: rang != null,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedOpacity(
              opacity: rang == null ? 0.82 : 1,
              duration: TablTokens.dureeCourte,
              child: TablImageDeListe(url),
            ),
            Positioned(
              top: TablTokens.espaceS,
              right: TablTokens.espaceS,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: rang == null ? TablSurPhoto.verre : c.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: TablSurPhoto.ivoire, width: 2),
                ),
                child: SizedBox.square(
                  dimension: 26,
                  child: rang == null
                      ? null
                      : Center(
                          child: MediaQuery.withNoTextScaling(
                            child: Text(
                              '$rang',
                              style: c.petit.copyWith(
                                color: TablSurPhoto.ivoire,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La première case du choix des photos d'une couverture : prendre une
/// photo dans le téléphone (2026-12-15). [enCours] : elle part.
class TablAjoutPhotoTelephone extends StatelessWidget {
  const TablAjoutPhotoTelephone({
    super.key,
    required this.libelle,
    required this.onPresse,
    this.enCours = false,
  });

  /// « Une photo du téléphone ».
  final String libelle;
  final VoidCallback onPresse;
  final bool enCours;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enCours ? null : onPresse,
        child: ColoredBox(
          color: c.bordFin,
          child: Padding(
            padding: const EdgeInsets.all(TablTokens.espaceS),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (enCours)
                  const SizedBox.square(
                    dimension: 26,
                    child: TablChargementLune(),
                  )
                else
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 28,
                    color: c.texte,
                  ),
                const SizedBox(height: TablTokens.espaceXs),
                Text(
                  libelle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: c.petit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ce qui apparaît sous une adresse qu'on fait glisser de côté pour la
/// retirer de sa liste : du rouge, et le signe « retirer » du côté où elle
/// part.
class TablFondRetirer extends StatelessWidget {
  const TablFondRetirer({super.key, required this.cote});

  final Alignment cote;

  @override
  Widget build(BuildContext context) => Container(
    alignment: cote,
    margin: const EdgeInsets.only(bottom: TablTokens.espaceS),
    padding: const EdgeInsets.symmetric(horizontal: TablTokens.espaceL),
    decoration: BoxDecoration(
      color: TablCouleurs.of(context).erreur,
      borderRadius: BorderRadius.circular(TablApercuCarte.arrondiTuile),
    ),
    child: const Icon(
      Icons.remove_circle_outline_rounded,
      color: TablSurPhoto.ivoire,
    ),
  );
}
