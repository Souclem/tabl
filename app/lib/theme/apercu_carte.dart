import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Un restaurant sur la carte de l'Explorer garde le style de sa maquette
/// (artefact « Restaurant Experience Lab », variante 40a « Du moins au
/// plus utile », 2026-12-01) : ses couleurs, ses tailles et ses gestes,
/// au point près. Hors de la charte, comme la couverture du profil
/// (docs/decisions.md, Carte et Explorer) : ces valeurs sont définies ici,
/// et nulle part ailleurs. Les lignes des listes (celle de l'Explorer, les
/// listes du profil) reprennent les mêmes, en plus petit.
///
/// La maquette est de jour ; la nuit, les mêmes rôles prennent les
/// couleurs de la charte.
class TablApercuCarte {
  const TablApercuCarte._({
    required this.fond,
    required this.encre,
    required this.discret,
    required this.pastille,
    required this.surEncre,
    required this.or,
    required this.poignee,
    required this.ombre,
  });

  factory TablApercuCarte.of(BuildContext context) {
    final c = TablCouleurs.of(context);
    if (!c.estSombre) return jour;
    return TablApercuCarte._(
      fond: c.plein,
      encre: c.texte,
      discret: c.texteDetail,
      pastille: c.bord,
      surEncre: c.surTexte,
      or: c.accentTexte,
      poignee: c.bordFort,
      ombre: c.matiere.ombre.withValues(alpha: 0.5),
    );
  }

  /// Les couleurs de la maquette.
  static const jour = TablApercuCarte._(
    fond: Color(0xFFFFFDF8),
    encre: Color(0xFF15120F),
    discret: Color(0xFF6E675D),
    pastille: Color(0xFFF3EEE6),
    surEncre: Color(0xFFF4EFE6),
    or: Color(0xFFF2C46B),
    poignee: Color(0x3315120F),
    ombre: Color(0x2E15120F),
  );

  /// La feuille, et l'anneau qui sépare deux visages.
  final Color fond;

  /// Les noms, la note, le bouton « Ouvrir la fiche ».
  final Color encre;

  /// Sous le nom, « /5 », « Note 2026 ».
  final Color discret;

  /// Le fond d'un bouton, et d'une ligne de liste.
  final Color pastille;

  /// Le texte posé sur [encre], et son chevron (ou son signet gardé).
  final Color surEncre;
  final Color or;

  final Color poignee;
  final Color ombre;

  // --- La feuille -------------------------------------------------------

  /// Elle flotte : 8 points de carte autour, des coins de 32.
  static const marge = 8.0;
  static const arrondi = 32.0;

  /// Entrouverte, poignée comprise.
  static const hauteur = 230.0;
  static const hauteurPoignee = 26.0;
  static const rembourrage = EdgeInsets.fromLTRB(16, 2, 16, 16);

  /// Entre le nom, les visages et les boutons.
  static const ecart = 14.0;

  /// Elle monte et descend ainsi.
  static const duree = Duration(milliseconds: 550);
  static const courbe = Cubic(0.2, 0.9, 0.25, 1);

  /// Un bouton change de couleur en ce temps-là (le signet gardé).
  static const dureeCouleur = Duration(milliseconds: 250);

  List<BoxShadow> get ombres => [
    BoxShadow(color: ombre, offset: const Offset(0, -6), blurRadius: 30),
  ];

  /// Glissée vers le haut d'autant (ou vivement), elle ouvre la fiche du
  /// restaurant ; vers le bas, elle se cache.
  static const seuilMonter = 48.0;
  static const seuilCacher = 72.0;

  // --- La carte et la liste (piste C, 2026-12-22) -----------------------

  /// Le bouton « Liste » (dans la liste, « Carte ») qui flotte au-dessus
  /// de la barre de navigation, et l'air autour de lui.
  static const hauteurBoutonVue = 46.0;
  static const ecartBoutonVue = 10.0;

  List<BoxShadow> get ombreBouton => [
    BoxShadow(color: ombre, offset: const Offset(0, 8), blurRadius: 20),
  ];

  /// Entre deux lignes de la liste.
  static const ecartLignes = 10.0;

  /// La fiche posée en feuille : son bouton « Fermer ».
  static const boutonFermer = 36.0;

  // --- Les visages ------------------------------------------------------

  static const visage = 30.0;

  /// Chacun mord d'autant sur le précédent ; l'anneau déborde autour.
  static const chevauchement = 8.0;
  static const anneau = 2.0;

  // --- Les boutons, du moins au plus utile ------------------------------

  static const boutonProposer = 44.0;
  static const boutonItineraire = 48.0;
  static const boutonGarder = 56.0;
  static const contourGarder = 1.5;
  static const ecartBoutons = 8.0;

  // --- Une ligne d'une liste (l'Explorer, les listes) --------------------

  static const arrondiTuile = 20.0;
  static const visageTuile = 24.0;

  // --- Les textes -------------------------------------------------------

  /// La police de l'app à la place de Satoshi, celle de la maquette : sa
  /// licence ne permet pas de la déposer dans un dépôt public. Ses graisses
  /// 800 et 900 deviennent 700, sa 700 devient 600.
  static const police = TablTokens.police;

  static TextStyle _texte(
    double taille,
    FontWeight graisse,
    Color couleur, {
    double hauteur = 1.35,
    double espace = 0,
  }) => TextStyle(
    fontFamily: police,
    fontSize: taille,
    fontWeight: graisse,
    // Comme en CSS : un espacement en part de la taille, et l'interligne
    // partagé entre le dessus et le dessous.
    letterSpacing: taille * espace,
    height: hauteur,
    leadingDistribution: TextLeadingDistribution.even,
    color: couleur,
  );

  TextStyle get nom =>
      _texte(21, FontWeight.w700, encre, hauteur: 1.1, espace: -0.02);
  TextStyle get detail => _texte(13, FontWeight.w600, discret);
  // -0,05 en Satoshi : la virgule y touche moins le chiffre.
  TextStyle get note =>
      _texte(34, FontWeight.w700, encre, hauteur: 0.9, espace: -0.03);
  TextStyle get surCinq => _texte(14, FontWeight.w600, discret);
  TextStyle get titreNote => _texte(11, FontWeight.w600, discret);
  TextStyle get qui => _texte(13.5, FontWeight.w600, encre);
  TextStyle get distance => _texte(12.5, FontWeight.w700, encre);
  TextStyle get ouvrir => _texte(15.5, FontWeight.w700, surEncre);
  TextStyle get boutonVue => _texte(15, FontWeight.w600, surEncre, hauteur: 1);

  /// L'en-tête de la fiche posée en feuille.
  TextStyle get nomFeuille =>
      _texte(18, FontWeight.w700, encre, hauteur: 1.2, espace: -0.017);

  TextStyle get nomTuile =>
      _texte(16, FontWeight.w700, encre, hauteur: 1.1, espace: -0.02);
  TextStyle get detailTuile => _texte(12, FontWeight.w600, discret);
  TextStyle get quiTuile => _texte(11.5, FontWeight.w600, encre);
  TextStyle get noteTuile =>
      _texte(26, FontWeight.w700, encre, hauteur: 0.9, espace: -0.03);
  TextStyle get surCinqTuile => _texte(11.5, FontWeight.w600, discret);
}
