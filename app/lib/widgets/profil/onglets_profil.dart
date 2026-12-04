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

/// Les dessins des onglets d'un profil, au trait comme les autres
/// icônes de l'app.
enum TablIconeOnglet {
  /// Une grille : ses moments.
  grille,

  /// Une tête et un @ : les moments où l'on est tagué.
  mention,

  /// Une fourchette et un couteau : ses restaurants.
  couverts,

  /// Un signet : ses listes.
  signet,
}

/// Les rubriques d'un profil sans un mot, comme Instagram (maquette « G »,
/// 2026-12-03) : une icône par rubrique, un trait sous celle qu'on
/// regarde, qui glisse de l'une à l'autre. Le nom de chaque rubrique reste
/// pour les lecteurs d'écran et l'info-bulle. Fait pour rester épinglé en
/// haut pendant qu'on défile ([TablDelegueHauteurFixe]) : la bande est en
/// verre, le profil défile dessous.
class TablOngletsIcones extends StatelessWidget {
  const TablOngletsIcones({
    super.key,
    required this.onglets,
    required this.index,
    required this.onChoisir,
  });

  static const double hauteur = 50;

  final List<({TablIconeOnglet icone, String libelle})> onglets;
  final int index;
  final ValueChanged<int> onChoisir;

  @override
  Widget build(BuildContext context) {
    const duree = Duration(milliseconds: 320);
    final c = TablCouleurs.of(context);
    final nombre = onglets.length;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: TablTokens.flouBandeau,
          sigmaY: TablTokens.flouBandeau,
        ),
        child: Container(
          height: hauteur,
          decoration: BoxDecoration(
            color: c.voileHaut,
            border: Border(bottom: BorderSide(color: c.bordFin)),
          ),
          child: Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < nombre; i++)
                    Expanded(
                      child: Tooltip(
                        message: onglets[i].libelle,
                        child: Semantics(
                          button: true,
                          selected: i == index,
                          label: onglets[i].libelle,
                          excludeSemantics: true,
                          child: GestureDetector(
                            onTap: () => onChoisir(i),
                            behavior: HitTestBehavior.opaque,
                            child: Center(
                              child: TweenAnimationBuilder<Color?>(
                                tween: ColorTween(
                                  end: i == index ? c.texte : c.texteIndication,
                                ),
                                duration: duree,
                                builder: (context, couleur, _) => CustomPaint(
                                  size: const Size.square(25),
                                  painter: _DessinOnglet(
                                    onglets[i].icone,
                                    couleur ?? c.texte,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              AnimatedAlign(
                duration: duree,
                curve: Curves.easeOutCubic,
                alignment: Alignment(
                  nombre == 1 ? 0 : -1 + 2 * index / (nombre - 1),
                  1,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / nombre,
                  child: Container(height: 2, color: c.texte),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une icône d'onglet, dessinée sur une grille de 24, trait de 1,8.
class _DessinOnglet extends CustomPainter {
  const _DessinOnglet(this.icone, this.couleur);

  final TablIconeOnglet icone;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final trait = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (icone) {
      case TablIconeOnglet.grille:
        canvas.drawRRect(
          RRect.fromLTRBR(3, 3, 21, 21, const Radius.circular(2)),
          trait,
        );
        for (final v in [9.0, 15.0]) {
          canvas.drawLine(Offset(3, v), Offset(21, v), trait);
          canvas.drawLine(Offset(v, 3), Offset(v, 21), trait);
        }
      case TablIconeOnglet.mention:
        canvas.drawCircle(const Offset(7.5, 6.5), 3, trait);
        canvas.drawPath(
          Path()
            ..moveTo(1.5, 18.5)
            ..lineTo(1.5, 18)
            ..relativeArcToPoint(
              const Offset(7.6, -5.8),
              radius: const Radius.circular(6),
            ),
          trait,
        );
        canvas.drawCircle(const Offset(16.8, 16.4), 2.1, trait);
        canvas.drawPath(
          Path()
            ..moveTo(18.9, 16.4)
            ..relativeLineTo(0, 1.1)
            ..relativeArcToPoint(
              const Offset(3.2, 0),
              radius: const Radius.circular(1.6),
              clockwise: false,
            )
            ..relativeLineTo(0, -1.1)
            ..relativeArcToPoint(
              const Offset(-2.1, 4.2),
              radius: const Radius.circular(5.3),
              largeArc: true,
              clockwise: false,
            ),
          trait,
        );
      case TablIconeOnglet.couverts:
        canvas.drawPath(
          Path()
            ..moveTo(3, 2)
            ..relativeLineTo(0, 7)
            ..relativeCubicTo(0, 1.1, 0.9, 2, 2, 2)
            ..relativeLineTo(4, 0)
            ..relativeArcToPoint(
              const Offset(2, -2),
              radius: const Radius.circular(2),
              clockwise: false,
            )
            ..lineTo(11, 2)
            ..moveTo(7, 2)
            ..lineTo(7, 22)
            ..moveTo(21, 15)
            ..lineTo(21, 2)
            ..relativeArcToPoint(
              const Offset(-5, 5),
              radius: const Radius.circular(5),
              clockwise: false,
            )
            ..relativeLineTo(0, 6)
            ..relativeCubicTo(0, 1.1, 0.9, 2, 2, 2)
            ..lineTo(21, 15)
            ..lineTo(21, 22),
          trait,
        );
      case TablIconeOnglet.signet:
        canvas.drawPath(
          Path()
            ..moveTo(19, 21)
            ..relativeLineTo(-7, -4)
            ..relativeLineTo(-7, 4)
            ..lineTo(5, 5)
            ..relativeArcToPoint(
              const Offset(2, -2),
              radius: const Radius.circular(2),
            )
            ..relativeLineTo(10, 0)
            ..relativeArcToPoint(
              const Offset(2, 2),
              radius: const Radius.circular(2),
            )
            ..close(),
          trait,
        );
    }
  }

  @override
  bool shouldRepaint(_DessinOnglet ancien) =>
      ancien.icone != icone || ancien.couleur != couleur;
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
