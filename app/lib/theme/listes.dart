import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import 'tokens.dart';

/// Les images de l'onglet Listes (maquettes « Listes, les images »,
/// 2026-12-11, et « Tabl. · Listes », 2026-12-15) : les couleurs des
/// listes sans photo et les tailles des cartes, définies ici et nulle part
/// ailleurs. Les textes, eux, suivent la charte (la nuit sur une photo ou
/// une couleur).
abstract final class TablImagesListes {
  /// Une grande photo et deux petites, le nom dessous.
  static const couverture = 150.0;
  static const arrondiCouverture = 22.0;

  /// Entre les trois photos.
  static const joint = 2.0;

  /// Une ville, une cuisine : un carré, le nom posé dessus.
  static const tuile = 116.0;
  static const arrondiTuile = 20.0;
  static const ecart = 10.0;

  /// En haut d'une liste, sous la barre d'état.
  static const enTete = 200.0;

  /// La photo d'une adresse, dans une liste.
  static const photoAdresse = 80.0;
  static const arrondiPhotoAdresse = 14.0;

  /// Sous le nom d'une tuile : de quoi le lire sur n'importe quelle photo.
  static const voile = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [TablSurPhoto.voile, Color(0x0006080C)],
    stops: [0, 0.55],
  );

  /// Le même en haut, sous les boutons.
  static const voileHaut = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [TablSurPhoto.verreRond, Color(0x0006080C)],
    stops: [0, 0.5],
  );

  /// Les listes sans photo, comme la maquette « Tabl. · Listes »
  /// (2026-12-15) : une couleur chacune, chaude et sourde, le texte en
  /// ivoire dessus. Une rangée les prend dans l'ordre.
  static const couleurs = [
    Color(0xFFC0913A), // ocre
    Color(0xFFB4532F), // braise
    Color(0xFF7A4A64), // prune
    Color(0xFF3A3330), // encre
    Color(0xFF5F785A), // sauge
    Color(0xFF4C6C88), // ardoise
    Color(0xFFA35E58), // vieux rose
    Color(0xFF857646), // olive
  ];

  /// La couleur de la [rang]-ième carte d'une rangée, décalée de [depart]
  /// (les villes et les cuisines ne commencent pas par la même).
  static Color couleur(int rang, {int depart = 0}) =>
      couleurs[(rang + depart) % couleurs.length];

  /// Le relief d'une carte de couleur : un peu de lumière en haut, un
  /// peu d'ombre en bas.
  static const relief = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x24FFFFFF), Color(0x00FFFFFF), Color(0x29000000)],
    stops: [0, 0.45, 1],
  );

  /// Les listes automatiques (maquette « Tabl. · Listes », version
  /// « 01 · Slide », 2026-12-17) : un bloc sombre, l'interrupteur Par
  /// ville ⇄ Par cuisine, une ligne par ville ou par cuisine.
  static const fondAutomatiques = Color(0xFF1A1714);
  static const arrondiAutomatiques = 30.0;
  static const margeAutomatiques = 12.0;
  static const fondInterrupteur = Color(0x14FFFFFF);
  static const filetAutomatiques = Color(0x1AFFFFFF);
  static const ombreAutomatiques = BoxShadow(
    color: Color(0x381A1714),
    blurRadius: 34,
    offset: Offset(0, 16),
  );

  /// L'interrupteur glisse, les lignes changent de côté.
  static const dureeAutomatiques = Duration(milliseconds: 350);
  static const courbeAutomatiques = Cubic(0.2, 0.8, 0.2, 1);
}
