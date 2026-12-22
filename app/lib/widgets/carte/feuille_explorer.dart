import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/apercu_carte.dart';
import '../../theme/tokens.dart';

import '../../l10n/textes.dart';

/// La carte d'un restaurant de l'Explorer : cachée, ou montrée.
enum CranFeuille { repliee, entrouverte }

/// La carte d'un restaurant touché, posée en bas de l'Explorer (le style de
/// sa maquette, [TablApercuCarte]) : elle monte seule, cachée sinon
/// (maquette « Explorer, carte et liste », piste C, 2026-12-22). Toute la
/// liste est ailleurs, derrière le bouton « Liste ».
///
/// Glissée vers le haut, ou sa poignée touchée, elle ouvre la fiche du
/// restaurant, ses avis et qui y est allé ([onMonter]) ; vers le bas, elle
/// se cache ([onCran]) ; de côté, elle passe au restaurant suivant
/// ([onSuivant], vers la gauche) ou au précédent ([onPrecedent]).
///
/// [cran] la montre ou la cache d'elle-même. [onBasse] dit, dès le milieu
/// d'un geste, si elle est du côté caché (la barre de navigation peut
/// alors se montrer).
///
/// Composant pur : tout arrive prêt à afficher.
class TablFeuilleExplorer extends StatefulWidget {
  const TablFeuilleExplorer({
    super.key,
    required this.cran,
    required this.onCran,
    required this.enAvant,
    required this.margeBas,
    this.onBasse,
    this.onSuivant,
    this.onPrecedent,
    this.onMonter,
    this.auDessus,
  });

  final CranFeuille cran;
  final ValueChanged<CranFeuille> onCran;
  final ValueChanged<bool>? onBasse;

  /// Le restaurant en avant (ou ce qu'on dit quand il n'y en a pas).
  final Widget enAvant;

  /// `null` : pas de restaurant de ce côté, la carte résiste au glissé.
  final VoidCallback? onSuivant;
  final VoidCallback? onPrecedent;

  /// Sa fiche. `null` : la carte résiste au glissé vers le haut.
  final VoidCallback? onMonter;

  /// Ce qui couvre le bas de l'écran quand elle est cachée (la barre de
  /// navigation) : [auDessus] se pose au-dessus.
  final double margeBas;

  /// Posé sur la carte, à droite, juste au-dessus d'elle, qu'il suit ;
  /// elle cachée, au-dessus de la barre de navigation, à côté du bouton
  /// « Liste » (« Me recentrer »).
  final Widget? auDessus;

  /// La place qu'elle prend en bas de l'écran, montrée : sa hauteur, et
  /// la carte qui se voit dessous.
  static const hauteurEntrouverte =
      TablApercuCarte.hauteur + TablApercuCarte.marge;

  /// Cachée, ce qui reste au-dessus de la barre de navigation : la rangée
  /// du bouton « Liste ».
  static const hauteurRepliee =
      TablApercuCarte.hauteurBoutonVue + 2 * TablApercuCarte.ecartBoutonVue;

  @override
  State<TablFeuilleExplorer> createState() => _TablFeuilleExplorerState();
}

