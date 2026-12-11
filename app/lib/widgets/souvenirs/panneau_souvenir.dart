import 'package:flutter/material.dart';

import '../../theme/apercu_carte.dart';
import '../../theme/tabl_theme.dart';
import '../../theme/tokens.dart';
import '../carte/carte_en_avant.dart';

/// « ☾ SOUVENIR », au-dessus du nom d'un souvenir — ou d'un moment, avec
/// son [icone].
class TablSurtitreSouvenir extends StatelessWidget {
  const TablSurtitreSouvenir({
    super.key,
    required this.texte,
    this.icone = Icons.nightlight_round,
  });

  /// "Souvenir", "Souvenir · d'après vos photos", "Moment · ce soir".
  final String texte;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Row(
      children: [
        Icon(icone, size: 13, color: c.texte),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texte.toUpperCase(),
            overflow: TextOverflow.ellipsis,
            style: c.detail.copyWith(
              fontSize: 11,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w600,
              color: c.texteDoux,
            ),
          ),
        ),
      ],
    );
  }
}

/// Le restaurant d'un souvenir, en grand : son nom (ou la question
/// « Quel restaurant ? » tant qu'il n'est pas choisi), ce qui aide à le
/// reconnaître, et de quoi en changer. Tout se touche.
class TablTitreLieuSouvenir extends StatelessWidget {
  const TablTitreLieuSouvenir({
    super.key,
    required this.nom,
    required this.detail,
    required this.indication,
    required this.action,
    required this.onPresse,
  });

  /// `null` : pas encore choisi, [indication] le remplace.
  final String? nom;

  /// "Végétarien · Liège · à 40 m de la photo".
  final String? detail;
  final String indication;

  /// "Changer", "Choisir".
  final String action;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      label: nom ?? indication,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              nom ?? indication,
              style: c.titreAccueil.copyWith(
                height: 1.1,
                color: nom == null ? c.texteDetail : c.texte,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (detail != null && detail!.isNotEmpty) ...[
                  Flexible(
                    child: Text(
                      detail!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: c.detail,
                    ),
                  ),
                  const SizedBox(width: TablTokens.espaceS),
                ],
                Text(
                  action,
                  style: c.detail.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: c.accentTexte,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Une option d'un souvenir ou d'un moment sur une ligne, son icône dans
/// un rond : le « quand » (« 3 novembre 2023 · Dîner », avec d'où il
/// vient : « D'après vos photos · 20 h 41 »), « Avec qui ? », la
/// boisson… Toute la ligne ouvre de quoi la changer.
class TablLigneOption extends StatelessWidget {
  const TablLigneOption({
    super.key,
    required this.icone,
    required this.texte,
    required this.onPresse,
    this.detail,
    this.vide = false,
    this.fin,
  });

  final IconData icone;
  final String texte;
  final String? detail;

  /// Rien de choisi : [texte] est une invitation (« Quand était-ce ? »).
  final bool vide;

  /// Avant le chevron : les têtes choisies, la photo de la boisson…
  final Widget? fin;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onPresse,
        borderRadius: BorderRadius.circular(TablTokens.arrondiM),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: TablTokens.espaceS + 2),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.pleinBas,
                  border: Border.all(color: c.bord),
                ),
                child: Icon(icone, size: 19, color: c.texte),
              ),
              const SizedBox(width: TablTokens.espaceM - 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      texte,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: c.corps.copyWith(
                        color: vide ? c.texteDetail : c.texte,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (detail != null) Text(detail!, style: c.petit),
                  ],
                ),
              ),
              if (fin != null) ...[
                const SizedBox(width: TablTokens.espaceS),
                fin!,
              ],
              Icon(Icons.chevron_right_rounded, color: c.texteDetail),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quelques mots sur un souvenir, écrits comme ils s'afficheront : en
/// italique, sans cadre.
class TablChampLegende extends StatelessWidget {
  const TablChampLegende({
    super.key,
    required this.controleur,
    required this.indication,
  });

  final TextEditingController controleur;
  final String indication;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final style = c.titreSerif.copyWith(
      fontSize: 19,
      fontStyle: FontStyle.italic,
      fontWeight: FontWeight.w400,
      height: 1.4,
    );
    return TextField(
      // Longueur : ValidationSouvenir.legende refuse l'envoi (erreur affichée).
      controller: controleur,
      minLines: 1,
      maxLines: 4,
      textCapitalization: TextCapitalization.sentences,
      style: style,
      cursorColor: c.accentTexte,
      decoration: TablTheme.champNu(
        indication: indication,
        styleIndication: style.copyWith(color: c.texteIndication),
        marge: const EdgeInsets.symmetric(vertical: 6),
      ),
    );
  }
}

/// Le restaurant touché sur la carte, en carte posée en bas : son nom,
/// ce qui le situe, et le bouton pour le choisir.
class TablCarteChoixLieu extends StatelessWidget {
  const TablCarteChoixLieu({
    super.key,
    required this.nom,
    required this.detail,
    required this.libelleBouton,
    required this.onChoisir,
  });

  final String nom;

  /// "Végétarien · Liège · à 40 m de la photo".
  final String detail;
  final String libelleBouton;
  final VoidCallback onChoisir;

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    // Comme l'adresse en avant de l'Explorer (40a) : la même feuille qui
    // flotte, le même nom, le même bouton d'encre.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: a.fond,
          borderRadius: BorderRadius.circular(TablApercuCarte.arrondi),
          boxShadow: [
            BoxShadow(
              color: a.ombre,
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              nom,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: a.nom,
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(detail, style: a.detail),
            ],
            const SizedBox(height: TablApercuCarte.ecart),
            TablBoutonApercu(
              libelle: libelleBouton,
              onPresse: onChoisir,
              hauteur: TablApercuCarte.boutonGarder,
              fond: a.encre,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(libelleBouton, style: a.ouvrir),
                      const SizedBox(width: 6),
                      Text('›', style: a.ouvrir.copyWith(color: a.or)),
                    ],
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

/// L'épingle fixe au centre d'une carte qu'on déplace dessous : sa pointe
/// marque le centre (placer un restaurant qui n'est pas dans Tabl).
class TablEpingleCentre extends StatelessWidget {
  const TablEpingleCentre({super.key});

  static const double _taille = 44;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return IgnorePointer(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(bottom: _taille),
          child: Icon(
            Icons.place_rounded,
            size: _taille,
            color: c.accentTexte,
            shadows: TablSurPhoto.ombreTexte,
          ),
        ),
      ),
    );
  }
}
