import 'dart:async';

import 'package:flutter/widgets.dart';

import '../l10n/textes.dart';
import '../services/apparence/langue_choisie.dart';
import '../theme/tokens.dart';

/// La langue choisie dans les Réglages, pour tout l'arbre ; `null` : comme
/// le téléphone.
class TablLangue extends InheritedNotifier<LangueChoisie> {
  const TablLangue({
    super.key,
    required LangueChoisie reglage,
    required super.child,
  }) : super(notifier: reglage);

  static Locale? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TablLangue>()?.notifier?.value;

  /// Avec [voile] (le fond et le style de l'écran d'où l'on choisit) :
  /// l'écran se voile, « Bon appétit » s'écrit dans la nouvelle langue, et
  /// l'app revient dessous, déjà traduite ([TablVoileLangue]).
  static Future<void> choisir(
    BuildContext context,
    Locale? langue, {
    ({Color fond, TextStyle style})? voile,
  }) async {
    final reglage = context
        .getInheritedWidgetOfExactType<TablLangue>()
        ?.notifier;
    if (reglage == null) return;
    final etat = voile == null || MediaQuery.disableAnimationsOf(context)
        ? null
        : context.findAncestorStateOfType<_TablVoileLangueState>();
    if (etat == null) return reglage.choisir(langue);
    // La phrase dans la langue qui arrive (celle du téléphone si l'on
    // revient au téléphone).
    final nouvelle = choisirLangue(
      langue == null
          ? WidgetsBinding.instance.platformDispatcher.locales
          : [langue],
    );
    await etat._changer(
      phrase: lookupTraductions(nouvelle).bonAppetit,
      fond: voile!.fond,
      style: voile.style,
      changer: () => reglage.choisir(langue),
    );
  }
}

/// Posé au-dessus de toute l'app (`TablApp`), qui repart de zéro quand la
/// langue change : un voile du fond de l'écran monte, « Bon appétit »
/// s'y écrit dans la nouvelle langue, l'app change dessous, puis le voile
/// s'en va (décision du propriétaire, 2026-12-17 : les petits détails qui
/// rendent l'app agréable).
class TablVoileLangue extends StatefulWidget {
  const TablVoileLangue({super.key, required this.child});

  final Widget child;

  static const _monte = Duration(milliseconds: 280);

  /// La phrase s'écrit de gauche à droite, comme à l'encre ; elle reste
  /// ensuite un instant.
  static const _ecrit = Duration(milliseconds: 650);
  static const _reste = Duration(milliseconds: 380);
  static const _part = Duration(milliseconds: 420);

  @override
  State<TablVoileLangue> createState() => _TablVoileLangueState();
}

class _TablVoileLangueState extends State<TablVoileLangue>
    with TickerProviderStateMixin {
  late final _voile = AnimationController(
    vsync: this,
    duration: TablVoileLangue._monte,
    reverseDuration: TablVoileLangue._part,
  );
  late final _ecriture = AnimationController(
    vsync: this,
    duration: TablVoileLangue._ecrit,
  );
  ({String phrase, Color fond, TextStyle style})? _vu;

  @override
  void dispose() {
    _voile.dispose();
    _ecriture.dispose();
    super.dispose();
  }

  Future<void> _changer({
    required String phrase,
    required Color fond,
    required TextStyle style,
    required Future<void> Function() changer,
  }) async {
    if (_vu != null) return changer();
    setState(() => _vu = (phrase: phrase, fond: fond, style: style));
    try {
      await _voile.forward(from: 0);
      final ecrite = _ecriture.forward(from: 0);
      // La langue change aussitôt ; son envoi au compte suit sans qu'on
      // l'attende (sur un réseau lent, le voile restait jusqu'à 30 s).
      unawaited(changer());
      await ecrite;
      await Future<void>.delayed(TablVoileLangue._reste);
      if (mounted) await _voile.reverse();
    } finally {
      if (mounted) setState(() => _vu = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vu = _vu;
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        if (vu != null)
          Positioned.fill(
            child: FadeTransition(
              opacity: CurvedAnimation(
                parent: _voile,
                curve: Curves.easeOut,
                reverseCurve: Curves.easeInCubic,
              ),
              child: ColoredBox(
                color: vu.fond,
                child: Center(
                  child: SlideTransition(
                    position:
                        Tween(
                          begin: const Offset(0, 0.4),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: _voile,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Padding(
                        padding: const EdgeInsets.all(TablTokens.margeEcran),
                        // L'encre avance de gauche à droite : un dégradé qui
                        // découvre la phrase.
                        child: AnimatedBuilder(
                          animation: _ecriture,
                          builder: (context, phrase) {
                            final t = Curves.easeInOut.transform(
                              _ecriture.value,
                            );
                            const plume = 0.18;
                            final bord = t * (1 + plume);
                            return ShaderMask(
                              blendMode: BlendMode.dstIn,
                              shaderCallback: (cadre) => LinearGradient(
                                colors: const [
                                  Color(0xFFFFFFFF),
                                  Color(0xFFFFFFFF),
                                  Color(0x00FFFFFF),
                                ],
                                stops: [
                                  0,
                                  (bord - plume).clamp(0.0, 1.0),
                                  bord.clamp(0.0, 1.0),
                                ],
                              ).createShader(cadre),
                              child: phrase,
                            );
                          },
                          child: Text(
                            vu.phrase,
                            textAlign: TextAlign.center,
                            style: vu.style,
                          ),
                        ),
                      ),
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

/// Bâtit l'app dans la langue choisie ([reglage]), sinon dans celle du
/// téléphone. Quand elle change — dans les Réglages, ou celle du téléphone
/// pendant que l'app tourne —, l'app repart de son premier écran : `tr` se
/// lit sans `context`, un écran déjà là garderait des textes de l'ancienne.
class SelonLaLangue extends StatefulWidget {
  const SelonLaLangue({super.key, this.reglage, required this.builder});

  final LangueChoisie? reglage;
  final Widget Function(Locale langue) builder;

  @override
  State<SelonLaLangue> createState() => _SelonLaLangueState();
}

class _SelonLaLangueState extends State<SelonLaLangue>
    with WidgetsBindingObserver {
  late final _reglage = widget.reglage ?? LangueChoisie(null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reglage.addListener(_relire);
  }

  @override
  void dispose() {
    _reglage.removeListener(_relire);
    if (widget.reglage == null) _reglage.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _relire() => setState(() {});

  @override
  void didChangeLocales(List<Locale>? locales) => _relire();

  @override
  Widget build(BuildContext context) {
    final choisie = _reglage.value;
    final langue = choisirLangue(
      choisie == null
          ? WidgetsBinding.instance.platformDispatcher.locales
          : [choisie],
    );
    return KeyedSubtree(
      key: ValueKey(langue),
      child: TablLangue(reglage: _reglage, child: widget.builder(langue)),
    );
  }
}
