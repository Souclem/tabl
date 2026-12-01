import 'package:flutter/material.dart';

import 'tokens.dart';

/// Le menu de la fiche d'un restaurant garde le style de sa maquette
/// (artefact « Fiche Resto v36 », 2026-11-30) : le nom en Instrument
/// Serif, la cuisine en Geist Mono espacé, ce qui a été noté en serif
/// italique, et sa propre échelle pour la note. Hors de la charte, comme
/// la couverture du profil (docs/decisions.md, Carte et Explorer) : ces
/// styles sont définis ici, et nulle part ailleurs. Les couleurs restent
/// celles de la charte (`TablCouleurs`).
abstract final class TablMenuFicheStyles {
  /// Instrument Serif et Geist Mono, embarquées (voir `pubspec.yaml`).
  static const serif = 'InstrumentSerif';
  static const mono = 'GeistMono';

  /// « VÉGÉTARIEN · LIÈGE », au-dessus du nom.
  static const genre = TextStyle(
    fontFamily: mono,
    fontSize: 10.5,
    letterSpacing: 2.3,
    height: 1.3,
  );

  /// Le nom du restaurant.
  static const nom = TextStyle(
    fontFamily: serif,
    fontSize: 46,
    letterSpacing: -0.4,
    height: 1.02,
  );

  /// « 4,6 », la note en grand, et son « /5 ».
  static const note = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 60,
    fontWeight: FontWeight.w600,
    letterSpacing: -2.7,
    height: 1,
  );
  static const surCinq = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 20,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
    height: 1,
  );

  /// La note d'une catégorie (« 4,5 ») et son libellé (« Service »).
  static const noteCategorie = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.36,
    height: 1.2,
  );
  static const libelleCategorie = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 11.5,
    height: 1.3,
  );

  /// Ce qui a été noté (« Côte de porc »), en serif italique.
  static const plat = TextStyle(
    fontFamily: serif,
    fontStyle: FontStyle.italic,
    fontSize: 21,
    height: 1.1,
  );
}
