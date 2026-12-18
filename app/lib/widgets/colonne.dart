import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// Le contenu d'un écran, à la largeur où il se lit ([TablTokens
/// .largeurColonne] au plus), centré : sur un iPad, le Fil ou un profil ne
/// s'étirent pas d'un bord à l'autre. Sur un téléphone, rien ne change :
/// la marge est nulle et le contenu reçoit exactement la même place. La
/// carte, la caméra et les photos en plein écran n'en ont pas.
class TablColonne extends StatelessWidget {
  const TablColonne({
    super.key,
    required this.child,
    this.largeurMax = TablTokens.largeurColonne,
  });

  final Widget child;
  final double largeurMax;

  /// La marge de chaque côté pour une place de [largeur].
  static double marge(
    double largeur, [
    double max = TablTokens.largeurColonne,
  ]) => largeur.isFinite && largeur > max ? (largeur - max) / 2 : 0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      // Toujours le même arbre, marge nulle comprise : passer d'une
      // largeur à l'autre (iPad tourné, partage d'écran) ne recrée rien.
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: TablColonne.marge(contraintes.maxWidth, largeurMax),
        ),
        child: child,
      );
    },
  );
}
