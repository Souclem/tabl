import 'package:flutter/material.dart';

/// Fait arriver son contenu en fondu, en remontant un peu, après
/// [retard] — pour qu'une page se construise en cascade plutôt que d'un
/// bloc. Rejoue l'animation quand sa `key` change (une autre année…).
/// [anime] faux : là tout de suite, sans effet — toujours le même widget
/// autour de [child], animé ou non, qui garde donc son état.
class TablApparition extends StatefulWidget {
  const TablApparition({
    super.key,
    required this.child,
    this.retard = Duration.zero,
    this.duree = const Duration(milliseconds: 650),
    this.montee,
    this.anime = true,
    this.deplie = false,
  });

  /// Il prend aussi sa place peu à peu (sa hauteur grandit depuis zéro) :
  /// ce qui arrive tard au milieu d'une page ne fait pas sauter ce qui
  /// est dessous (la fiche d'un restaurant, 2026-12-17).
  final bool deplie;

  final Widget child;
  final Duration retard;
  final Duration duree;

  /// De combien de points il remonte ; `null` : 6 % de sa hauteur.
  final double? montee;
  final bool anime;

  @override
  State<TablApparition> createState() => _TablApparitionState();
}

class _TablApparitionState extends State<TablApparition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur = AnimationController(
    vsync: this,
    duration: widget.retard + widget.duree,
  );
  late final Animation<double> _courbe = CurvedAnimation(
    parent: _controleur,
    curve: Interval(
      widget.retard.inMicroseconds / _controleur.duration!.inMicroseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.anime || MediaQuery.disableAnimationsOf(context)) {
      _controleur.value = 1;
    } else if (_controleur.isDismissed) {
      _controleur.forward();
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fondu = _fondu(context);
    if (!widget.deplie) return fondu;
    return SizeTransition(
      sizeFactor: _courbe,
      alignment: Alignment.topCenter,
      child: fondu,
    );
  }

  Widget _fondu(BuildContext context) {
    final montee = widget.montee;
    if (montee != null) {
      return AnimatedBuilder(
        animation: _courbe,
        child: widget.child,
        builder: (context, enfant) => _courbe.value >= 1
            ? enfant!
            : Opacity(
                opacity: _courbe.value,
                child: Transform.translate(
                  offset: Offset(0, montee * (1 - _courbe.value)),
                  child: enfant,
                ),
              ),
      );
    }
    return FadeTransition(
      opacity: _courbe,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(_courbe),
        child: widget.child,
      ),
    );
  }
}
