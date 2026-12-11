import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../boutons.dart';

import '../../l10n/textes.dart';

/// Un bouton sous la cloche.
class ActionCloche {
  const ActionCloche({
    required this.libelle,
    required this.onPresse,
    this.principale = false,
  });

  final String libelle;

  /// `null` : le bouton est grisé (un geste est déjà en cours).
  final VoidCallback? onPresse;

  /// Plein, en accent ; sinon, un simple contour.
  final bool principale;
}

/// La cloche de publication : le mot « À table », un trait d'accent qui se
/// remplit avec l'envoi, le pourcentage, une phrase d'état et deux boutons
/// au plus, l'un sous l'autre (leurs libellés sont longs). Sur le fond de
/// la charte : il n'y a pas de photo derrière.
///
/// Composant pur : tout arrive prêt à l'affichage, les gestes repartent
/// par [ActionCloche.onPresse].
class TablClochePublication extends StatelessWidget {
  const TablClochePublication({
    super.key,
    required this.progression,
    required this.pourcentage,
    required this.mot,
    this.estompe = false,
    this.note,
    this.actions = const [],
  });

  /// La longueur du trait, de 0 à 1.
  final double progression;

  /// « 42 », sans le signe %.
  final String pourcentage;
  final String mot;

  /// Le pourcentage pâlit quand l'envoi est arrêté.
  final bool estompe;

  /// L'état en une phrase (« Le réseau est lent… »), ou rien.
  final String? note;
  final List<ActionCloche> actions;

  static const _tailleCloche = 200.0;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final accent = c.accent;
    // Le geste principal d'abord, en haut.
    final rangees = [
      ...actions.where((a) => a.principale),
      ...actions.where((a) => !a.principale),
    ];
    return ColoredBox(
      color: c.fond,
      child: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 38),
            Semantics(
              label: tr.publicationEnCours,
              value: '$pourcentage %',
              excludeSemantics: true,
              child: Column(
                children: [
                  SizedBox(
                    width: _tailleCloche,
                    height: _tailleCloche,
                    child: CustomPaint(
                      painter: _PeintreCloche(
                        progression: progression.clamp(0.0, 1.0),
                        accent: accent,
                        clair: Color.lerp(accent, c.fondLueur, 0.45)!,
                        fonce: c.accentPresse,
                        plateau: c.bord,
                      ),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      text: pourcentage,
                      children: [
                        TextSpan(
                          text: ' %',
                          style: c.detail.copyWith(
                            color: estompe ? c.texteEteint : c.accentTexte,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                    style: c.lieuPhoto.copyWith(
                      height: 1,
                      color: estompe ? c.texteEteint : c.accentTexte,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: TablTokens.espaceM),
                  Text(mot, style: c.titreAccueil),
                ],
              ),
            ),
            const Spacer(flex: 62),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.espaceXl,
              ),
              child: SizedBox(
                height: 44,
                child: Center(
                  child: note == null
                      ? null
                      : Semantics(
                          liveRegion: true,
                          child: Text(
                            note!,
                            textAlign: TextAlign.center,
                            style: c.detail.copyWith(
                              height: 1.45,
                              color: c.texteDetail,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: TablTokens.espaceM),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TablTokens.margeFeuille,
                0,
                TablTokens.margeFeuille,
                TablTokens.espaceL,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: TablTokens.largeurMaxFormulaire,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < rangees.length; i++) ...[
                      if (i > 0) const SizedBox(height: TablTokens.espaceS),
                      TablBouton(
                        libelle: rangees[i].libelle,
                        secondaire: !rangees[i].principale,
                        onPresse: rangees[i].onPresse,
                      ),
                    ],
                    // La place des boutons reste prise : rien ne saute
                    // quand ils apparaissent.
                    for (var i = rangees.length; i < 2; i++) ...[
                      if (i > 0) const SizedBox(height: TablTokens.espaceS),
                      const SizedBox(height: TablTokens.hauteurBouton),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Le dôme de la cloche posé sur son plateau : le trait d'accent du plateau
/// se remplit de gauche à droite. Dessiné dans un carré de 200, comme la
/// maquette.
class _PeintreCloche extends CustomPainter {
  const _PeintreCloche({
    required this.progression,
    required this.accent,
    required this.clair,
    required this.fonce,
    required this.plateau,
  });

  final double progression;
  final Color accent;

  /// Le haut du dégradé du trait, et la tête lumineuse de la progression.
  final Color clair;
  final Color fonce;

  /// Le plateau vide, sous le trait qui se remplit.
  final Color plateau;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 200);

    final degrade = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [clair, accent, fonce],
    );
    final trait = Paint()
      ..shader = degrade.createShader(const Rect.fromLTWH(44, 67, 112, 66))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dome = Path()
      ..moveTo(58, 118)
      ..cubicTo(58, 92, 77, 74, 100, 74)
      ..cubicTo(123, 74, 142, 92, 142, 118)
      ..close();
    canvas.drawPath(dome, Paint()..color = accent.withValues(alpha: 0.07));
    canvas.drawPath(dome, trait);

    final poignee = Path()
      ..moveTo(94, 74)
      ..cubicTo(94, 69, 97, 67, 100, 67)
      ..cubicTo(103, 67, 106, 69, 106, 74);
    canvas.drawPath(poignee, trait);

    const zone = Rect.fromLTWH(44, 128, 112, 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(zone, const Radius.circular(2.5)),
      Paint()..color = plateau,
    );
    final largeur = zone.width * progression;
    if (largeur > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(zone.left, zone.top, largeur, zone.height),
          const Radius.circular(2.5),
        ),
        Paint()..shader = degrade.createShader(zone),
      );
    }
    final tete = Offset(zone.left + largeur, 130.5);
    canvas.drawCircle(
      tete,
      7,
      Paint()
        ..color = accent.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(tete, 3, Paint()..color = clair);
  }

  @override
  bool shouldRepaint(_PeintreCloche ancien) =>
      ancien.progression != progression ||
      ancien.accent != accent ||
      ancien.plateau != plateau;
}
