import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Comment une [TablIconeAnimee] devient pleine.
enum MouvementIcone {
  /// Elle se remplit de bas en haut, en gonflant un peu (le signet
  /// Enregistrer).
  remplir,

  /// Elle tombe d'un peu plus haut et se plante d'un rebond (l'épingle).
  planter,
}

/// Une icône qui passe de [vide] à [pleine] avec un geste
/// ([mouvement]), et revient tout de suite à vide (2026-12-17 : les
/// petits gestes qui rendent l'app agréable). Sans animations (réglage du
/// téléphone) : elle change d'un coup.
class TablIconeAnimee extends StatefulWidget {
  const TablIconeAnimee({
    super.key,
    required this.vide,
    required this.pleine,
    required this.active,
    required this.taille,
    required this.couleurVide,
    required this.couleurPleine,
    this.mouvement = MouvementIcone.remplir,
  });

  final IconData vide;
  final IconData pleine;
  final bool active;
  final double taille;
  final Color couleurVide;
  final Color couleurPleine;
  final MouvementIcone mouvement;

  static const duree = Duration(milliseconds: 520);

  @override
  State<TablIconeAnimee> createState() => _TablIconeAnimeeState();
}

class _TablIconeAnimeeState extends State<TablIconeAnimee>
    with SingleTickerProviderStateMixin {
  late final _geste = AnimationController(
    vsync: this,
    duration: TablIconeAnimee.duree,
    value: widget.active ? 1 : 0,
  );

  @override
  void didUpdateWidget(TablIconeAnimee ancien) {
    super.didUpdateWidget(ancien);
    if (widget.active == ancien.active) return;
    // Une petite vibration quand elle se remplit : le geste est pris.
    if (widget.active) HapticFeedback.lightImpact();
    if (widget.active && !MediaQuery.disableAnimationsOf(context)) {
      _geste.forward(from: 0);
    } else {
      _geste.value = widget.active ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _geste.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _geste,
    builder: (context, _) {
      final t = _geste.value;
      final vide = Icon(
        widget.vide,
        size: widget.taille,
        color: widget.couleurVide,
      );
      final pleine = Icon(
        widget.pleine,
        size: widget.taille,
        color: widget.couleurPleine,
      );
      final Widget dessin;
      switch (widget.mouvement) {
        case MouvementIcone.remplir:
          // Le plein monte du bas ; l'icône gonfle puis revient.
          final niveau = Curves.easeInOutCubic.transform(
            (t / 0.75).clamp(0.0, 1.0),
          );
          dessin = Transform.scale(
            scale: 1 + 0.22 * math.sin(math.pi * t),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (niveau < 1) vide,
                ClipRect(clipper: _DuBas(niveau), child: pleine),
              ],
            ),
          );
        case MouvementIcone.planter:
          // Elle tombe et se plante, d'un rebond.
          final chute = Curves.bounceOut.transform(t);
          dessin = Transform.translate(
            offset: Offset(0, -widget.taille * 0.45 * (1 - chute)),
            child: Transform.rotate(
              angle: -0.35 * (1 - chute),
              child: t == 0 ? vide : pleine,
            ),
          );
      }
      return SizedBox.square(dimension: widget.taille, child: dessin);
    },
  );
}

/// Ne garde que le bas, sur [niveau] (0 rien, 1 tout).
class _DuBas extends CustomClipper<Rect> {
  _DuBas(this.niveau);

  final double niveau;

  @override
  Rect getClip(Size taille) => Rect.fromLTRB(
    0,
    taille.height * (1 - niveau),
    taille.width,
    taille.height,
  );

  @override
  bool shouldReclip(_DuBas ancien) => ancien.niveau != niveau;
}
