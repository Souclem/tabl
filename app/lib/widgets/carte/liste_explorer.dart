import 'package:flutter/material.dart';

import '../../theme/apercu_carte.dart';
import '../../theme/tokens.dart';
import '../colonne.dart';

/// Toute la liste de l'Explorer, à la place de la carte (maquette
/// « Explorer, carte et liste », piste C, 2026-12-22) : les restaurants de
/// la zone regardée, en lignes sur toute la largeur, comme dans une liste
/// ([ligne], une `TablCarteAdresse`) ; au-dessus, le tri ([avant]). La
/// barre du haut reste posée dessus ([margeHaut]) ; en bas, un fondu du
/// papier sous le bouton « Carte » et la barre de navigation
/// ([margeBas]).
///
/// Composant pur : tout arrive prêt à afficher.
class TablListeExplorer extends StatelessWidget {
  const TablListeExplorer({
    super.key,
    required this.margeHaut,
    required this.margeBas,
    required this.nombre,
    required this.ligne,
    this.avant,
    this.vide,
  });

  final double margeHaut;
  final double margeBas;
  final int nombre;
  final Widget Function(int i) ligne;
  final Widget? avant;

  /// Ce qu'on dit quand il n'y a aucune ligne.
  final Widget? vide;

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    final bas =
        margeBas +
        TablApercuCarte.hauteurBoutonVue +
        2 * TablApercuCarte.ecartBoutonVue;
    final avant = this.avant;
    final vide = this.vide;
    return ColoredBox(
      color: a.fond,
      child: Stack(
        children: [
          if (nombre == 0 && vide != null)
            Padding(
              padding: EdgeInsets.only(top: margeHaut, bottom: bas),
              child: Center(child: vide),
            )
          else
            // Sur un iPad, les lignes gardent la largeur d'une colonne ; le
            // papier va d'un bord à l'autre, sur toute la carte.
            TablColonne(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(
                  TablTokens.espaceM,
                  margeHaut,
                  TablTokens.espaceM,
                  bas + TablTokens.espaceS,
                ),
                itemCount: nombre + (avant == null ? 0 : 1),
                itemBuilder: (_, i) {
                  if (avant != null && i == 0) return avant;
                  final rang = avant == null ? i : i - 1;
                  return Padding(
                    padding: EdgeInsets.only(
                      top: rang == 0 ? 0 : TablApercuCarte.ecartLignes,
                    ),
                    child: ligne(rang),
                  );
                },
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: bas + 40,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [a.fond.withValues(alpha: 0), a.fond],
                    stops: const [0, 0.55],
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

/// Le bouton qui flotte au-dessus de la barre de navigation de l'Explorer :
/// « Liste » sur la carte, « Carte » dans la liste (piste C). Toujours au
/// même endroit, pour passer de l'une à l'autre.
///
/// Composant pur.
class TablBoutonVue extends StatelessWidget {
  const TablBoutonVue({
    super.key,
    required this.libelle,
    required this.icone,
    required this.onPresse,
  });

  final String libelle;
  final IconData icone;
  final VoidCallback onPresse;

  /// Son air au-dessus de la barre de navigation, et ses coins.
  static const ecart = TablApercuCarte.ecartBoutonVue;
  static const rayon = TablApercuCarte.hauteurBoutonVue / 2;

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    return Semantics(
      container: true,
      button: true,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: TablApercuCarte.hauteurBoutonVue,
          ),
          padding: const EdgeInsets.fromLTRB(16, 6, 20, 6),
          decoration: BoxDecoration(
            color: a.encre,
            borderRadius: BorderRadius.circular(
              TablApercuCarte.hauteurBoutonVue / 2,
            ),
            boxShadow: a.ombreBouton,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 18, color: a.surEncre),
              const SizedBox(width: TablTokens.espaceS),
              Flexible(child: Text(libelle, style: a.boutonVue)),
            ],
          ),
        ),
      ),
    );
  }
}
