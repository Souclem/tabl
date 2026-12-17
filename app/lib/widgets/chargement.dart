import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/etiquette.dart';
import '../theme/tokens.dart';
import 'apparition.dart';
import 'publication.dart';

import '../l10n/textes.dart';

// Ce qui se voit pendant un chargement qui tarde, d'après la maquette de
// l'étiquette (2026-12-07) : jamais une roue ni un écran vide. Des formes
// grises à la place exacte de ce qui arrive, traversées d'un reflet ;
// puis ce qui arrive monte en fondu.

/// Un reflet lumineux qui traverse [child] en diagonale, toutes les
/// 1,5 s ; [decalage] le fait partir un peu après celui d'à côté. Sans
/// animations (réglage du téléphone) : une pulsation douce, sans reflet.
class TablReflet extends StatefulWidget {
  const TablReflet({
    super.key,
    required this.child,
    this.decalage = Duration.zero,
    this.eclat = 0.55,
    this.arrondi = BorderRadius.zero,
  });

  final Widget child;
  final Duration decalage;

  /// L'opacité du reflet en son milieu.
  final double eclat;
  final BorderRadius arrondi;

  static const periode = Duration(milliseconds: 1500);

  @override
  State<TablReflet> createState() => _TablRefletState();
}

class _TablRefletState extends State<TablReflet>
    with SingleTickerProviderStateMixin {
  late final _temps = AnimationController(
    vsync: this,
    duration: TablReflet.periode,
  );
  bool? _sansMouvement;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sansMouvement = MediaQuery.disableAnimationsOf(context);
    if (sansMouvement == _sansMouvement) return;
    _sansMouvement = sansMouvement;
    if (sansMouvement) {
      // Une pulsation : 1,6 s aller-retour.
      _temps
        ..duration = const Duration(milliseconds: 800)
        ..repeat(reverse: true);
    } else {
      _temps
        ..duration = TablReflet.periode
        ..repeat();
    }
  }

  @override
  void dispose() {
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_sansMouvement ?? false) {
      return FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0.6).animate(_temps),
        child: widget.child,
      );
    }
    return ClipRRect(
      borderRadius: widget.arrondi,
      child: CustomPaint(
        foregroundPainter: _PeintreReflet(
          temps: _temps,
          couleur: TablCouleurs.of(context).plein,
          eclat: widget.eclat,
          phase:
              widget.decalage.inMilliseconds /
              TablReflet.periode.inMilliseconds,
        ),
        child: widget.child,
      ),
    );
  }
}

class _PeintreReflet extends CustomPainter {
  _PeintreReflet({
    required this.temps,
    required this.couleur,
    required this.eclat,
    required this.phase,
  }) : super(repaint: temps);

  final Animation<double> temps;
  final Color couleur;
  final double eclat;
  final double phase;

  static const _courbe = Cubic(0.4, 0, 0.2, 1);

  @override
  void paint(Canvas canvas, Size size) {
    final t = _courbe.transform((temps.value - phase) % 1);
    // Une bande 2,5 fois plus large que le bloc, qui passe de la gauche
    // (hors du bloc) à la droite (hors du bloc).
    final position = 1.3 - 1.6 * t;
    final bande = Rect.fromLTWH(
      -1.5 * size.width * position,
      0,
      2.5 * size.width,
      size.height,
    );
    final clair = couleur.withValues(alpha: eclat);
    final demi = couleur.withValues(alpha: eclat * 0.67);
    final rien = couleur.withValues(alpha: 0);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          colors: [rien, demi, clair, demi, rien],
          stops: const [0.3, 0.46, 0.5, 0.54, 0.7],
          transform: const GradientRotation(15 * math.pi / 180),
        ).createShader(bande),
    );
  }

  @override
  bool shouldRepaint(_PeintreReflet avant) =>
      avant.couleur != couleur || avant.eclat != eclat || avant.phase != phase;
}

/// Sous la photo d'une publication qui n'est pas encore arrivée : le
/// papier, un peu plus sombre, et le reflet. Ses couleurs sont celles de
/// l'écran, pas celles de la nuit posée sur la photo : [couleurs] vient de
/// l'écran.
class TablAttentePhoto extends StatelessWidget {
  const TablAttentePhoto({super.key, required this.couleurs});

