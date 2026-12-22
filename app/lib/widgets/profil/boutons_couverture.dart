import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/couverture.dart';
import '../../theme/tokens.dart';
import '../feuille_menu.dart';
import '../guide.dart';
import 'en_tete_profil.dart';

import '../../l10n/textes.dart';

/// La capsule posée en haut à droite de la couverture : « Ma carte » |
/// « ⋯ » sur mon profil, « Sa carte » seule sur celui d'un autre. Aux
/// couleurs de la couverture ([palette]) ; `null` : à celles de la page,
/// une fois la couverture rangée.
///
/// [onPlus] reçoit la place du « ⋯ » à l'écran, pour y poser son menu
/// ([ouvrirMenuAncre]) ; `null` : pas de « ⋯ ».
class TablBoutonsCouverture extends StatelessWidget {
  const TablBoutonsCouverture({
    super.key,
    this.onPlus,
    this.palette,
    this.onMaCarte,
    this.libelleCarte,
  });

  final PaletteCouverture? palette;
  final VoidCallback? onMaCarte;
  final ValueChanged<Rect>? onPlus;

  /// « Ma carte », « Sa carte ».
  final String? libelleCarte;

  /// Sa largeur avec les deux boutons, pour que le titre de la couverture
  /// s'arrête avant.
  static const largeur = 2 * _bouton + 1 + 2 * 4;

  /// Sa largeur avec un seul bouton.
  static const largeurSeule = _bouton + 2 * 4;
  static const _bouton = TablEnTeteProfil.hauteurBoutons;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final p = palette;
    final encre = p?.encre ?? c.texte;
    Widget bouton(
      String libelle,
      Widget icone,
      void Function(BuildContext) f,
    ) => Builder(
      builder: (contexte) => Tooltip(
        message: libelle,
        child: InkResponse(
          onTap: () => f(contexte),
          radius: _bouton / 2,
          child: SizedBox(
            width: _bouton,
            height: _bouton,
            child: Center(child: icone),
          ),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(_bouton / 2),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p?.boutonFond ?? c.texte.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(_bouton / 2),
            border: Border.all(
              color: p?.boutonContour ?? c.texte.withValues(alpha: 0.14),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onMaCarte != null)
                    TablCible(
                      id: 'ma-carte',
                      rayon: TablTokens.arrondiBouton,
                      marge: 3,
                      child: bouton(
                        (libelleCarte ?? tr.maCarte),
                        Icon(Icons.place_outlined, size: 19, color: encre),
                        (_) => onMaCarte!(),
                      ),
                    ),
                  if (onMaCarte != null && onPlus != null)
                    Container(
                      width: 1,
                      height: 16,
                      color: encre.withValues(alpha: 0.25),
                    ),
                  if (onPlus case final plus?)
                    bouton(
                      tr.plus,
                      Icon(Icons.more_horiz_rounded, size: 22, color: encre),
                      (contexte) {
                        final boite = contexte.findRenderObject()! as RenderBox;
                        plus(boite.localToGlobal(Offset.zero) & boite.size);
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Un petit menu posé juste sous [ancre] (le bouton qui l'ouvre), aligné
/// sur son bord droit : il s'ouvre depuis ce coin. Rend la valeur de
/// l'option touchée, ou `null` si l'on touche à côté.
Future<T?> ouvrirMenuAncre<T>(
  BuildContext context, {
  required Rect ancre,
  required List<OptionFeuilleMenu<T>> options,
}) => Navigator.of(context).push(_RouteMenu<T>(ancre, options));

class _RouteMenu<T> extends PopupRoute<T> {
  _RouteMenu(this.ancre, this.options);

  final Rect ancre;
  final List<OptionFeuilleMenu<T>> options;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => tr.fermer;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final c = TablCouleurs.of(context);
    final largeurEcran = MediaQuery.sizeOf(context).width;
    final a = CurvedAnimation(
      parent: animation,
      curve: const Cubic(0.2, 0.9, 0.25, 1),
      reverseCurve: Curves.easeIn,
    );
    return Stack(
      children: [
        Positioned(
          top: ancre.bottom + 6,
          right: largeurEcran - ancre.right - 4,
          // 256 px, ou ce qu'il faut pour lire l'option la plus longue
          // (« Personnaliser ma couverture » s'y coupait).
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: 256,
              maxWidth: largeurEcran - 2 * TablTokens.margeEcran,
            ),
            child: IntrinsicWidth(
              child: FadeTransition(
                opacity: a,
                child: ScaleTransition(
                  alignment: Alignment.topRight,
                  scale: Tween(begin: 0.97, end: 1.0).animate(a),
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.03),
                      end: Offset.zero,
                    ).animate(a),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: c.plein,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: c.ombreFlottant,
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < options.length; i++) ...[
                              if (i > 0)
                                Container(
                                  height: 1,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 2,
                                  ),
                                  color: c.trait,
                                ),
                              _Option(
                                option: options[i],
                                onPresse: () => Navigator.of(
                                  context,
                                ).pop(options[i].valeur),
                              ),
                            ],
                          ],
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

class _Option<T> extends StatelessWidget {
  const _Option({required this.option, required this.onPresse});

  final OptionFeuilleMenu<T> option;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final couleur = option.destructive ? c.erreur : c.texte;
    return InkWell(
      onTap: onPresse,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              if (option.icone != null) ...[
                Icon(
                  option.icone,
                  size: 18,
                  color: option.destructive ? c.erreur : c.accentTexte,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  option.libelle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: c.corps.copyWith(
                    color: couleur,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
