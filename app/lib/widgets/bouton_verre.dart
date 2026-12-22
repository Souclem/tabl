import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Un rond de verre de 44 px : la couche de navigation (le haut d'un écran)
/// ou un geste posé sur une photo. Il suit la charte du contexte : clair sur
/// le fond, sombre sous un `TablNuit` (sur une photo).
class TablBoutonVerre extends StatelessWidget {
  const TablBoutonVerre({
    super.key,
    required this.icone,
    required this.libelle,
    required this.onPresse,
    this.pastille = false,
    this.compte,
    this.enAccent = false,
    this.dessin,
  });

  /// À la place de l'icône : une icône animée ([TablIconeAnimee]),
  /// l'épingle d'une liste.
  final Widget? dessin;

  final IconData icone;

  /// Lu par les lecteurs d'écran et affiché en info-bulle.
  final String libelle;
  final VoidCallback onPresse;

  /// Le point d'accent : quelque chose attend derrière ce bouton.
  final bool pastille;

  /// Combien attendent (« 4 », « 9+ »), dans une pastille d'accent à la
  /// place du point ; `null` : pas de nombre.
  final String? compte;

  /// L'icône en accent : le geste est déjà fait (marque-page gardé).
  final bool enAccent;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      value: compte,
      child: SizedBox.square(
        dimension: TablTokens.tailleRond,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Material(
                  color: c.verreNav,
                  shape: CircleBorder(side: BorderSide(color: c.bordVerre)),
                  child: IconButton(
                    onPressed: onPresse,
                    tooltip: libelle,
                    icon:
                        dessin ??
                        Icon(
                          icone,
                          size: 20,
                          color: enAccent ? c.accentTexte : c.texte,
                        ),
                  ),
                ),
              ),
            ),
            if (compte case final compte?)
              Positioned(
                top: -3,
                right: -3,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 19),
                  height: 19,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.accent,
                    borderRadius: BorderRadius.circular(
                      TablTokens.arrondiBouton,
                    ),
                    border: Border.all(color: c.fond, width: 2),
                  ),
                  child: Text(
                    compte,
                    style: c.libelleOnglet.copyWith(
                      color: c.surAccent,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
              )
            else if (pastille)
              Positioned(
                top: 1,
                right: 1,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: c.accentTexte,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.fond, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