  final TablCouleurs couleurs;

  @override
  Widget build(BuildContext context) =>
      TablReflet(eclat: 0.42, child: ColoredBox(color: _Gris.photo(couleurs)));
}

/// Le Fil avant sa première liste : deux publications grises, à la forme
/// exacte des vraies (la photo et ses pastilles, l'étiquette et ses
/// lignes). Elles n'apparaissent qu'au-delà d'un court instant : une liste
/// qui arrive vite ne les montre jamais.
class TablSqueletteFil extends StatelessWidget {
  const TablSqueletteFil({super.key});

  /// Avant ce délai, rien : le Fil gardé sur le téléphone arrive d'abord.
  static const delai = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr.chargementDuFil,
    child: TablApparition(
      retard: delai,
      duree: const Duration(milliseconds: 200),
      montee: 0,
      child: const Column(
        children: [
          _SquelettePublication(rang: 0),
          _SquelettePublication(rang: 1),
        ],
      ),
    ),
  );
}

/// Les gris des squelettes, tirés du papier et de l'encre de l'écran.
abstract final class _Gris {
  static Color photo(TablCouleurs c) =>
      Color.alphaBlend(c.texte.withValues(alpha: 0.06), c.fond);
  static Color photoBas(TablCouleurs c) =>
      Color.alphaBlend(c.texte.withValues(alpha: 0.11), c.fond);
  static Color surPhoto(TablCouleurs c) => c.plein.withValues(alpha: 0.55);
  static Color ligne(TablCouleurs c) => c.texte.withValues(alpha: 0.07);
}

class _SquelettePublication extends StatelessWidget {
  const _SquelettePublication({required this.rang});

