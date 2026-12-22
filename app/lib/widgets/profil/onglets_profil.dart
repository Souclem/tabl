import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// Les dessins des onglets d'un profil (2026-12-07) : au trait quand on
/// ne les regarde pas ; pleins, couleurs inversées (ce qui était foncé
/// devient clair, ce qui était clair devient foncé), sur celui qu'on
/// regarde.
enum TablIconeOnglet {
  /// Neuf carrés : ses moments.
  grille,

  /// Une tête et un @ : les moments où l'on est tagué.
  mention,

  /// Une fourchette et un couteau : ses restaurants.
  couverts,

  /// Deux listes l'une sur l'autre : ses listes, des collections.
  collections,
}

/// Les rubriques d'un profil sans un mot, comme Instagram (maquette « G »,
/// 2026-12-03) : une icône par rubrique, un trait sous celle qu'on
/// regarde. On glisse le doigt le long de la bande comme sur la barre de
/// navigation (2026-12-07), sans bulle : le trait suit le doigt, l'icône
/// dessous se remplit, et elle est choisie au lâcher ; un toucher reste un
/// toucher. Le nom de chaque rubrique reste pour les lecteurs d'écran et
/// l'info-bulle. Fait pour rester épinglé en haut pendant qu'on défile
/// ([TablDelegueHauteurFixe]) : la bande garde le blanc mat du profil
/// (2026-12-07 ; en verre, elle prenait la couleur des photos qui
/// passaient dessous). Seule la période de l'album est sur un voile.
class TablOngletsIcones extends StatefulWidget {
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
  State<TablOngletsIcones> createState() => _TablOngletsIconesState();
}

class _TablOngletsIconesState extends State<TablOngletsIcones> {
  static const _duree = Duration(milliseconds: 320);

  /// Le trait fait cette part de la largeur d'un onglet.
  static const _partTrait = 0.72;

  /// Où est le doigt qui glisse le long de la bande ; `null` : il n'y
  /// est pas.
  double? _doigt;
  int? _survole;
  double _largeur = 0;

  int _ongletSous(double x) => (x / _largeur * widget.onglets.length)
      .floor()
      .clamp(0, widget.onglets.length - 1);

  void _glisser(Offset local) {
    if (_largeur <= 0) return;
    final x = local.dx.clamp(0.0, _largeur);
    final sous = _ongletSous(x);
    if (sous != _survole) HapticFeedback.selectionClick();
    setState(() {
      _doigt = x;
      _survole = sous;
    });
  }

  void _lacher() {
    final choisi = _survole;
    setState(() {
      _doigt = null;
      _survole = null;
    });
    if (choisi != null && choisi != widget.index) widget.onChoisir(choisi);
  }

