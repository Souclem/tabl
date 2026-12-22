import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Les pages de la barre de navigation, comme sur Snapchat : on prend le
/// bord gauche ou droit de l'écran et on fait glisser jusqu'à la page
/// d'avant ou d'après. La page suit le doigt ; lâchée, elle file jusqu'au
/// bout avec un ressort, comme une page de l'iPhone, ou revient si on n'est
/// pas allé assez loin. Avant la première ou après la dernière, elle
/// résiste et revient.
///
/// Comme un [IndexedStack] au repos : une seule page visible, les autres
/// gardées telles quelles (leur défilement, leurs données), sans être
/// dessinées. Un toucher près du bord reste un toucher pour la page.
///
/// Composant pur : reçoit la page affichée, prévient par [onGlisse] quand
/// le doigt mène à une autre.
class TablOngletsGlissants extends StatefulWidget {
  const TablOngletsGlissants({
    super.key,
    required this.index,
    required this.pages,
    required this.onGlisse,
    this.onApproche,
    this.sansGlissement = const {},
  });

  final int index;
  final List<Widget> pages;

  /// Le doigt a mené jusqu'à la page [int] : prévenu dès qu'on lâche, pour
  /// que la barre bouge en même temps que la page finit de glisser.
  final ValueChanged<int> onGlisse;

  /// La page [int] commence à se montrer, au bord : l'écran peut la
  /// construire si elle ne l'est pas encore.
  final ValueChanged<int>? onApproche;

  /// Les pages qui gardent tous leurs gestes, bords compris : on n'en
  /// sort pas en glissant (une carte, qu'on pince et déplace jusqu'au
  /// bord).
  final Set<int> sansGlissement;

  /// La largeur du bord d'où l'on peut faire glisser.
  static const double bord = 24;

  @override
  State<TablOngletsGlissants> createState() => _TablOngletsGlissantsState();
}

class _TablOngletsGlissantsState extends State<TablOngletsGlissants>
    with SingleTickerProviderStateMixin {
  /// La page posée ; elle change dès qu'on lâche vers une autre.
  late int _affichee = widget.index;

  /// La voisine qui se montre pendant le glissement, ou `null`.
  int? _voisine;

  /// Le décalage de la page posée, en largeurs d'écran (positif : vers la
  /// droite).
  late final AnimationController _decalage =
      AnimationController.unbounded(vsync: this)..addStatusListener((statut) {
        // Posée : la voisine s'en va (le ressort s'arrête tout près de 0).
        if (statut == AnimationStatus.completed && _depuisLaGauche == null) {
          _decalage.value = 0;
          setState(() => _voisine = null);
        }
      });

  /// Pas d'à-coup : amorti juste assez pour ne pas dépasser.
  static final _ressort = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 420,
    ratio: 1,
  );

  /// Ce qu'il faut avoir glissé, ou la vitesse qu'il faut, pour passer.
  static const _seuil = 0.35;
  static const _vitesseSeuil = 600.0;

  /// Sans voisine (première, dernière page) : la page résiste.
  static const _resistance = 0.25;

  /// Le doigt est parti du bord gauche (vers la page d'avant) ou droit.
  bool? _depuisLaGauche;

  double get _largeur => context.size?.width ?? 1;

  @override
  void didUpdateWidget(TablOngletsGlissants ancien) {
    super.didUpdateWidget(ancien);
    // Une page choisie dans la barre : elle se pose, sans glisser.
    if (widget.index != _affichee) {
      _decalage.stop();
      _decalage.value = 0;
      _affichee = widget.index;
      _voisine = null;
      _depuisLaGauche = null;
    }
  }

  @override
  void dispose() {
    _decalage.dispose();
    super.dispose();
  }

  void _debut(bool depuisLaGauche) {
    _decalage.stop();
    _depuisLaGauche = depuisLaGauche;
    final voisine = _affichee + (depuisLaGauche ? -1 : 1);
    final existe = voisine >= 0 && voisine < widget.pages.length;
    setState(() => _voisine = existe ? voisine : null);
    if (existe) widget.onApproche?.call(voisine);
  }

  void _suivre(DragUpdateDetails details) {
    final depuisLaGauche = _depuisLaGauche;
    if (depuisLaGauche == null) return;
    final pas = details.primaryDelta! / _largeur;
    var v = _decalage.value + (_voisine == null ? pas * _resistance : pas);
    // On ne passe pas de l'autre côté : depuis la gauche, vers la droite
    // seulement.
    v = depuisLaGauche
        ? v.clamp(0.0, _voisine == null ? 0.2 : 1.0)
        : v.clamp(_voisine == null ? -0.2 : -1.0, 0.0);
    _decalage.value = v;
  }

  void _fin(DragEndDetails details) {
    final depuisLaGauche = _depuisLaGauche;
    _depuisLaGauche = null;
    if (depuisLaGauche == null) return;
    final vitesse = (details.primaryVelocity ?? 0) / _largeur;
    final v = _decalage.value;
    final voisine = _voisine;
    final versLaVoisine = depuisLaGauche ? 1 : -1;
    final passe =
        voisine != null &&
        (v.abs() > _seuil ||
            vitesse * versLaVoisine > _vitesseSeuil / _largeur) &&
        vitesse * versLaVoisine > -_vitesseSeuil / _largeur;
    if (passe) {
      // La voisine devient la page posée, encore décalée : elle finit de
      // glisser jusqu'à sa place, l'ancienne la suit.
      final ancienne = _affichee;
      setState(() {
        _affichee = voisine;
        _voisine = ancienne;
      });
      _decalage.value = v - versLaVoisine;
      widget.onGlisse(voisine);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _decalage.value = 0;
      setState(() => _voisine = null);
      return;
    }
    _decalage.animateWith(
      SpringSimulation(_ressort, _decalage.value, 0, vitesse),
    );
  }

  Widget _bord({required bool gauche}) => Positioned(
    top: 0,
    bottom: 0,
    left: gauche ? 0 : null,
    right: gauche ? null : 0,
    width: TablOngletsGlissants.bord,
    // Translucide : un toucher près du bord arrive quand même à la page.
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _debut(gauche),
      onHorizontalDragUpdate: _suivre,
      onHorizontalDragEnd: _fin,
      onHorizontalDragCancel: () => _fin(DragEndDetails()),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _decalage,
      builder: (context, _) {
        final largeur = MediaQuery.sizeOf(context).width;
        final v = _decalage.value;
        final voisine = _voisine;
        return Stack(
          fit: StackFit.expand,
          children: [
            for (final (i, page) in widget.pages.indexed)
              Offstage(
                offstage: i != _affichee && i != voisine,
                child: Transform.translate(
                  offset: Offset(
                    i == _affichee
                        ? v * largeur
                        : voisine != null && i == voisine
                        ? (v + (voisine > _affichee ? 1 : -1)) * largeur
                        : 0,
                    0,
                  ),
                  child: page,
                ),
              ),
            if (!widget.sansGlissement.contains(_affichee)) ...[
              _bord(gauche: true),
              _bord(gauche: false),
            ],
          ],
        );
      },
    );
  }
}