  /// La deuxième a son reflet un peu après la première.
  final int rang;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final decalage = Duration(milliseconds: 250 * rang);
    return Padding(
      padding: const EdgeInsets.only(bottom: TablTokens.espaceL),
      child: LayoutBuilder(
        builder: (context, contraintes) {
          final photo = TablPublication.taillePhoto(contraintes.maxWidth);
          // Rangées comme une publication : l'étiquette remonte sur la
          // photo.
          return Stack(
            children: [
              Positioned(
                top: 0,
                left: TablPublication.margePhoto,
                right: TablPublication.margePhoto,
                height: photo.height,
                child: TablReflet(
                  decalage: decalage,
                  arrondi: BorderRadius.circular(TablPublication.arrondiPhoto),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    alignment: Alignment.topCenter,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_Gris.photo(c), _Gris.photoBas(c)],
                      ),
                    ),
                    child: Row(
                      children: [
                        _Rond(36, _Gris.surPhoto(c)),
                        const SizedBox(width: 8),
                        _Barre(
                          largeur: 84,
                          hauteur: 12,
                          couleur: _Gris.surPhoto(c),
                        ),
                        const Spacer(),
                        _Barre(
                          largeur: 88,
                          hauteur: 30,
                          couleur: _Gris.surPhoto(c),
                        ),
                        const SizedBox(width: 8),
                        _Rond(34, _Gris.surPhoto(c)),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  TablPublication.margePhoto + TablEtiquette.retrait,
                  photo.height - TablEtiquette.chevauchement,
                  TablPublication.margePhoto + TablEtiquette.retrait,
                  0,
                ),
                child: _SqueletteEtiquette(
                  decalage: decalage + const Duration(milliseconds: 120),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SqueletteEtiquette extends StatelessWidget {
  const _SqueletteEtiquette({required this.decalage});

  final Duration decalage;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final ligne = _Gris.ligne(c);
    final arrondi = BorderRadius.circular(TablEtiquette.rayon);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: arrondi,
        boxShadow: TablEtiquette.ombre(c),
      ),
      child: TablReflet(
        decalage: decalage,
        arrondi: arrondi,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          decoration: BoxDecoration(
            color: c.plein.withValues(alpha: 0.86),
            borderRadius: arrondi,
            border: Border.all(color: c.bordFin, width: TablEtiquette.filet),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 4),
              Center(child: _Barre(part: 0.46, hauteur: 12, couleur: ligne)),
              const SizedBox(height: 7),
              Center(child: _Barre(part: 0.22, hauteur: 9, couleur: ligne)),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Divider(
                  height: TablEtiquette.filet,
                  thickness: TablEtiquette.filet,
                  color: c.bordFin,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    _Barre(
                      largeur: 92,
                      hauteur: 32,
                      couleur: TablEtiquette.capsule(c),
                    ),
                    const Spacer(),
                    _Barre(largeur: 28, hauteur: 14, couleur: ligne),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              for (final part in const [0.92, 0.64, 0.76])
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _Barre(part: part, hauteur: 11, couleur: ligne),
                  ),
                ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }
}

/// La feuille des commentaires avant leur arrivée : quatre lignes, une
/// tête ronde et deux traits chacune.
class TablSqueletteCommentaires extends StatelessWidget {
  const TablSqueletteCommentaires({super.key});

  static const _lignes = [
    (0.30, 0.80),
    (0.24, 0.62),
    (0.34, 0.70),
    (0.26, 0.48),
  ];

  @override
  Widget build(BuildContext context) {
    final couleur = TablCouleurs.of(context).texte.withValues(alpha: 0.08);
    return Semantics(
      label: tr.chargementDesCommentaires,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (nom, texte) in _lignes)
            TablReflet(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 4,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Rond(32, couleur),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 5),
                          _Barre(part: nom, hauteur: 10, couleur: couleur),
                          const SizedBox(height: 5),
                          _Barre(part: texte, hauteur: 11, couleur: couleur),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Rond extends StatelessWidget {
  const _Rond(this.taille, this.couleur);

  final double taille;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Container(
    width: taille,
    height: taille,
    decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
  );
}

/// Un trait arrondi : [largeur] en points, ou [part] de la place.
class _Barre extends StatelessWidget {
  const _Barre({
    this.largeur,
    this.part,
    required this.hauteur,
    required this.couleur,
  });

  final double? largeur;
  final double? part;
  final double hauteur;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    final trait = Container(
      width: largeur,
      height: hauteur,
      decoration: BoxDecoration(
        color: couleur,
        borderRadius: BorderRadius.circular(hauteur / 2),
      ),
    );
    final part = this.part;
    return part == null
        ? trait
        : FractionallySizedBox(widthFactor: part, child: trait);
  }
}

/// Ce qui attend quand une forme grise n'a pas de place (un bouton, une
/// feuille qui s'ouvre, une liste qui arrive) : une petite lune qui passe
/// par ses phases, à l'encre — l'éclipse de l'interrupteur des Réglages,
/// en boucle (2026-12-17). Jamais une roue. Sans animations (réglage du
/// téléphone) : la lune pleine.
class TablChargementLune extends StatefulWidget {
  const TablChargementLune({super.key, this.taille = 28, this.couleur});

  /// Sous des contraintes serrées (un bouton), elle prend leur taille.
  final double taille;

  /// `null` : l'encre (`texte`).
  final Color? couleur;

  static const periode = Duration(milliseconds: 1600);

  @override
  State<TablChargementLune> createState() => _TablChargementLuneState();
}

class _TablChargementLuneState extends State<TablChargementLune>
    with TickerProviderStateMixin {
  late final _phase = AnimationController(
    vsync: this,
    duration: TablChargementLune.periode,
  );

  /// Rien pendant 150 ms, puis elle arrive en fondu : un chargement rapide
  /// ne la fait pas clignoter (comme les formes grises du Fil).
  late final _apparition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 330),
  );
  late final _opacite = CurvedAnimation(
    parent: _apparition,
    curve: const Interval(0.45, 1, curve: Curves.easeOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      // La lune pleine (à 0, l'ombre est loin).
      _phase
        ..stop()
        ..value = 0;
      _apparition.value = 1;
    } else {
      if (!_phase.isAnimating) _phase.repeat();
      if (_apparition.isDismissed) _apparition.forward();
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    _apparition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final couleur = widget.couleur ?? TablCouleurs.of(context).texte;
    return Semantics(
      label: tr.chargement,
      child: SizedBox.square(
        dimension: widget.taille,
        child: FadeTransition(
          opacity: _opacite,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _phase,
              builder: (context, _) =>
                  CustomPaint(painter: _PeintreLune(_phase.value, couleur)),
            ),
          ),
        ),
      ),
    );
  }
}

/// La lune à la phase [phase] (0 → 1 : nouvelle, croissante, pleine,
/// décroissante) ; son contour léger reste, pour qu'on la voie toujours.
class _PeintreLune extends CustomPainter {
  _PeintreLune(this.phase, this.couleur);

  final double phase;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size taille) {
    final r = taille.shortestSide / 2 * 0.78;
    final centre = taille.center(Offset.zero);
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, r * 0.12)
        ..color = couleur.withValues(alpha: couleur.a * 0.22),
    );
    // L'ombre passe devant, de gauche à droite : la lune croît, est
    // pleine quand l'ombre est loin, puis décroît.
    final dx = (phase * 2 - 1) * r * 2.3;
    canvas.saveLayer(Rect.fromCircle(center: centre, radius: r * 1.2), Paint());
    canvas.drawCircle(centre, r, Paint()..color = couleur);
    canvas.drawCircle(
      centre + Offset(-dx, -r * 0.08 * math.sin(phase * math.pi)),
      r * 1.02,
      Paint()..blendMode = BlendMode.dstOut,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PeintreLune ancien) =>
      ancien.phase != phase || ancien.couleur != couleur;
}

/// Tirer pour rafraîchir, sans roue (2026-12-17) : à mesure qu'on tire,
/// une lune se remplit en haut de la liste ; assez tirée, elle est
/// pleine ; lâchée, elle passe par ses phases le temps de [onRefresh].
/// [decalage] : le haut de la liste (sous une barre de verre).
class TablRafraichir extends StatefulWidget {
  const TablRafraichir({
    super.key,
    required this.onRefresh,
    required this.child,
    this.decalage = 0,
  });

  final RefreshCallback onRefresh;
  final Widget child;
  final double decalage;

  /// Tirée de tant, la lune est pleine : lâcher rafraîchit.
  static const seuil = 90.0;

  @override
  State<TablRafraichir> createState() => _TablRafraichirState();
}

class _TablRafraichirState extends State<TablRafraichir> {
  RefreshIndicatorStatus? _etat;

  /// De combien la liste est tirée au-delà de son haut.
  double _tire = 0;

  bool _suivre(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    var tire = _tire;
    if (n is OverscrollNotification && n.overscroll < 0) {
      // Android : la liste ne dépasse pas, on compte ce qui force.
      tire += -n.overscroll;
    } else if (n is ScrollUpdateNotification) {
      final depasse = n.metrics.minScrollExtent - n.metrics.pixels;
      // iPhone : la liste dépasse son haut et rebondit.
      tire = depasse > 0 ? depasse : (n.dragDetails == null ? tire : 0);
    } else if (n is ScrollEndNotification) {
      tire = 0;
    }
    if (tire != _tire) setState(() => _tire = tire);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final etat = _etat;
    final couleur = TablCouleurs.of(context).texte;
    final enCours =
        etat == RefreshIndicatorStatus.snap ||
        etat == RefreshIndicatorStatus.refresh;
    final visible =
        enCours ||
        etat == RefreshIndicatorStatus.drag ||
        etat == RefreshIndicatorStatus.armed;
    final plein = (_tire / TablRafraichir.seuil).clamp(0.0, 1.0);
    return Stack(
      children: [
        RefreshIndicator.noSpinner(
          onRefresh: widget.onRefresh,
          onStatusChange: (etat) => setState(() {
            _etat = etat;
            if (etat == null ||
                etat == RefreshIndicatorStatus.done ||
                etat == RefreshIndicatorStatus.canceled) {
              _tire = 0;
            }
          }),
          child: NotificationListener<ScrollNotification>(
            onNotification: _suivre,
            child: widget.child,
          ),
        ),
        Positioned(
          top: widget.decalage + TablTokens.espaceS,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: visible ? 1 : 0,
              duration: TablTokens.dureeCourte,
              child: Center(
                child: enCours
                    ? const TablChargementLune(taille: 30)
                    // Elle se remplit à mesure qu'on tire : nouvelle (0,5)
                    // à pleine (0).
                    : SizedBox.square(
                        dimension: 30,
                        child: CustomPaint(
                          painter: _PeintreLune(0.5 * (1 - plein), couleur),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