class _TablFeuilleExplorerState extends State<TablFeuilleExplorer>
    with TickerProviderStateMixin {
  /// 1 : montrée ; 0 : cachée.
  late final _montree = AnimationController(
    vsync: this,
    value: widget.cran == CranFeuille.entrouverte ? 1 : 0,
  );

  /// Où le doigt l'a tirée, vers le bas (positif) ou le haut.
  late final _tiree = AnimationController.unbounded(vsync: this);

  late final _mouvement = Listenable.merge([_montree, _tiree]);

  /// Le dernier cran demandé ou atteint : un glissé ne le signale qu'une
  /// fois.
  late CranFeuille _cranVu = widget.cran;
  late bool _basse = widget.cran == CranFeuille.repliee;

  /// Mesurée après chaque image : de grands textes la rendent plus haute
  /// que la maquette.
  final _cleCarte = GlobalKey();
  double _hauteurCarte = TablApercuCarte.hauteur;

  @override
  void initState() {
    super.initState();
    _montree.addListener(_suivre);
    _tiree.addListener(_suivre);
  }

  @override
  void didUpdateWidget(TablFeuilleExplorer ancien) {
    super.didUpdateWidget(ancien);
    if (widget.cran != _cranVu) {
      _cranVu = widget.cran;
      _allerA(widget.cran);
    }
  }

  @override
  void dispose() {
    _montree.dispose();
    _tiree.dispose();
    super.dispose();
  }

  /// De combien elle descend sous sa place, montrée : toute sa hauteur et
  /// son ombre quand elle est cachée.
  double get _decalage =>
      (1 - _montree.value) * (_hauteurCarte + TablApercuCarte.marge + 40) +
      _tiree.value;

  void _suivre() {
    final basse = _decalage > _hauteurCarte / 2;
    if (basse == _basse) return;
    _basse = basse;
    widget.onBasse?.call(basse);
  }

  void _allerA(CranFeuille cran) {
    final but = cran == CranFeuille.entrouverte ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _montree.value = but;
      _tiree.value = 0;
      return;
    }
    _montree.animateTo(
      but,
      duration: TablApercuCarte.duree,
      curve: TablApercuCarte.courbe,
    );
    _tiree.animateTo(
      0,
      duration: TablApercuCarte.duree,
      curve: TablApercuCarte.courbe,
    );
  }

  void _glisser(DragUpdateDetails d) {
    final dy = d.delta.dy;
    // Vers le haut, elle résiste : sa fiche s'ouvre avant qu'elle aille
    // loin ; sans fiche, à peine.
    final resistance = widget.onMonter == null ? 0.15 : 0.5;
    final tiree = _tiree.value + (_tiree.value + dy < 0 ? dy * resistance : dy);
    _tiree.value = math.max(tiree, -2 * TablApercuCarte.seuilMonter);
  }

  void _lacher(DragEndDetails d) {
    final vitesse = d.primaryVelocity ?? 0;
    final monter = widget.onMonter;
    if (monter != null &&
        (_tiree.value < -TablApercuCarte.seuilMonter || vitesse < -500)) {
      monter();
      _revenir();
    } else if (_tiree.value > TablApercuCarte.seuilCacher || vitesse > 600) {
      _cranVu = CranFeuille.repliee;
      widget.onCran(CranFeuille.repliee);
      _allerA(CranFeuille.repliee);
    } else {
      _revenir();
    }
  }

  void _revenir() => _tiree.animateTo(
    0,
    duration: const Duration(milliseconds: 320),
    curve: Curves.easeOutCubic,
  );

  void _mesurer() {
    final boite = _cleCarte.currentContext?.findRenderObject() as RenderBox?;
    if (!mounted || boite == null || !boite.hasSize) return;
    final h = math.max(boite.size.height, TablApercuCarte.hauteur);
    if ((h - _hauteurCarte).abs() > 1) setState(() => _hauteurCarte = h);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _mesurer());
    final a = TablApercuCarte.of(context);
    final arrondi = BorderRadius.circular(TablApercuCarte.arrondi);
    final auDessus = widget.auDessus;
    return Stack(
      children: [
        if (auDessus != null)
          AnimatedBuilder(
            animation: _mouvement,
            builder: (context, enfant) {
              // Le haut de la carte, au-dessus du bas de l'écran.
              final haut = _hauteurCarte + TablApercuCarte.marge - _decalage;
              return Positioned(
                right: TablTokens.espaceM,
                bottom: math.max(
                  widget.margeBas + TablApercuCarte.ecartBoutonVue + 1,
                  haut + TablTokens.espaceS + 4,
                ),
                child: enfant!,
              );
            },
            child: auDessus,
          ),
        Positioned(
          left: TablApercuCarte.marge,
          right: TablApercuCarte.marge,
          bottom: TablApercuCarte.marge,
          child: AnimatedBuilder(
            animation: _mouvement,
            builder: (context, enfant) {
              final cachee = _montree.value < 0.5;
              return ExcludeSemantics(
                excluding: cachee,
                child: IgnorePointer(
                  ignoring: cachee,
                  child: Transform.translate(
                    offset: Offset(0, _decalage),
                    child: enfant,
                  ),
                ),
              );
            },
            child: GestureDetector(
              onVerticalDragStart: (_) {
                _tiree.stop();
                _montree.stop();
              },
              onVerticalDragUpdate: _glisser,
              onVerticalDragEnd: _lacher,
              child: DecoratedBox(
                key: _cleCarte,
                decoration: BoxDecoration(
                  color: a.fond,
                  borderRadius: arrondi,
                  boxShadow: a.ombres,
                ),
                child: ClipRRect(
                  borderRadius: arrondi,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Poignee(trait: a.poignee, onPresse: widget.onMonter),
                      _Glissable(
                        onSuivant: widget.onSuivant,
                        onPrecedent: widget.onPrecedent,
                        child: widget.enAvant,
                      ),
                    ],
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

/// L'adresse en avant suit le doigt de côté. Lâchée assez loin (ou d'un
/// geste vif), elle part, et sa voisine arrive de l'autre côté ; sans
/// voisine de ce côté, elle résiste et revient.
class _Glissable extends StatefulWidget {
  const _Glissable({
    required this.child,
    required this.onSuivant,
    required this.onPrecedent,
  });

  final Widget child;
  final VoidCallback? onSuivant;
  final VoidCallback? onPrecedent;

  @override
  State<_Glissable> createState() => _GlissableState();
}

class _GlissableState extends State<_Glissable>
    with SingleTickerProviderStateMixin {
  late final _dx = AnimationController.unbounded(vsync: this);

  /// Prise à chaque mise en page.
  double _largeur = 360;

  @override
  void dispose() {
    _dx.dispose();
    super.dispose();
  }

  void _suivre(DragUpdateDetails d) {
    final versSuivant = _dx.value + d.delta.dx < 0;
    final possible = versSuivant
        ? widget.onSuivant != null
        : widget.onPrecedent != null;
    // Sans voisine de ce côté, la carte résiste.
    _dx.value += d.delta.dx * (possible ? 1 : 0.25);
  }

  Future<void> _lacher(DragEndDetails d) async {
    final vitesse = d.primaryVelocity ?? 0;
    final seuil = _largeur * 0.25;
    final action = (_dx.value < -seuil || vitesse < -600)
        ? widget.onSuivant
        : (_dx.value > seuil || vitesse > 600)
        ? widget.onPrecedent
        : null;
    if (action == null) {
      await _dx.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    // Elle part de son côté ; sa voisine arrive de l'autre.
    final sens = _dx.value < 0 || (_dx.value == 0 && vitesse < 0) ? -1 : 1;
    await _dx.animateTo(
      sens * _largeur,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeIn,
    );
    if (!mounted) return;
    action();
    _dx.value = -sens * _largeur * 0.6;
    await _dx.animateTo(
      0,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final glissable = GestureDetector(
      // Entre deux lignes aussi.
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _dx.stop(),
      onHorizontalDragUpdate: _suivre,
      onHorizontalDragEnd: _lacher,
      child: AnimatedBuilder(
        animation: _dx,
        builder: (context, enfant) {
          final part = (_dx.value.abs() / _largeur).clamp(0.0, 1.0);
          return Opacity(
            opacity: 1 - 0.6 * part,
            child: Transform.translate(
              offset: Offset(_dx.value, 0),
              child: enfant,
            ),
          );
        },
        child: widget.child,
      ),
    );
    return LayoutBuilder(
      builder: (context, contraintes) {
        _largeur = contraintes.maxWidth;
        return glissable;
      },
    );
  }
}

/// La poignée de la carte : touchée, la fiche du restaurant.
class _Poignee extends StatelessWidget {
  const _Poignee({required this.trait, required this.onPresse});

  final Color trait;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: onPresse != null,
    label: tr.voirSesAvis,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onPresse,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: TablApercuCarte.hauteurPoignee,
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              color: trait,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    ),
  );
}
