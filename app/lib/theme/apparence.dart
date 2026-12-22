import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../services/apparence/apparence.dart';
import 'interrupteur_apparence.dart';
import 'tabl_theme.dart';
import 'tokens.dart';

/// L'apparence choisie, pour tout l'arbre : le jour (la charte,
/// [TablCharte]), la nuit, ou comme le téléphone (voir `TablTheme.mode`).
class TablApparence extends InheritedNotifier<ValueNotifier<Apparence>> {
  const TablApparence({
    super.key,
    required ValueNotifier<Apparence> reglage,
    required super.child,
  }) : super(notifier: reglage);

  static Apparence of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<TablApparence>()
          ?.notifier
          ?.value ??
      Apparence.automatique;

  /// La charte de ce [context] est-elle claire ?
  static bool claire(BuildContext context) =>
      !TablCouleurs.of(context).estSombre;

  /// [depuis] : le point de l'écran d'où part le nouveau thème (un
  /// cercle qui gagne tout l'écran, [TablBasculeApparence]), après
  /// [attente] ; sans lui, il change d'un coup (avec le fondu du thème).
  static Future<void> choisir(
    BuildContext context,
    Apparence apparence, {
    Offset? depuis,
    Duration attente = Duration.zero,
  }) async {
    final reglage = context
        .getInheritedWidgetOfExactType<TablApparence>()
        ?.notifier;
    if (reglage == null || reglage.value == apparence) return;
    // Le jour et la nuit ne changent pas (« Comme votre téléphone », déjà
    // de jour) : rien à faire monter.
    final sombreAvant = TablCouleurs.of(context).estSombre;
    final sombreApres = !apparence.estClaire(
      telephoneClair:
          MediaQuery.platformBrightnessOf(context) == Brightness.light,
    );
    if (depuis == null || sombreAvant == sombreApres) {
      reglage.value = apparence;
      return;
    }
    await TablBasculeApparence.basculer(
      context,
      centre: depuis,
      attente: attente,
      changer: () => reglage.value = apparence,
    );
  }
}

/// Posée sur toute l'app (`TablApp`) : quand l'apparence change depuis
/// un point de l'écran (l'interrupteur des Réglages), l'écran d'avant est
/// gardé en image, le thème change dessous, et un cercle parti de ce point
/// gagne tout l'écran — la lumière, ou la nuit, qui se répand (d'après le
/// « dark mode toggle » de Matteo, 2026-12-17). Sans animations (réglage
/// du téléphone) : le thème change d'un coup.
class TablBasculeApparence extends StatefulWidget {
  const TablBasculeApparence({super.key, required this.child});

  final Widget child;

  /// L'écran d'avant, posé par-dessus le temps que le cercle grandisse.
  static const voile = ValueKey('bascule-apparence');

  static Future<void> basculer(
    BuildContext context, {
    required Offset centre,
    required VoidCallback changer,
    Duration attente = Duration.zero,
  }) async {
    final etat = context.findAncestorStateOfType<_TablBasculeApparenceState>();
    if (etat == null || MediaQuery.disableAnimationsOf(context)) {
      changer();
      return;
    }
    await etat._basculer(centre: centre, changer: changer, attente: attente);
  }

  @override
  State<TablBasculeApparence> createState() => _TablBasculeApparenceState();
}