  void _annuler() => setState(() {
    _doigt = null;
    _survole = null;
  });

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final nombre = widget.onglets.length;
    final regarde = _survole ?? widget.index;
    return ClipRect(
      child: Container(
        height: TablOngletsIcones.hauteur,
        decoration: BoxDecoration(
          color: c.fond,
          border: Border(bottom: BorderSide(color: c.bordFin)),
        ),
        child: LayoutBuilder(
          builder: (context, contraintes) {
            _largeur = contraintes.maxWidth;
            final colonne = _largeur / nombre;
            final trait = colonne * _partTrait;
            final doigt = _doigt;
            final centre = doigt == null
                ? (widget.index + 0.5) * colonne
                : doigt.clamp(colonne / 2, _largeur - colonne / 2);
            return RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: {
                HorizontalDragGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      HorizontalDragGestureRecognizer
                    >(
                      HorizontalDragGestureRecognizer.new,
                      (r) => r
                        ..onStart = ((d) => _glisser(d.localPosition))
                        ..onUpdate = ((d) => _glisser(d.localPosition))
                        ..onEnd = ((_) => _lacher())
                        ..onCancel = _annuler,
                    ),
              },
              child: Stack(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < nombre; i++)
                        Expanded(
                          child: Tooltip(
                            message: widget.onglets[i].libelle,
                            child: Semantics(
                              button: true,
                              selected: i == widget.index,
                              label: widget.onglets[i].libelle,
                              excludeSemantics: true,
                              child: GestureDetector(
                                onTap: () => widget.onChoisir(i),
                                behavior: HitTestBehavior.opaque,
                                child: Center(
                                  child: _IconeOnglet(
                                    icone: widget.onglets[i].icone,
                                    choisi: i == regarde,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // Sous le doigt, le trait le suit sans délai ; lâché,
                  // il se pose sous l'onglet choisi.
                  AnimatedPositioned(
                    duration: doigt == null ? _duree : Duration.zero,
                    curve: Curves.easeOutCubic,
                    left: centre - trait / 2,
                    width: trait,
                    bottom: 0,
                    height: 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.texte,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Une icône d'onglet, qui passe du trait au plein en fondu.
class _IconeOnglet extends StatelessWidget {
  const _IconeOnglet({required this.icone, required this.choisi});

  final TablIconeOnglet icone;
  final bool choisi;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: choisi ? 1 : 0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (context, plein, _) => CustomPaint(
        size: const Size.square(24),
        painter: _DessinOnglet(
          icone,
          plein: plein,
          trait: c.texteDetail,
          encre: c.texte,
        ),
      ),
    );
  }
}

/// Une icône d'onglet sur une grille de 24 : au trait (couleur [trait]),
/// pleine (couleur [encre], ses détails évidés : on voit le fond au
/// travers), ou entre les deux pendant le fondu ([plein], de 0 à 1).
class _DessinOnglet extends CustomPainter {
  const _DessinOnglet(
    this.icone, {
    required this.plein,
    required this.trait,
    required this.encre,
  });

  final TablIconeOnglet icone;
  final double plein;
  final Color trait;
  final Color encre;

  static const _epaisseur = 1.6;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    const cadre = Rect.fromLTWH(-2, -2, 28, 28);
    if (plein < 1) {
      canvas.saveLayer(
        cadre,
        Paint()..color = Color.fromRGBO(0, 0, 0, 1 - plein),
      );
      _dessiner(canvas, rempli: false, couleur: trait);
      canvas.restore();
    }
    if (plein > 0) {
      canvas.saveLayer(cadre, Paint()..color = Color.fromRGBO(0, 0, 0, plein));
      _dessiner(canvas, rempli: true, couleur: encre);
      canvas.restore();
    }
  }

  void _dessiner(
    Canvas canvas, {
    required bool rempli,
    required Color couleur,
  }) {
    final contour = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = _epaisseur
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fond = Paint()..color = couleur;
    final forme = rempli ? fond : contour;
    // Ce qui évide : on voit le fond de la bande au travers.
    final vide = Paint()..blendMode = BlendMode.clear;
    final videTrait = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = _epaisseur
      ..strokeCap = StrokeCap.round;
    switch (icone) {
      case TablIconeOnglet.grille:
        // Au trait, neuf cases qui se touchent presque ; pleines, plus
        // petites et plus espacées.
        final (largeur, hauteur, ecartX, ecartY, rayon) = rempli
            ? (4.1, 5.2, 1.85, 1.42, 0.9)
            : (5.38, 6.42, 0.38, 0.38, 1.4);
        const traitGrille = 1.45;
        final x0 = 12 - (3 * largeur + 2 * ecartX) / 2;
        final y0 = 12 - (3 * hauteur + 2 * ecartY) / 2;
        for (var ligne = 0; ligne < 3; ligne++) {
          for (var colonne = 0; colonne < 3; colonne++) {
            final cas = Rect.fromLTWH(
              x0 + colonne * (largeur + ecartX),
              y0 + ligne * (hauteur + ecartY),
              largeur,
              hauteur,
            );
            canvas.drawRRect(
              rempli
                  ? RRect.fromRectAndRadius(cas, Radius.circular(rayon))
                  : RRect.fromRectAndRadius(
                      cas.deflate(traitGrille / 2),
                      Radius.circular(rayon - traitGrille / 2),
                    ),
              rempli ? fond : (contour..strokeWidth = traitGrille),
            );
          }
        }
      case TablIconeOnglet.mention:
        const tete = Offset(8.42, 6.38);
        canvas.drawCircle(tete, rempli ? 4.08 : 3.15, forme);
        final buste = RRect.fromLTRBAndCorners(
          1.23,
          11.62,
          15.6,
          21.7,
          topLeft: const Radius.elliptical(7.18, 5.4),
          topRight: const Radius.elliptical(7.18, 5.4),
          bottomLeft: const Radius.circular(1.15),
          bottomRight: const Radius.circular(1.15),
        );
        canvas.drawRRect(rempli ? buste : buste.deflate(_epaisseur / 2), forme);
        // Le @ se détache du buste par un anneau vide ; plein, ses traits
        // s'épaississent.
        const a = Offset(17.58, 16.12);
        canvas.drawCircle(a, rempli ? 5.75 : 6.0, vide);
        canvas.drawPath(
          _arobase(
            a,
            exterieur: rempli ? 4.38 : 4.56,
            interieur: rempli ? 1.75 : 1.7,
          ),
          contour
            ..color = rempli ? encre : trait
            ..strokeWidth = rempli ? 1.75 : 1.35,
        );
      case TablIconeOnglet.couverts:
        // La fourchette et le couteau : au trait, leur contour ; pleins,
        // la fourchette garde ses fentes.
        const traitCouverts = 1.4;
        const haut = 2.75;
        final fourchette = Path()
          ..moveTo(4.62, haut)
          ..lineTo(4.62, 6.8)
          ..cubicTo(4.62, 8.9, 7.55, 8.6, 7.55, 10.6)
          ..lineTo(7.55, 20.35)
          ..arcToPoint(
            const Offset(9.35, 20.35),
            radius: const Radius.circular(0.9),
            clockwise: false,
          )
          ..lineTo(9.35, 10.6)
          ..cubicTo(9.35, 8.6, 12.29, 8.9, 12.29, 6.8)
          ..lineTo(12.29, haut);
        final couteau = Path()
          ..moveTo(19.3, haut)
          ..lineTo(19.3, 20.2)
          ..arcToPoint(
            const Offset(17.1, 20.2),
            radius: const Radius.circular(1.1),
          )
          ..lineTo(17.1, 13.4)
          ..lineTo(15.3, 12.2)
          ..cubicTo(14.9, 7.6, 16.2, 3.6, 19.3, haut)
          ..close();
        final traitDe = contour..strokeWidth = traitCouverts;
        const dents = [4.62, 7.22, 9.75, 12.29];
        if (rempli) {
          canvas.drawPath(fourchette..close(), fond);
          canvas.drawPath(fourchette, traitDe);
          for (final x in dents) {
            canvas.drawLine(Offset(x, haut), Offset(x, 7.3), traitDe);
          }
          // Les fentes entre les dents, arrondies au fond.
          for (var i = 0; i < 3; i++) {
            final x = (dents[i] + dents[i + 1]) / 2;
            canvas.drawLine(
              Offset(x, 0),
              Offset(x, 7.25),
              videTrait..strokeWidth = dents[i + 1] - dents[i] - traitCouverts,
            );
          }
          canvas.drawPath(couteau, fond);
          canvas.drawPath(couteau, traitDe);
        } else {
          canvas.drawPath(fourchette, traitDe);
          for (final x in [dents[1], dents[2]]) {
            canvas.drawLine(Offset(x, haut), Offset(x, 7.5), traitDe);
          }
          canvas.drawPath(couteau, traitDe);
        }
      case TablIconeOnglet.collections:
        final derriere = RRect.fromLTRBR(
          7.5,
          2.5,
          21.5,
          16.5,
          const Radius.circular(2.6),
        );
        final devant = RRect.fromLTRBR(
          2.5,
          7.5,
          16.5,
          21.5,
          const Radius.circular(2.6),
        );
        canvas.drawRRect(
          rempli ? derriere : derriere.deflate(_epaisseur / 2),
          forme,
        );
        // Un espace vide entre les deux.
        canvas.drawRRect(devant.inflate(1.6), vide);
        canvas.drawRRect(
          rempli ? devant : devant.deflate(_epaisseur / 2),
          forme,
        );
        final lignes = rempli ? videTrait : contour;
        for (final y in [11.6, 14.5, 17.4]) {
          canvas.drawLine(Offset(5.8, y), Offset(13.2, y), lignes);
        }
    }
  }

  /// Un @ autour de [a] : la boucle intérieure, sa hampe qui remonte
  /// dans l'anneau, et l'anneau qui finit en bas à droite.
  static Path _arobase(
    Offset a, {
    required double exterieur,
    required double interieur,
  }) {
    final crochet = (exterieur - interieur) / 2;
    return Path()
      ..addOval(Rect.fromCircle(center: a, radius: interieur))
      ..moveTo(a.dx + interieur, a.dy - interieur - 0.2)
      ..lineTo(a.dx + interieur, a.dy + 0.9)
      ..relativeArcToPoint(
        Offset(2 * crochet, 0),
        radius: Radius.circular(crochet),
        clockwise: false,
      )
      ..lineTo(a.dx + exterieur, a.dy)
      ..arcToPoint(
        Offset(a.dx + exterieur * 0.34, a.dy + exterieur * 0.94),
        radius: Radius.circular(exterieur),
        largeArc: true,
        clockwise: false,
      );
  }

  @override
  bool shouldRepaint(_DessinOnglet ancien) =>
      ancien.icone != icone ||
      ancien.plein != plein ||
      ancien.trait != trait ||
      ancien.encre != encre;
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
