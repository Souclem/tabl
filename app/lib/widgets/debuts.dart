import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'barre_navigation.dart';
import 'boutons.dart';
import 'guide.dart';

/// Les débuts : ce que montre un écran qui n'a encore rien (un profil sans
/// moment, un Feed ou une carte quand on ne suit encore personne). Trois
/// cartes tombent en éventail, une phrase finit par un mot qui tourne
/// (« Bientôt ici, des… brunchs »), une seule action (ou aucune) ; et, à l'heure d'un
/// repas, une bulle qui montre le « + » de la barre de navigation, juste
/// en dessous.
///
/// Remplit la place qu'on lui donne et garde en bas la hauteur de la barre
/// de navigation, pour que la bulle pointe sur le « + ».
///
/// Composant pur : reçoit ses textes prêts à afficher ([bulle] est `null`
/// hors des heures de repas : c'est l'écran qui le décide).
class TablDebuts extends StatefulWidget {
  const TablDebuts({
    super.key,
    required this.debut,
    required this.mots,
    required this.texte,
    this.libelleAction,
    this.onAction,
    this.bulle,
    this.enDessous,
    this.reserverBarre = true,
    this.cibleCartes,
  }) : assert(mots.length > 0);

  /// Le début de la phrase (« Bientôt ici, des »).
  final String debut;

  /// Les mots qui tournent à la fin de la phrase.
  final List<String> mots;

  /// Ce qui apparaîtra ici, en une phrase.
  final String texte;

  /// L'action principale ; `null` : aucune (la bulle montre déjà le
  /// « + »).
  final String? libelleAction;
  final VoidCallback? onAction;

  /// « À table pour dîner ? Partagez-le avec + » ; `null` : pas de bulle.
  final String? bulle;

  /// Sous l'action (des personnes à suivre…) ; défile avec le reste.
  final Widget? enDessous;

  /// Garde en bas la hauteur de la barre de navigation (un écran plein) ;
  /// `false` dans une page qui défile et la garde déjà.
  final bool reserverBarre;

  /// Les cartes qui tombent, cible des premiers pas sous ce nom ; `null` :
  /// aucune.
  final String? cibleCartes;

  @override
  State<TablDebuts> createState() => _TablDebutsState();
}

class _TablDebutsState extends State<TablDebuts>
    with SingleTickerProviderStateMixin {
  late final AnimationController _chute = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void initState() {
    super.initState();
    _chute.forward();
  }

  @override
  void dispose() {
    _chute.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final bulle = widget.bulle;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.espaceXl,
                vertical: TablTokens.espaceM,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.cibleCartes case final id?)
                    TablCible(
                      id: id,
                      rayon: 22,
                      marge: 14,
                      child: _CartesQuiTombent(chute: _chute),
                    )
                  else
                    _CartesQuiTombent(chute: _chute),
                  const SizedBox(height: TablTokens.espaceL),
                  Text(
                    widget.debut,
                    textAlign: TextAlign.center,
                    style: c.titreEcran,
                  ),
                  _MotQuiTourne(mots: widget.mots),
                  const SizedBox(height: TablTokens.espaceS + 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: Text(
                      widget.texte,
                      textAlign: TextAlign.center,
                      style: c.corps.copyWith(color: c.texteDetail),
                    ),
                  ),
                  if ((widget.libelleAction, widget.onAction) case (
                    final libelle?,
                    final action?,
                  )) ...[
                    const SizedBox(height: TablTokens.espaceL),
                    TablBouton(
                      libelle: libelle,
                      largeur: null,
                      onPresse: action,
                    ),
                  ],
                  if (widget.enDessous case final enDessous?) ...[
                    const SizedBox(height: TablTokens.espaceL),
                    enDessous,
                  ],
                ],
              ),
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: bulle == null
              ? const SizedBox(width: double.infinity)
              : TablBulleVersPlus(key: ValueKey(bulle), texte: bulle),
        ),
        if (widget.reserverBarre)
          SizedBox(height: TablBarreNavigation.hauteurOccupee(context) + 4),
      ],
    );
  }
}

/// Trois cartes qui tombent l'une après l'autre et se posent en éventail.
class _CartesQuiTombent extends StatelessWidget {
  const _CartesQuiTombent({required this.chute});

  final Animation<double> chute;

