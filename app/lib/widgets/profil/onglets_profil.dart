import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../souvenirs/verre_camera.dart';

/// Les rubriques d'un profil : une capsule de verre où une bulle claire
/// glisse sous celle qu'on regarde (charte « verre »). Fait pour rester épinglé en haut pendant qu'on défile
/// (voir [TablDelegueHauteurFixe]).
class TablOngletsTexte extends StatelessWidget {
  const TablOngletsTexte({
    super.key,
    required this.libelles,
    required this.index,
    required this.onChoisir,
  });

  static const double hauteur = 52;

  final List<String> libelles;
  final int index;
  final ValueChanged<int> onChoisir;

  @override
  Widget build(BuildContext context) {
    const duree = Duration(milliseconds: 380);
    const c = TablCouleurs.sombre;
    // Charte « verre » : une barre de verre, et dedans une capsule où une
    // bulle claire glisse sous la rubrique choisie (comme le choix
    // carte / grille de l'Explorer).
    return ClipRect(
      child: BackdropFilter(
        filter: flouVerre,
        child: Container(
          height: hauteur,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          decoration: BoxDecoration(
            color: c.fond.withValues(alpha: teinteVerre + 0.1),
            border: Border(
              bottom: BorderSide(color: c.texte.withValues(alpha: 0.08)),
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.texte.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
              border: Border.all(color: c.texte.withValues(alpha: 0.12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Stack(
                children: [
                  AnimatedAlign(
                    duration: duree,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment(
                      libelles.length == 1
                          ? 0
                          : -1 + 2 * index / (libelles.length - 1),
                      0,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / libelles.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.texte.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(
                            TablTokens.arrondiBouton,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < libelles.length; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: i == index,
                            child: GestureDetector(
                              onTap: () => onChoisir(i),
                              behavior: HitTestBehavior.opaque,
                              child: Center(
                                child: AnimatedDefaultTextStyle(
                                  duration: duree,
                                  style: TablTokens.policeCreation.copyWith(
                                    fontSize: 14.5,
                                    color: i == index
                                        ? c.texte
                                        : c.texte.withValues(alpha: 0.6),
                                  ),
                                  child: Text(libelles[i]),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La période d'un bilan : « Depuis le début », puis chaque année, en
/// pastilles qui défilent ; celle choisie est dorée.
class TablChoixPeriode extends StatelessWidget {
  const TablChoixPeriode({
    super.key,
    required this.periodes,
    required this.index,
    required this.onChoisir,
  });

  final List<String> periodes;
  final int index;
  final ValueChanged<int> onChoisir;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: periodes.length,
        separatorBuilder: (_, _) => const SizedBox(width: TablTokens.espaceS),
        itemBuilder: (context, i) {
          final choisie = i == index;
          return Semantics(
            button: true,
            selected: choisie,
            child: GestureDetector(
              onTap: () => onChoisir(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                // Charte « verre » : une pastille de verre, dorée une fois
                // choisie.
                decoration: BoxDecoration(
                  color: choisie ? c.primaire : c.texte.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
                  border: Border.all(
                    color: choisie
                        ? c.primaire
                        : c.texte.withValues(alpha: 0.12),
                  ),
                ),
                child: Text(
                  periodes[i],
                  style: c.corps.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: choisie ? c.texteSurPrimaire : c.texte,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Un en-tête épinglé de hauteur fixe pour une `SliverPersistentHeader`.
class TablDelegueHauteurFixe extends SliverPersistentHeaderDelegate {
  const TablDelegueHauteurFixe({required this.hauteur, required this.child});

  final double hauteur;
  final Widget child;

  @override
  double get minExtent => hauteur;

  @override
  double get maxExtent => hauteur;

  @override
  Widget build(BuildContext context, double decalage, bool chevauche) =>
      SizedBox.expand(child: child);

  @override
  bool shouldRebuild(TablDelegueHauteurFixe ancien) =>
      ancien.hauteur != hauteur || ancien.child != child;
}
