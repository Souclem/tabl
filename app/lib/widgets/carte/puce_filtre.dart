import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Une pastille de la rangée de filtres de la carte. [avecChoix] ajoute
/// une petite flèche : la pastille ouvre un choix (une personne, une
/// Table...) au lieu de simplement s'activer.
class TablPuceFiltre extends StatelessWidget {
  const TablPuceFiltre({
    super.key,
    required this.libelle,
    required this.actif,
    required this.onPresse,
    this.avecChoix = false,
  });

  final String libelle;
  final bool actif;
  final bool avecChoix;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    // Une pastille ; choisie, de la couleur du texte (la règle du choisi).
    final couleur = actif ? c.surTexte : c.texte;
    return Material(
      color: actif ? c.texte : c.bordFin,
      shape: StadiumBorder(
        side: BorderSide(color: actif ? c.texte : c.bordFort, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPresse,
        child: Container(
          height: TablTokens.hauteurPastille,
          alignment: Alignment.center,
          padding: EdgeInsets.only(left: 13, right: avecChoix ? 8 : 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                libelle,
                style: c.pastille.copyWith(
                  color: couleur,
                  fontWeight: actif ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              if (avecChoix)
                Icon(Icons.expand_more_rounded, size: 16, color: couleur),
            ],
          ),
        ),
      ),
    );
  }
}
