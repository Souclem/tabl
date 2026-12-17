import 'package:flutter/animation.dart';

/// Les interrupteurs des Réglages (Clair ⇄ Sombre, profil privé), d'après
/// l'animation du « dark mode toggle » de Matteo (2026-12-17), habillés de
/// la charte : une piste plate de la couleur des pastilles, une pastille
/// pleine qui glisse (l'encre, comme une puce choisie), l'éclipse cerclée
/// de l'accent. Leurs couleurs viennent de `TablCouleurs` ; ici, leurs
/// tailles et leurs temps.
abstract final class TablInterrupteurApparenceStyle {
  static const largeur = 100.0;
  static const hauteur = 46.0;

  /// Entre la piste et la pastille.
  static const marge = 4.0;
  static const largeurPastille = 54.0;
  static const hauteurPastille = 38.0;

  /// Le soleil, la lune, le cadenas : leur rayon dans la pastille, puis
  /// de côté.
  static const rayonIcone = 8.5;
  static const rayonIconeDeCote = 6.5;

  /// La pastille glisse, s'arrête au milieu (l'éclipse), repart.
  static const duree = Duration(milliseconds: 950);
  static const courbe = Curves.easeInOutCubic;

  /// Le thème bascule quand l'éclipse est faite : la lumière (ou la nuit)
  /// part alors de l'interrupteur et gagne tout l'écran.
  static const attenteBascule = Duration(milliseconds: 420);
  static const dureeBascule = Duration(milliseconds: 780);
}