class _TablBasculeApparenceState extends State<TablBasculeApparence>
    with SingleTickerProviderStateMixin {
  final _cadre = GlobalKey();
  late final _cercle = AnimationController(
    vsync: this,
    duration: TablInterrupteurApparenceStyle.dureeBascule,
  );

  /// L'écran d'avant, tant que le cercle grandit.
  ui.Image? _avant;
  Offset _centre = Offset.zero;
  bool _enCours = false;

  @override
  void dispose() {
    _cercle.dispose();
    _avant?.dispose();
    super.dispose();
  }

  Future<void> _basculer({
    required Offset centre,
    required VoidCallback changer,
    required Duration attente,
  }) async {
    if (_enCours) {
      changer();
      return;
    }
    _enCours = true;
    try {
      if (attente > Duration.zero) await Future<void>.delayed(attente);
      if (!mounted) return changer();
      final boite =
          _cadre.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boite == null) return changer();
      final image = await boite.toImage(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
      if (!mounted) {
        image.dispose();
        return changer();
      }
      setState(() {
        _avant = image;
        _centre = centre;
      });
      changer();
      await _cercle.forward(from: 0);
    } catch (e) {
      debugPrint('TablBasculeApparence : $e');
      changer();
    } finally {
      if (mounted) {
        setState(() {
          _avant?.dispose();
          _avant = null;
        });
      }
      _enCours = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final avant = _avant;
    final c = TablCouleurs.of(context);
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        RepaintBoundary(key: _cadre, child: widget.child),
        if (avant != null)
          Positioned.fill(
            key: TablBasculeApparence.voile,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _cercle,
                builder: (context, _) => CustomPaint(
                  painter: _PeintreBascule(
                    avant: avant,
                    centre: _centre,
                    avance: Curves.easeInOutCubic.transform(_cercle.value),
                    lueur: c.fond,
                    versLeJour: !c.estSombre,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// L'écran d'avant, troué d'un cercle qui grandit depuis [centre] ; au
/// bord du cercle, une lueur de la couleur du nouveau fond (vers le jour).
class _PeintreBascule extends CustomPainter {
  _PeintreBascule({
    required this.avant,
    required this.centre,
    required this.avance,
    required this.lueur,
    required this.versLeJour,
  });

  final ui.Image avant;
  final Offset centre;
  final double avance;
  final Color lueur;
  final bool versLeJour;

  /// La largeur du bord flou.
  static const _plume = 64.0;

  @override
  void paint(Canvas canvas, Size taille) {
    final loin = [
      Offset.zero,
      Offset(taille.width, 0),
      Offset(0, taille.height),
      Offset(taille.width, taille.height),
    ].map((coin) => (coin - centre).distance).reduce(math.max);
    // Il part un peu plus grand que l'interrupteur, que le bord flou ne
    // doit pas toucher (sinon il paraît en double, l'ancien sur le
    // nouveau) : le bord s'élargit à mesure que le cercle grandit.
    const depart = TablInterrupteurApparenceStyle.largeur * 0.8;
    final rayon = depart + (loin + 40 - depart) * avance;
    final cercle = Rect.fromCircle(center: centre, radius: rayon);
    // L'écran d'avant, effacé dans le cercle ; son bord est flou, comme
    // une ombre (ou une lumière) qui avance.
    canvas.saveLayer(Offset.zero & taille, Paint());
    canvas.drawImageRect(
      avant,
      Offset.zero & Size(avant.width.toDouble(), avant.height.toDouble()),
      Offset.zero & taille,
      Paint()..filterQuality = FilterQuality.medium,
    );
    final plume = math.min(_plume, rayon * 0.35);
    canvas.drawCircle(
      centre,
      rayon,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = RadialGradient(
          colors: const [
            Color(0xFF000000),
            Color(0xFF000000),
            Color(0x00000000),
          ],
          stops: [0, (rayon - plume) / rayon, 1],
        ).createShader(cercle),
    );
    canvas.restore();
    // La lumière qui arrive : une lueur douce au bord du cercle.
    if (versLeJour) {
      canvas.drawCircle(
        centre,
        rayon,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 46
          ..color = lueur.withValues(alpha: 0.7 * (1 - avance))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
      );
    }
  }

  @override
  bool shouldRepaint(_PeintreBascule ancien) =>
      ancien.avance != avance || ancien.avant != avant;
}

/// Sous elle, tout prend les couleurs de la nuit, quelle que soit la
/// charte : ce qui est posé sur une photo (la caméra, la finalisation, une
/// couverture) ou sur un ciel (la Constellation). L'accent reste celui de
/// la charte, dans sa valeur de nuit.
///
/// Si [active] est faux, elle ne change rien : on peut la poser en
/// permanence et seulement l'allumer, pour que l'arbre garde sa forme (et
/// la carte, son état).
///
/// [ecranEntier] : posée sur tout un écran (une visionneuse, la
/// finalisation), elle passe aussi la barre d'état en clair. Sans lui, la
/// barre d'état suit la charte (voir `TablApp`).
class TablNuit extends StatelessWidget {
  const TablNuit({
    super.key,
    this.active = true,
    this.ecranEntier = false,
    required this.child,
  });

  final bool active;
  final bool ecranEntier;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final nuit = Theme(
      data: active ? TablTheme.nuit() : Theme.of(context),
      child: child,
    );
    if (!active || !ecranEntier) return nuit;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TablCouleurs.nuit.barreEtat,
      child: nuit,
    );
  }
}

/// Les couleurs propres à l'Explorer, tirées de celles de la charte (ou de
/// la nuit, dans la Constellation) : les tuiles posées sur la carte, la
/// note, la fiche d'un lieu.
@immutable
class PaletteExplorer {
  const PaletteExplorer._(this.c);

  final TablCouleurs c;

  static const charte = PaletteExplorer._(TablCouleurs.charte);
  static const nuit = PaletteExplorer._(TablCouleurs.nuit);

  /// La palette de ce [context] : celle de la nuit sous un [TablNuit].
  static PaletteExplorer of(BuildContext context) =>
      TablCouleurs.of(context).estSombre ? nuit : charte;

  /// Le fond de l'écran.
  Color get fond => c.fond;
  Color get texte => c.texte;
  Color get texteDetail => c.texteDetail;

  /// Une adresse de mes abonnements : une tuile de la couleur du texte.
  Color get tuileCercle => c.estSombre ? c.plein : c.texte;

  /// Très bien noté par mes abonnements : l'accent.
  Color get tuileTresBienNote => c.accent;

  /// J'y suis allé, là où d'autres sont allés aussi : un anneau de la
  /// couleur du texte autour du point, quelle que soit sa couleur.
  Color get anneauMoi => c.texte;

  /// Une adresse où je suis allé moi aussi : une tuile claire, cerclée le
  /// jour.
  Color get tuileVous => c.estSombre ? c.texteDoux : c.plein;
  Color get contourVous => c.estSombre ? Colors.transparent : c.texte;

  /// Une adresse du seul réseau étendu : un point plus petit, gris, et
  /// une pastille de note d'un papier à peine plus sombre que le fond.
  Color get tuileEtendu => c.texteIndication;
  Color get pastilleEtendu => Color.alphaBlend(c.bordFort, c.fond);

  /// Les boutons ronds de la barre flottante du bas.
  Color get barreBouton => c.bord;

  /// Les feuilles posées sur l'écran (« Qui y est allé », recherche).
  Color get surface => c.plein;
  Color get trait => c.bordFin;

  /// La carte d'aperçu d'un lieu, posée en verre sur la carte.
  Color get apercu => c.verreNav;

  /// Les boutons secondaires de cette carte, et le haut du dégradé d'une
  /// photo absente ([repliBas] en est le bas).
  Color get action => Color.alphaBlend(c.bordFin, c.fond);
  Color get repliBas => Color.alphaBlend(c.bordFort, c.fond);

  // --- Sur la carte Mapbox --------------------------------------------------

  /// Le texte d'une pastille de note, selon la teinte de sa tuile.
  Color texteSurTuile(String teinte) => switch (teinte) {
    'tresBienNote' => c.surAccent,
    'vous' => c.estSombre ? c.fond : c.texte,
    'etendu' => c.texte,
    _ => c.estSombre ? c.texte : c.surTexte,
  };

  /// Un groupe de lieux : une bulle pleine, son contour et son nombre.
  Color get groupe => c.plein;
  Color get groupeContour => c.estSombre ? c.bordFort : c.bord;
  Color get groupeTexte => c.texte;

  /// Le tour d'un point de lieu (pas choisi) : il se détache du fond.
  Color get contourPoint => c.estSombre ? c.fond : c.plein;

  /// L'endroit d'une photo : un rond clair cerclé d'accent.
  Color get repere => c.estSombre ? c.texte : c.plein;

  /// Le lieu choisi, ma position : l'accent.
  Color get accent => c.accent;

  // --- La carte où l'on choisit un restaurant ------------------------------

  /// Un restaurant à choisir : un point de l'accent, cerclé de papier.
  Color get pointChoix => c.accent;

  /// Son nom, dans une pastille de papier à peine cerclée et ombrée.
  Color get pastilleNom => c.plein;
  Color get contourPastilleNom => c.bord;
  Color get texteNom => c.texte;

  /// Celui qu'on a touché : sa pastille passe à l'accent, comme une
  /// pastille choisie.
  Color get pastilleNomChoisi => c.accent;
  Color get texteNomChoisi => c.surAccent;

  /// L'ombre légère des pastilles de nom.
  Color get ombrePastille =>
      c.texte.withValues(alpha: c.estSombre ? 0.4 : 0.18);

  /// Des restaurants à choisir trop serrés : une bulle de l'accent, cerclée
  /// de papier, leur nombre dessus.
  Color get groupeChoix => c.accent;
  Color get groupeChoixContour => c.plein;
  Color get groupeChoixTexte => c.surAccent;

  /// Le fond le temps que la carte dessine ses rues, de la couleur de la
  /// carte claire.
  Color get attenteCarte => c.plein;
}
