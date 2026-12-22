import 'package:flutter/material.dart';

import '../../theme/apercu_carte.dart';
import '../../theme/tokens.dart';

import '../../l10n/textes.dart';

/// La fiche d'un restaurant posée sur la carte de l'Explorer, en feuille
/// (maquette « Explorer, carte et liste », piste C, 2026-12-22) : un
/// en-tête — la poignée, le nom, [detail] (cuisine · quartier · distance)
/// et « Fermer » —, puis la fiche elle-même ([child]), ses avis et qui y
/// est allé.
///
/// Glissée vers le bas, elle se ferme (c'est sa route qui s'en charge) ;
/// glissée vers la droite, de n'importe où, aussi ([onFermer]), comme une
/// page.
///
/// Composant pur.
class TablFeuilleFiche extends StatefulWidget {
  const TablFeuilleFiche({
    super.key,
    required this.nom,
    required this.detail,
    required this.onFermer,
    required this.child,
  });

  final String nom;
  final String detail;
  final VoidCallback onFermer;
  final Widget child;

  @override
  State<TablFeuilleFiche> createState() => _TablFeuilleFicheState();
}

class _TablFeuilleFicheState extends State<TablFeuilleFiche>
    with SingleTickerProviderStateMixin {
  /// Où le doigt l'a poussée vers la droite.
  late final _dx = AnimationController.unbounded(vsync: this);
  double _largeur = 390;

  @override
  void dispose() {
    _dx.dispose();
    super.dispose();
  }

  void _glisser(DragUpdateDetails d) =>
      _dx.value = (_dx.value + d.delta.dx).clamp(0, _largeur);

  Future<void> _lacher(DragEndDetails d) async {
    final vitesse = d.primaryVelocity ?? 0;
    if (_dx.value > _largeur * 0.3 || vitesse > 600) {
      await _dx.animateTo(
        _largeur,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeIn,
      );
      if (mounted) widget.onFermer();
      return;
    }
    await _dx.animateTo(
      0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    const arrondi = BorderRadius.vertical(
      top: Radius.circular(TablApercuCarte.arrondi),
    );
    return LayoutBuilder(
      builder: (context, contraintes) {
        _largeur = contraintes.maxWidth;
        return GestureDetector(
          onHorizontalDragStart: (_) => _dx.stop(),
          onHorizontalDragUpdate: _glisser,
          onHorizontalDragEnd: _lacher,
          child: AnimatedBuilder(
            animation: _dx,
            builder: (context, enfant) => Transform.translate(
              offset: Offset(_dx.value, 0),
              child: enfant,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                TablApercuCarte.marge,
                TablTokens.espaceS,
                TablApercuCarte.marge,
                0,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: a.fond,
                  borderRadius: arrondi,
                  boxShadow: a.ombres,
                ),
                child: ClipRRect(
                  borderRadius: arrondi,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _EnTete(
                        nom: widget.nom,
                        detail: widget.detail,
                        onFermer: widget.onFermer,
                      ),
                      Expanded(child: widget.child),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EnTete extends StatelessWidget {
  const _EnTete({
    required this.nom,
    required this.detail,
    required this.onFermer,
  });

  final String nom;
  final String detail;
  final VoidCallback onFermer;

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: a.fond,
        border: Border(bottom: BorderSide(color: a.pastille)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: TablApercuCarte.hauteurPoignee,
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    color: a.poignee,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nom,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: a.nomFeuille,
                      ),
                      if (detail.isNotEmpty)
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: a.detail,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  container: true,
                  button: true,
                  label: tr.fermer,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: onFermer,
                    child: Container(
                      width: TablApercuCarte.boutonFermer,
                      height: TablApercuCarte.boutonFermer,
                      decoration: BoxDecoration(
                        color: a.pastille,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: a.encre,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
