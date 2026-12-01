import 'package:flutter/cupertino.dart';

/// Transition douce (fondu + légère montée) pour l'ouverture d'un
/// formulaire depuis un écran "parent" — donne l'impression que le
/// formulaire s'ouvre plutôt que de simplement remplacer l'écran.
Route<T> ouvrirFormulaire<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final courbe = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: courbe,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(courbe),
          child: child,
        ),
      );
    },
  );
}

/// Une page posée par-dessus l'Explorer sans le cacher (`opaque: false`) :
/// sa carte Mapbox n'est pas recréée au retour et reçoit encore les
/// déplacements qu'on lui demande. Fondu + légère montée.
Route<T> ouvrirSurLaCarte<T>(Widget page) {
  return PageRouteBuilder<T>(
    opaque: false,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final courbe = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: courbe,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(courbe),
          child: child,
        ),
      );
    },
  );
}

/// Bouton retour défensif : dépile s'il y a quelque chose en dessous,
/// sinon exécute [secours].
///
/// Un écran comme `EcranConnexion` est parfois la racine de l'app (un
/// utilisateur qui revient y arrive directement, sans accueil en dessous —
/// voir `EcranDemarrage`). `Navigator.pop()` sans rien en dessous vide le
/// Navigator et laisse un écran noir : ce garde-fou évite ça.
void revenirOuSecours(BuildContext context, VoidCallback secours) {
  final navigateur = Navigator.of(context);
  if (navigateur.canPop()) {
    navigateur.pop();
  } else {
    secours();
  }
}

/// Simple fondu enchaîné, pour basculer entre deux écrans de même niveau
/// (connexion ↔ inscription) sans suggérer qu'on "entre" plus profond dans
/// la navigation.
Route<T> remplacerFormulaire<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        child: child,
      );
    },
  );
}

/// Une page qui arrive de la droite, comme sur iPhone, et qu'on renvoie
/// en la faisant glisser vers la droite — depuis n'importe où, pas
/// seulement le bord de l'écran (comme Instagram). Ce qui défile de
/// côté dans la page (les photos d'un moment) garde la main : le doigt
/// posé dessus les fait défiler, ailleurs il ramène la page d'avant.
Route<T> ouvrirEnGlissant<T>(WidgetBuilder constructeur) =>
    _RouteGlissante<T>(constructeur);

class _RouteGlissante<T> extends PageRoute<T>
    with CupertinoRouteTransitionMixin<T> {
  _RouteGlissante(this.constructeur);

  final WidgetBuilder constructeur;

  @override
  Widget buildContent(BuildContext context) => constructeur(context);

  @override
  String? get title => null;

  @override
  bool get maintainState => true;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => CupertinoRouteTransitionMixin.buildPageTransitions<T>(
    this,
    context,
    animation,
    secondaryAnimation,
    _GlisserPourRevenir(route: this, child: child),
  );

  /// Un glissement de la page est en cours (lancé par [_debut]).
  bool _glisse = false;

  void _debut() {
    if (!popGestureEnabled) return;
    _glisse = true;
    navigator!.didStartUserGesture();
  }

  /// [fraction] : le chemin parcouru, en largeurs d'écran (vers la droite,
  /// positif).
  void _deplacer(double fraction) {
    if (_glisse) controller!.value -= fraction;
  }

  /// Comme l'iPhone : lâchée assez vite, la page suit le geste ; sinon,
  /// elle part si elle a fait plus de la moitié du chemin. [vitesse] : en
  /// largeurs d'écran par seconde.
  void _fin(double vitesse) {
    if (!_glisse) return;
    _glisse = false;
    final navigateur = navigator!;
    final animation = controller!;
    const courbe = Curves.fastEaseInToSlowEaseOut;
    const duree = Duration(milliseconds: 350);
    final partir = vitesse.abs() >= 1 ? vitesse > 0 : animation.value < 0.5;
    if (partir) {
      navigateur.pop();
      if (animation.isAnimating) {
        animation.animateBack(0, duration: duree, curve: courbe);
      }
    } else {
      animation.animateTo(1, duration: duree, curve: courbe);
    }
    if (!animation.isAnimating) {
      navigateur.didStopUserGesture();
      return;
    }
    // Le geste « dure » jusqu'à la fin de l'animation : la transition
    // garde sa courbe linéaire sans à-coup.
    late AnimationStatusListener finie;
    finie = (_) {
      navigateur.didStopUserGesture();
      animation.removeStatusListener(finie);
    };
    animation.addStatusListener(finie);
  }
}

/// Le doigt qui glisse de côté n'importe où sur la page la déplace.
class _GlisserPourRevenir extends StatelessWidget {
  const _GlisserPourRevenir({required this.route, required this.child});

  final _RouteGlissante<dynamic> route;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    double largeur() => MediaQuery.sizeOf(context).width;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => route._debut(),
      onHorizontalDragUpdate: (d) =>
          route._deplacer(d.primaryDelta! / largeur()),
      onHorizontalDragEnd: (d) =>
          route._fin(d.velocity.pixelsPerSecond.dx / largeur()),
      onHorizontalDragCancel: () => route._fin(0),
      child: child,
    );
  }
}
