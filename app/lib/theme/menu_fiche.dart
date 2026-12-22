import 'package:flutter/material.dart';

import 'tokens.dart';

/// Le menu de la fiche d'un restaurant garde le style de sa maquette
/// (artefact « Fiche Resto v36 », 2026-11-30) : le nom en Instrument
/// Serif, la cuisine en Geist Mono espacé, ce qui a été noté en serif
/// italique, et sa propre échelle pour la note. De même pour ce que la
/// maquette « 39a » (2026-12-01) y ajoute : les proches, le classement et
/// son bloc d'or, le formulaire. Hors de la charte, comme la couverture du
/// profil (docs/decisions.md, Carte et Explorer) : ces styles et cet or
/// sont définis ici, et nulle part ailleurs. Les autres couleurs restent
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

  // --- Ce qu'ajoute la maquette « 39a » ------------------------------------

  /// « 12 » (proches), et le nombre de visites d'une ligne du classement.
  static const compte = TextStyle(fontFamily: serif, fontSize: 28, height: 1);
  static const fois = TextStyle(fontFamily: serif, fontSize: 26, height: 1);

  /// Le bloc d'or : « ICI, C'EST CHEZ », le nom, ses visites.
  static const chez = TextStyle(
    fontFamily: mono,
    fontSize: 9.5,
    letterSpacing: 2.1,
    height: 1.3,
    color: or,
  );
  static const nomRoi = TextStyle(
    fontFamily: serif,
    fontSize: 36,
    height: 1.05,
    color: ivoire,
  );
  static const detailRoi = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 12,
    height: 1.3,
    color: ivoireDoux,
  );
  static const foisRoi = TextStyle(
    fontFamily: serif,
    fontSize: 42,
    height: 1,
    color: or,
  );
  static const visites = TextStyle(
    fontFamily: mono,
    fontSize: 9,
    letterSpacing: 1.6,
    height: 1.3,
    color: ivoireDoux,
  );
  static const numeroUn = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    height: 1,
    color: encre,
  );

  /// Sous le nom d'une ligne : « 65e · Top 5 % ».
  static const place = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// « 1 sur 2 », en tête du formulaire, et sa question.
  static const etape = TextStyle(fontFamily: mono, fontSize: 12, height: 1.3);
  static const question = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.44,
    height: 1.15,
  );

  /// « €€ », le prix du restaurant, et sous une tuile du formulaire.
  static const prix = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: 1,
    height: 1,
  );

  /// Sous l'icône d'une info (« Terrasse »).
  static const info = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// Dans le rond d'une info sans icône (« HALAL »).
  static const motInfo = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 8.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
    height: 1,
  );

  // --- « Découvert par », et les badges (maquette du 2026-12-02) ---------

  /// La ligne sous le nom : « Découvert par Julie · mars 2026 ».
  static const decouverte = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Le texte sur les arcs d'un badge (« MIEUX NOTÉ » en haut, « VOS
  /// ABONNEMENTS » en bas, plus petit), à l'échelle d'un badge de 100 :
  /// le widget le met à sa taille.
  static const arcBadge = TextStyle(
    fontFamily: mono,
    fontSize: 10.6,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.9,
    height: 1,
  );
  static const arcBasBadge = TextStyle(
    fontFamily: mono,
    fontSize: 9.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.6,
    height: 1,
  );

  /// Au centre d'un badge : « TOP » au-dessus, « 3 » en grand, « /6 » à
  /// côté.
  static const avantBadge = TextStyle(
    fontFamily: mono,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.8,
    height: 1,
  );
  static const grandBadge = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 34,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.6,
    height: 1,
  );
  static const apresBadge = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1,
  );

  /// L'or d'un badge « On y revient » sur le menu clair : ses traits, et
  /// son texte, plus sombre pour rester lisible.
  static const orTraitBadge = Color(0xFFC99A3A);
  static const orTexteBadge = Color(0xFF8A6420);

  /// L'or des habitués, et le bloc de nuit où il brille : les mêmes le jour
  /// et la nuit.
  static const anneau = Color(0xFFE2B43B);
  static const or = Color(0xFFE6C373);
  static const orClair = Color(0xFFFFF1C9);
  static const orSombre = Color(0xFFB8892E);
  static const orSurEncre = Color(0xFFF2C46B);
  static const encre = Color(0xFF15120F);
  static const ivoire = Color(0xFFF4EFE6);
  static const ivoireDoux = Color(0x9EF4EFE6);
  static const blocHaut = Color(0xFF221D17);
  static const blocBas = Color(0xFF14110E);
  static const bordBloc = Color(0x40E6C373);
  static const lueur = Color(0x73F2C46B);
  static const sansLueur = Color(0x00F2C46B);

  /// La coche d'une info vue.
  static const coche = Color(0xFF3F7A3A);
  static const surCoche = Color(0xFFFFFFFF);

  /// Le fond du panneau des notes : le papier, éclairci en haut à gauche,
  /// qui se réchauffe d'un soupçon de braise en bas à droite ; la nuit, le
  /// même voile d'ivoire, teinté de braise vers le bas.
  static LinearGradient degradePanneau(TablCouleurs c) {
    final base = c.estSombre ? c.bordFin : c.fond;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.alphaBlend(
          c.plein.withValues(alpha: c.estSombre ? 0.04 : 0.8),
          base,
        ),
        base,
        Color.alphaBlend(
          c.accent.withValues(alpha: c.estSombre ? 0.12 : 0.15),
          base,
        ),
      ],
      stops: const [0, 0.45, 1],
    );
  }
}