  static const _cartes = [
    (icone: Icons.local_cafe_outlined, x: -74.0, y: 14.0, angle: -0.24),
    (icone: Icons.wine_bar_outlined, x: 74.0, y: 16.0, angle: 0.2),
    (icone: Icons.restaurant_rounded, x: 0.0, y: 0.0, angle: 0.03),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      width: 280,
      child: AnimatedBuilder(
        animation: chute,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            for (final (i, carte) in _cartes.indexed) _carte(context, carte, i),
          ],
        ),
      ),
    );
  }

  Widget _carte(
    BuildContext context,
    ({IconData icone, double x, double y, double angle}) carte,
    int rang,
  ) {
    final debut = rang * 0.18;
    final t = Curves.easeOutBack.transform(
      ((chute.value - debut) / 0.62).clamp(0.0, 1.0),
    );
    final apparition = ((chute.value - debut) / 0.15).clamp(0.0, 1.0);
    final c = TablCouleurs.of(context);
    return Transform.translate(
      offset: Offset(carte.x, carte.y - 260 * (1 - t)),
      child: Transform.rotate(
        angle: carte.angle * t + (1 - t) * 0.5 * (rang.isEven ? -1 : 1),
        child: Opacity(
          opacity: apparition,
          child: Container(
            width: 88,
            height: 110,
            decoration: BoxDecoration(
              color: c.plein,
              borderRadius: BorderRadius.circular(TablTokens.arrondiM),
              border: Border.all(color: c.bordFin),
              boxShadow: c.ombreCarte,
            ),
            child: Icon(carte.icone, size: 30, color: c.accentTexte),
          ),
        ),
      ),
    );
  }
}

/// Le dernier mot de la phrase, qui change toutes les deux secondes en
/// glissant vers le haut.
class _MotQuiTourne extends StatefulWidget {
  const _MotQuiTourne({required this.mots});

  final List<String> mots;

  @override
  State<_MotQuiTourne> createState() => _MotQuiTourneState();
}

class _MotQuiTourneState extends State<_MotQuiTourne> {
  int _index = 0;
  Timer? _minuterie;

  @override
  void initState() {
    super.initState();
    if (widget.mots.length > 1) {
      _minuterie = Timer.periodic(const Duration(milliseconds: 2200), (_) {
        if (mounted) {
          setState(() => _index = (_index + 1) % widget.mots.length);
        }
      });
    }
  }

  @override
  void dispose() {
    _minuterie?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final mot = widget.mots[_index % widget.mots.length];
    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (enfant, animation) {
          final entre = enfant.key == ValueKey(mot);
          return SlideTransition(
            position: Tween(
              begin: Offset(0, entre ? 0.8 : -0.8),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(opacity: animation, child: enfant),
          );
        },
        child: Text(
          mot,
          key: ValueKey(mot),
          textAlign: TextAlign.center,
          style: c.titreEcran.copyWith(color: c.accentTexte),
        ),
      ),
    );
  }
}

/// Une bulle dont la pointe montre le « + » de la barre, juste en
/// dessous ; elle respire doucement quelques fois pour attirer l'œil, puis
/// se tient tranquille. À poser au centre,
/// juste au-dessus de la barre ([TablBarreNavigation.hauteurOccupee]).
class TablBulleVersPlus extends StatefulWidget {
  const TablBulleVersPlus({super.key, required this.texte});

  final String texte;

  @override
  State<TablBulleVersPlus> createState() => _TablBulleVersPlusState();
}

class _TablBulleVersPlusState extends State<TablBulleVersPlus>
    with SingleTickerProviderStateMixin {
  late final AnimationController _souffle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true, count: 6);

  @override
  void dispose() {
    _souffle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return AnimatedBuilder(
      animation: _souffle,
      builder: (context, enfant) => Transform.translate(
        offset: Offset(0, -4 * Curves.easeInOut.transform(_souffle.value)),
        child: enfant,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 280),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: c.texte,
              borderRadius: BorderRadius.circular(TablTokens.arrondiM),
              boxShadow: c.ombreFlottant,
            ),
            child: Text(
              widget.texte,
              textAlign: TextAlign.center,
              style: c.detail.copyWith(
                color: c.surTexte,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          CustomPaint(
            size: const Size(18, 9),
            painter: _PeintrePointe(c.texte),
          ),
        ],
      ),
    );
  }
}

class _PeintrePointe extends CustomPainter {
  const _PeintrePointe(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final chemin = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2 + 2, size.height - 1.5)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + 0.5,
        size.width / 2 - 2,
        size.height - 1.5,
      )
      ..close();
    canvas.drawPath(chemin, Paint()..color = couleur);
  }

  @override
  bool shouldRepaint(_PeintrePointe ancien) => ancien.couleur != couleur;
}
