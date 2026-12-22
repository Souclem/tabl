import 'package:flutter/painting.dart';

import 'tokens.dart';

/// L'étiquette blanche d'une publication, sous sa photo, et le halo de la
/// photo derrière elle, d'après la maquette « Nouvelle étiquette de
/// publication » (2026-12-07). Ses mesures et ses tailles de texte vivent
/// ici, et nulle part ailleurs ; ses couleurs viennent de la charte (elle
/// suit donc la nuit).
abstract final class TablEtiquette {
  // --- La forme ---------------------------------------------------------

  /// L'étiquette remonte de cette hauteur sur la photo…
  static const chevauchement = 46.0;

  /// … et rentre de cette largeur de chaque côté.
  static const retrait = 2.0;

  static const rayon = 22.0;
  static const rembourrage = EdgeInsets.fromLTRB(8, 8, 8, 4);

  /// Elle se détache à peine du fond : une ombre fine, puis une ombre
  /// large et douce.
  /// Son fond : un beige clair un peu transparent, qui laisse passer le
  /// halo de la photo (essai du 2026-12-22 ; avant, le blanc plein,
  /// `c.plein`). Fait du papier, de son trait et d'une pointe de braise.
  static Color fond(TablCouleurs c) {
    if (c.estSombre) return c.plein.withValues(alpha: 0.85);
    final beige = Color.alphaBlend(
      c.accent.withValues(alpha: 0.05),
      Color.alphaBlend(c.trait.withValues(alpha: 0.3), c.fond),
    );
    return beige.withValues(alpha: 0.8);
  }

  static List<BoxShadow> ombre(TablCouleurs c) => [
    BoxShadow(
      color: c.matiere.ombre.withValues(alpha: c.estSombre ? 0.2 : 0.04),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
    BoxShadow(
      color: c.matiere.ombre.withValues(alpha: c.estSombre ? 0.4 : 0.1),
      blurRadius: 32,
      offset: const Offset(0, 12),
    ),
  ];

  /// Le filet sous le nom et la ville.
  static const filet = 0.5;

  // --- La ligne du nom --------------------------------------------------

  /// Le nom, en petites capitales espacées.
  static TextStyle nom(TablCouleurs c) => TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.4,
    height: 1.1,
    color: c.texte,
  );

  static const chevron = 13.0;

  /// Le signet, en haut à droite : l'icône, et la zone qu'on touche.
  static const signet = 20.0;
  static const zoneSignet = Size(40, 44);

  /// Le nom laisse cette place de chaque côté : il reste centré, à
  /// l'écart du signet.
  static const margeNom = 56.0;

  /// La ville, sous le nom, avec son épingle.
  static TextStyle ville(TablCouleurs c) => TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 12.5,
    height: 1.2,
    color: c.texteDetail,
  );

  static const epingle = 13.0;
  static const hauteurVille = 24.0;

  /// « Où était-ce ? » en pointillé, à la place du nom, sur un moment
  /// publié sans restaurant (son auteur seul le voit).
  static TextStyle ouEtaitCe(TablCouleurs c) => TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: c.texte,
  );
  static const hauteurOuEtaitCe = 32.0;
  static const epaisseurPointilles = 1.2;

  // --- Les gestes, devant le mot (maquette I, 2026-12-22) --------------

  /// La hauteur d'un geste (le cœur, la bulle) : ce qu'on touche.
  static const hauteurCapsule = 40.0;

  /// Les gestes débordent un peu à gauche du texte : le cœur s'aligne
  /// sur le bord des commentaires.
  static const debordGestes = 8.0;

  /// Les gestes remontent et le mot descend, pour que la première ligne
  /// du mot passe au milieu des gestes.
  static const remonteGestes = 6.0;
  static const descenteMot = 4.0;

  /// Le fond gris d'une capsule (les reflets qui attendent).
  static Color capsule(TablCouleurs c) =>
      c.texte.withValues(alpha: c.estSombre ? 0.12 : 0.06);

  /// Le cœur, tant que je n'ai pas réagi ; puis mon émoji à sa place.
  static const coeurReaction = 22.0;
  static const emojiReaction = 19.0;

  /// Un nombre à côté d'un geste (les réactions, les commentaires).
  static TextStyle compte(TablCouleurs c) => TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: c.texteDetail,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Le nombre des réactions quand j'ai réagi : en braise.
  static TextStyle compteFait(TablCouleurs c) =>
      compte(c).copyWith(color: c.accentTexte, fontWeight: FontWeight.w600);

  static const bulle = 20.0;

  // --- Le texte : le mot de l'auteur, puis les derniers commentaires ----

  static TextStyle texte(TablCouleurs c) => TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 14,
    height: 1.38,
    color: c.texte,
  );

  /// « plus », au bout du mot coupé.
  static TextStyle plus(TablCouleurs c) =>
      texte(c).copyWith(color: c.texteIndication);

  static const lignesMot = 2;
  static const margeTexte = EdgeInsets.fromLTRB(10, 6, 10, 6);

  /// Le cœur d'un commentaire : l'icône, et la zone qu'on touche.
  static const coeur = 18.0;
  static const zoneCoeur = Size(36, 32);

  // --- Le halo : la photo, floutée, qui déborde derrière elle -----------

  static const debordHalo = 18.0;

  /// Le halo commence et finit un peu en retrait du haut et du bas de la
  /// photo (en part de sa hauteur), et s'y estompe : il s'arrête avant la
  /// publication d'avant et celle d'après.
  static const retraitHalo = 0.06;
  static const fonduHalo = [0.0, 0.22, 0.78, 1.0];
  static const flouHalo = 16.0;
  static const saturationHalo = 1.5;
  static const opaciteHalo = 0.6;
  static const rayonHalo = 40.0;

  /// En faisant défiler les photos, le halo passe à la suivante en fondu.
  static const dureeHalo = Duration(milliseconds: 300);

  /// Le halo n'a pas besoin de détails : la photo y est décodée toute
  /// petite.
  static const largeurHalo = 64;
}
