import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../avatar.dart';
import '../pointilles.dart';

import '../../l10n/textes.dart';

/// Le haut de la finalisation, posé sur la photo sous « Plus tard » : le
/// lieu (touchez pour le changer), le moment du repas, et le mot quand il
/// y en a un (touchez pour le reprendre). Le texte arrive déjà prêt à
/// l'affichage.
class TablEnteteFinalisation extends StatelessWidget {
  const TablEnteteFinalisation({
    super.key,
    required this.lieu,
    required this.dateLisible,
    required this.legende,
    required this.onPresseLieu,
    required this.onPresseLegende,
    this.onPresseDate,
    this.lieuPrive = false,
    this.hotePseudo,
    this.hotePhotoUrl,
  });

  /// « Bibo », « Chez vous », « Chez Emma ». `null` : rien de choisi,
  /// « Où étiez-vous ? » dans un pointillé, sans fond.
  final String? lieu;

  /// Pas un restaurant : la maison, jamais l'épingle (l'épingle veut dire
  /// « sur la carte »).
  final bool lieuPrive;

  /// Chez une personne de Tabl : sa photo à la place de la maison.
  final String? hotePseudo;
  final String? hotePhotoUrl;

  final String dateLisible;

  /// Entre « », `null` : rien n'est encore écrit, rien ne s'affiche (le
  /// rail propose « Ajouter un mot »).
  final String? legende;
  final VoidCallback onPresseLieu;
  final VoidCallback onPresseLegende;

  /// Toucher la date la change (un moment qu'on modifie) ; `null` : elle
  /// n'est que lue.
  final VoidCallback? onPresseDate;

  static const _ombre = TablSurPhoto.ombreTexte;

  Widget _date(TablCouleurs c) {
    final style = TablTokens.policeCreation.copyWith(
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: c.texteDoux,
      shadows: _ombre,
    );
    final presse = onPresseDate;
    final texte = Text(
      dateLisible,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (presse == null) return texte;
    return Semantics(
      button: true,
      label: tr.changerLaDateDateLisible(dateLisible),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: presse,
        behavior: HitTestBehavior.opaque,
        // Une cible assez grande pour le doigt (elle en faisait ~25 pt).
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: texte),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 15,
                color: c.texteDetail,
                shadows: _ombre,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final lieu = this.lieu;
    final legende = this.legende;
    final hote = hotePseudo;
    final italique = c.titreSerif.copyWith(
      fontSize: 21,
      height: 1.24,
      fontStyle: FontStyle.italic,
      fontWeight: FontWeight.w400,
      shadows: _ombre,
    );
    final texteLieu = TablTokens.policeCreation.copyWith(
      fontSize: 17,
      letterSpacing: -0.17,
      shadows: _ombre,
    );
    final ligne = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hote != null)
          SizedBox.square(
            dimension: 20,
            // Profil : le moment qu'on écrit ; la toucher change le lieu.
            child: TablAvatar(pseudo: hote, photoUrl: hotePhotoUrl, rayon: 10),
          )
        else
          Icon(
            lieuPrive ? Icons.home_outlined : Icons.place_outlined,
            size: 15,
            color: c.accentTexte,
            shadows: _ombre,
          ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            lieu ?? tr.ouEtiezVous,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: texteLieu,
          ),
        ),
        if (lieu != null) ...[
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: c.texteDetail,
            shadows: _ombre,
          ),
        ],
      ],
    );
    final lieuTouchable = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 330),
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: onPresseLieu,
          behavior: HitTestBehavior.opaque,
          child: lieu != null
              ? ligne
              // Le pointillé seul, sans fond : rien ne cache la photo.
              : CustomPaint(
                  painter: TablPointilles(couleur: c.texte, ombre: true),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(9, 5, 12, 5),
                    child: ligne,
                  ),
                ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // La date à droite, sous « Qui peut voir » (2026-12-07) ; le lieu
        // se réduit pour lui laisser sa place.
        LayoutBuilder(
          builder: (context, contraintes) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: lieuTouchable),
              if (dateLisible.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  // Jamais plus de la moitié : le lieu reste lisible.
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: contraintes.maxWidth / 2,
                    ),
                    child: _date(c),
                  ),
                ),
            ],
          ),
        ),
        if (legende != null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: Semantics(
              button: true,
              child: GestureDetector(
                onTap: onPresseLegende,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    legende,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: italique,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
