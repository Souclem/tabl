import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

import '../../l10n/textes.dart';
import '../chargement.dart';

/// Le champ pour écrire un commentaire, et le publier. Quand on répond à
/// quelqu'un, une ligne le rappelle au-dessus, avec de quoi y renoncer.
///
/// Composant pur : le texte ([controleur]) et la réponse en cours
/// viennent de l'écran, l'envoi y repart.
class TablSaisieCommentaire extends StatelessWidget {
  const TablSaisieCommentaire({
    super.key,
    required this.controleur,
    required this.onEnvoyer,
    this.focusNode,
    this.enCours = false,
    this.enReponseA,
    this.onAnnulerReponse,
    this.enModification = false,
    this.onAnnulerModification,
  });

  final TextEditingController controleur;
  final FocusNode? focusNode;
  final VoidCallback onEnvoyer;

  /// Le commentaire part : le champ attend.
  final bool enCours;

  /// Le pseudo de celui à qui l'on répond ; `null` : on commente le
  /// moment.
  final String? enReponseA;
  final VoidCallback? onAnnulerReponse;

  /// On réécrit l'un de ses commentaires (son texte est dans le champ) ;
  /// la croix y renonce.
  final bool enModification;
  final VoidCallback? onAnnulerModification;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final destinataire = enReponseA;
    final bandeau = enModification
        ? (
            texte: tr.modifierVotreCommentaire,
            annuler: tr.nePlusModifier,
            onAnnuler: onAnnulerModification,
          )
        : destinataire == null
        ? null
        : (
            texte: tr.enReponseADestinataire(destinataire),
            annuler: tr.nePlusRepondre,
            onAnnuler: onAnnulerReponse,
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bandeau != null)
          Padding(
            padding: const EdgeInsets.only(
              left: TablTokens.espaceM,
              bottom: TablTokens.espaceXs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    bandeau.texte,
                    overflow: TextOverflow.ellipsis,
                    style: c.detail,
                  ),
                ),
                if (bandeau.onAnnuler case final annuler?)
                  IconButton(
                    tooltip: bandeau.annuler,
                    onPressed: annuler,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: c.texteDetail,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
        TextField(
          controller: controleur,
          focusNode: focusNode,
          enabled: !enCours,
          minLines: 1,
          maxLines: 4,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => onEnvoyer(),
          style: c.saisie,
          cursorColor: c.accentTexte,
          decoration: InputDecoration(
            hintText: enModification
                ? tr.votreCommentaire
                : destinataire == null
                ? tr.ajouterUnCommentaire
                : tr.votreReponse,
            hintStyle: c.saisieIndication,
            // La limite est là pour la base ; le compteur, lui, ne
            // ferait que du bruit.
            counterText: '',
            filled: true,
            fillColor: c.pleinBas,
            contentPadding: const EdgeInsets.fromLTRB(
              TablTokens.espaceM,
              14,
              TablTokens.espaceXs,
              14,
            ),
            enabledBorder: _bord(c.trait),
            disabledBorder: _bord(c.trait),
            focusedBorder: _bord(c.accentTexte, epaisseur: 1.5),
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: enCours
                  ? Padding(
                      padding: const EdgeInsets.all(14),
                      child: SizedBox.square(
                        dimension: 18,
                        child: TablChargementLune(),
                      ),
                    )
                  // Rien d'écrit : la flèche s'éteint, il n'y a rien à
                  // publier.
                  : ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controleur,
                      builder: (context, valeur, _) {
                        final vide = valeur.text.trim().isEmpty;
                        return IconButton(
                          tooltip: tr.publierLeCommentaire,
                          onPressed: vide ? null : onEnvoyer,
                          icon: Icon(
                            Icons.arrow_upward_rounded,
                            color: vide ? c.texteEteint : c.accentTexte,
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _bord(Color couleur, {double epaisseur = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        borderSide: BorderSide(color: couleur, width: epaisseur),
      );
}
