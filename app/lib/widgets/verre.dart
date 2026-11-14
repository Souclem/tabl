import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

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

/// Le fond d'un écran principal quand il a une photo à montrer : cette
/// photo, très floutée et assombrie, derrière tout l'écran — comme la
/// finalisation, où chaque bulle de verre prend la couleur de l'image
/// dessous. Sans photo (ou le temps qu'elle arrive) : [TablFondNuit].
class TablFondPhoto extends StatelessWidget {
  const TablFondPhoto({super.key, required this.photoUrl, this.child});

  final String? photoUrl;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    const nuit = Color(0xFF07111F);
    final url = photoUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        const TablFondNuit(),
        if (url != null)
          RepaintBoundary(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              // Une toute petite image agrandie : déjà floue, et le flou
              // coûte peu.
              child: Image.network(
                url,
                fit: BoxFit.cover,
                cacheWidth: 96,
                filterQuality: FilterQuality.medium,
                frameBuilder: (context, image, frame, synchrone) =>
                    AnimatedOpacity(
                      opacity: synchrone || frame != null ? 1 : 0,
                      duration: const Duration(milliseconds: 400),
                      child: image,
                    ),
                errorBuilder: (context, erreur, pile) => const SizedBox(),
              ),
            ),
          ),
        if (url != null)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  nuit.withValues(alpha: 0.42),
                  nuit.withValues(alpha: 0.5),
                  nuit.withValues(alpha: 0.7),
                ],
              ),
            ),
          ),
        ?child,
      ],
    );
  }
}

/// Le haut d'un écran principal, comme le haut de la finalisation : pas de
/// barre, un voile sombre qui s'efface vers le bas, et son [child] (titre,
/// bulles) posé dessus. Le contenu défile dessous, visible.
class TablVoileHaut extends StatelessWidget {
  const TablVoileHaut({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const nuit = Color(0xFF07111F);
    return Stack(
      children: [
        Positioned.fill(
          bottom: -28,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    nuit.withValues(alpha: 0.78),
                    nuit.withValues(alpha: 0.55),
                    nuit.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
          ),
        ),
        SafeArea(bottom: false, child: child),
      ],
    );
  }
}

/// Un écran principal de la charte « verre » : le fond de nuit, le [corps]
/// qui défile jusque sous la [barre] du haut, posée sur un voile comme le
/// haut de la finalisation (pas de barre pleine largeur). Le corps décale son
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
            child: TablVoileHaut(
              child: SizedBox(height: hauteurBarre, child: barre),
            ),
          ),
        ],
      ),
    );
  }
}
