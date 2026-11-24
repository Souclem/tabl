import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Les rubriques d'un profil : une piste teintée où une bulle pleine glisse
/// sous celle qu'on regarde, comme le contrôle segmenté d'iOS. Fait pour
/// rester épinglé en haut pendant qu'on défile (voir
/// [TablDelegueHauteurFixe]) : la bande qui la porte est en verre, le
/// profil défile dessous.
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
    final c = TablCouleurs.of(context);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: TablTokens.flouBandeau,
          sigmaY: TablTokens.flouBandeau,
        ),
        child: Container(
          height: hauteur,
          padding: const EdgeInsets.fromLTRB(
            TablTokens.espaceM,
            6,
            TablTokens.espaceM,
            6,
          ),
          color: c.voileHaut,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.bordFin,
              borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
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
                          color: c.plein,
                          borderRadius: BorderRadius.circular(
                            TablTokens.arrondiBouton,
                          ),
                          border: Border.all(color: c.bord),
                          boxShadow: c.ombreCarte,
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
                                  style: c.pastille.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: i == index ? c.texte : c.texteDetail,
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
/// pastilles qui défilent ; celle choisie prend la couleur du texte.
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
      height: TablTokens.hauteurPastille,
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
                padding: const EdgeInsets.symmetric(horizontal: 13),
                alignment: Alignment.center,
                // Une pastille ; choisie, de la couleur du texte.
                decoration: BoxDecoration(
                  color: choisie ? c.texte : c.bordFin,
                  borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
                  border: Border.all(
                    color: choisie ? c.texte : c.bordFort,
                    width: 0.5,
                  ),
                ),
                child: Text(
                  periodes[i],
                  style: c.pastille.copyWith(
                    color: choisie ? c.surTexte : c.texte,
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
