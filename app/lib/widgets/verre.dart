import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'colonne.dart';

// Les deux matières de la charte (docs/charte_verre.md) :
// - le verre ([TablVerre]) seulement quand quelque chose varie derrière (une
//   photo, la carte, la caméra, un contenu qui défile dessous) ;
// - le plein ([TablCartePleine]) partout ailleurs, sur le fond uni.
// Toutes suivent la charte du contexte : sous un `TablNuit` (sur une photo),
// elles prennent les couleurs de la nuit.

/// Le fond de tous les écrans : la couleur `fond`, avec la lueur
/// `fondLueur` qui part du coin haut gauche. [child] : ce qui se pose
/// dessus.
class TablFond extends StatelessWidget {
  const TablFond({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.fond,
        gradient: RadialGradient(
          center: const Alignment(-0.64, -1.24),
          radius: 1.2,
          colors: [c.fondLueur, c.fond],
          stops: const [0, 0.62],
        ),
      ),
      child: child ?? const SizedBox.expand(),
    );
  }
}

/// Le haut d'un écran principal : pas de barre, un voile de la couleur du
/// fond qui s'efface vers le bas, et son [child] (titre, ronds) posé dessus.
/// Le contenu défile dessous, visible.
class TablVoileHaut extends StatelessWidget {
  const TablVoileHaut({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final voile = TablCouleurs.of(context).voileHaut;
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
                    voile,
                    voile.withValues(alpha: voile.a * 0.56),
                    voile.withValues(alpha: 0),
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

/// Un écran principal : le fond, le [corps] qui défile jusque sous la
/// [barre] du haut, posée sur un voile (pas de barre pleine largeur). Le
/// corps décale son début de [haut] (zone sûre + barre) pour que rien n'y
/// soit caché au départ.
class TablEcranVerre extends StatelessWidget {
  const TablEcranVerre({super.key, required this.barre, required this.corps});

  final Widget barre;
  final Widget corps;

  /// La hauteur de la barre, sous la zone sûre : la même sur tous les
  /// écrans.
  static const hauteurBarre = TablTokens.hauteurEntete;

  /// Ce que la barre couvre en haut de l'écran.
  static double haut(BuildContext context) =>
      MediaQuery.paddingOf(context).top + hauteurBarre;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TablCouleurs.of(context).fond,
      body: Stack(
        children: [
          const Positioned.fill(child: TablFond()),
          Positioned.fill(child: TablColonne(child: corps)),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: TablVoileHaut(
              child: SizedBox(
                height: hauteurBarre,
                child: TablColonne(child: barre),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Une surface de verre dépoli : le flou de ce qui est derrière, teinté de
/// `verreFond` (ou de [teinte]), bordé de `bordVerre`. Seulement sur une
/// photo, la carte ou un contenu qui défile ; sinon [TablCartePleine].
class TablVerre extends StatelessWidget {
  const TablVerre({
    super.key,
    required this.child,
    this.arrondi = TablTokens.arrondiBouton,
    this.padding = EdgeInsets.zero,
    this.teinte,
    this.flou = 20,
    this.forme,
  });

  final Widget child;
  final double arrondi;
  final EdgeInsetsGeometry padding;

  /// La teinte posée sur le flou ; par défaut `verreFond`.
  final Color? teinte;
  final double flou;

  /// Une forme à la place de l'arrondi (un cercle, par exemple).
  final BoxShape? forme;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final rond = forme == BoxShape.circle;
    final decoration = BoxDecoration(
      color: teinte ?? c.verreFond,
      shape: forme ?? BoxShape.rectangle,
      borderRadius: rond ? null : BorderRadius.circular(arrondi),
      border: Border.all(color: c.bordVerre),
    );
    final filtre = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: flou, sigmaY: flou),
      child: DecoratedBox(
        decoration: decoration,
        child: Padding(padding: padding, child: child),
      ),
    );
    return rond
        ? ClipOval(child: filtre)
        : ClipRRect(
            borderRadius: BorderRadius.circular(arrondi),
            child: filtre,
          );
  }
}

/// Une carte pleine, posée sur le fond uni : `pleinBas`, bordée de
/// `bordFin`, sans ombre. [releve] : ce qui se relève (un champ, un menu),
/// en `plein`.
class TablCartePleine extends StatelessWidget {
  const TablCartePleine({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(TablTokens.espaceM),
    this.arrondi = TablTokens.arrondiL,
    this.releve = false,
    this.onTap,
    this.bord,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double arrondi;
  final bool releve;
  final VoidCallback? onTap;

  /// Un bord plus marqué que `bordFin` (une carte signalée, par exemple).
  final Color? bord;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final forme = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(arrondi),
      side: BorderSide(color: bord ?? c.bordFin),
    );
    return Material(
      color: releve ? c.plein : c.pleinBas,
      shape: forme,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
