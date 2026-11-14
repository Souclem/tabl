import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'souvenirs/verre_camera.dart';

// Charte « verre » (docs/charte_verre.md) : les écrans principaux comme la
// création d'un moment — la nuit, des surfaces de verre dépoli posées sur ce
// qui défile, des bulles.

/// Le fond des écrans principaux : la nuit, réchauffée en haut d'une lueur
/// dorée, pour que le verre posé dessus ait quelque chose à flouter même
/// quand rien ne défile encore. [child] : ce qui se pose dessus.
class TablFondNuit extends StatelessWidget {
  const TablFondNuit({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.sombre;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.6, -1.1),
          radius: 1.3,
          colors: [const Color(0xFF2E1E10), const Color(0xFF14100C), c.fond],
          stops: const [0, 0.45, 1],
        ),
      ),
      child: child ?? const SizedBox.expand(),
    );
  }
}

/// Une barre de verre posée en haut d'un écran : le contenu défile dessous,
/// flouté, comme sous les feuilles de la création. Elle couvre la zone sûre
/// (l'heure, l'encoche) puis son [child].
class TablBarreVerre extends StatelessWidget {
  const TablBarreVerre({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.sombre;
    return ClipRect(
      child: BackdropFilter(
        filter: flouVerre,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.fond.withValues(alpha: teinteVerre + 0.1),
            border: Border(
              bottom: BorderSide(color: c.texte.withValues(alpha: 0.08)),
            ),
          ),
          child: SafeArea(bottom: false, child: child),
        ),
      ),
    );
  }
}

/// Un écran principal de la charte « verre » : le fond de nuit, le [corps]
/// qui défile jusque sous la [barre] de verre du haut. Le corps décale son
/// début de [haut] (zone sûre + barre) pour que rien n'y soit caché au
/// départ.
class TablEcranVerre extends StatelessWidget {
  const TablEcranVerre({super.key, required this.barre, required this.corps});

  final Widget barre;
  final Widget corps;

  /// La hauteur de la barre, sous la zone sûre : la même sur tous les
  /// écrans.
  static const hauteurBarre = 64.0;

  /// Ce que la barre couvre en haut de l'écran.
  static double haut(BuildContext context) =>
      MediaQuery.paddingOf(context).top + hauteurBarre;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TablCouleurs.sombre.fond,
      body: Stack(
        children: [
          const Positioned.fill(child: TablFondNuit()),
          Positioned.fill(child: corps),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: TablBarreVerre(
              child: SizedBox(height: hauteurBarre, child: barre),
            ),
          ),
        ],
      ),
    );
  }
}
