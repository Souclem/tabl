import 'package:flutter/painting.dart';

import 'tokens.dart';

/// Les encarts du Fil gardent le style de leur maquette (« Tabl. - Fil
/// 14 Scenarios », 2026-12-01) : des cartes pleines, jaunes, noires ou
/// crème, cerclées d'un contour sombre décalé ; les titres en Archivo
/// resserrée, en capitales ; les petites étiquettes en Geist Mono
/// espacé. Hors de la charte, comme la couverture du profil
/// (docs/decisions.md, Feed) : ces couleurs et ces styles sont définis
/// ici, et nulle part ailleurs.
abstract final class TablEncartsFil {
  // --- Couleurs de la maquette ----------------------------------------

  static const jaune = Color(0xFFE9B949);
  static const noir = Color(0xFF121212);
  static const creme = Color(0xFFF1EBDF);
  static const or = Color(0xFFD9AC67);
  static const rouge = Color(0xFFC8372D);

  /// Le nombre de personnes sous une marche du podium.
  static const brique = Color(0xFF8E2A1E);

  /// Le contour, le texte sur le jaune et le crème, les marches.
  static const encre = Color(0xFF17140F);

  /// Sur le noir : le texte doux (crème à 65 %), le filet (85 %), le
  /// grand chiffre en creux (14 %), le fond d'un bouton rond (12 %).
  static const cremeDoux = Color(0xA6F1EBDF);
  static const filetClair = Color(0xD9F1EBDF);
  static const cremeFantome = Color(0x24F1EBDF);
  static const fondBoutonSombre = Color(0x1FF1EBDF);

  // --- Formes ----------------------------------------------------------

  static const rayon = 24.0;

  /// Le contour : son épaisseur, et l'écart qui le sépare de la carte.
  static const contour = 2.0;
  static const ecartContour = 3.0;

  /// Autour de la carte, contour compris : la carte à 19 px des bords
  /// (3 de plus que la photo d'une publication, le contour déborde à
  /// peine) et à 30 px des publications, comme dans la maquette.
  static const marge = EdgeInsets.fromLTRB(14, 1, 14, 25);

  static const rembourrage = 18.0;

  /// Les vignettes (photo d'un restaurant) et leurs coins.
  static const vignette = 54.0;
  static const vignettePetite = 50.0;
  static const rayonVignette = 10.0;

  /// Les boutons en pilule (« Voir ») et ronds (« + »).
  static const hauteurBouton = 36.0;

  // --- Textes ----------------------------------------------------------

  static const archivo = 'Archivo';
  static const mono = 'GeistMono';

  /// Petites capitales espacées (« TOP 3 DU FIL », « NOVEMBRE »).
  static TextStyle etiquette(Color couleur, {double taille = 11}) => TextStyle(
    fontFamily: mono,
    fontSize: taille,
    letterSpacing: taille * 0.16,
    fontWeight: FontWeight.w500,
    fontVariations: const [FontVariation('wght', 500)],
    height: 1.2,
    color: couleur,
  );

  /// Archivo resserrée, en capitales : titres, noms, chiffres.
  static TextStyle titre(
    double taille,
    Color couleur, {
    double graisse = 850,
    double hauteur = 0.9,
  }) => TextStyle(
    fontFamily: archivo,
    fontSize: taille,
    height: hauteur,
    color: couleur,
    fontVariations: [
      FontVariation('wght', graisse),
      const FontVariation('wdth', 66),
    ],
  );

  /// Le chiffre en creux, derrière la ville : seulement son contour.
  static TextStyle chiffreEnCreux(double taille) => TextStyle(
    fontFamily: archivo,
    fontSize: taille,
    height: 1,
    fontVariations: const [
      FontVariation('wght', 900),
      FontVariation('wdth', 66),
    ],
    foreground: Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = cremeFantome,
  );

  /// Les phrases.
  static TextStyle texte(Color couleur, {double taille = 13.5}) => TextStyle(
    fontFamily: TablTokens.police,
    fontSize: taille,
    height: 1.4,
    color: couleur,
  );

  /// Le libellé d'un bouton en pilule.
  static TextStyle bouton(Color couleur) => TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    color: couleur,
  );
}
