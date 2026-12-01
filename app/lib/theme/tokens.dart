import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// Les valeurs du design de Tabl, d'après la charte (`docs/charte_verre.md`).
//
// Une seule source : aucune couleur, taille ou espacement n'est écrit en dur
// ailleurs. Pour changer l'allure de toute l'app, c'est ici :
// - la charte choisie (un fond et un accent) : [TablCharte] ;
// - les valeurs d'un fond ou d'un accent : [TablMatiere], [TablTeinte] ;
// - les tailles, arrondis et styles de texte : [TablTokens].

/// La charte de l'application : un fond et un accent.
///
/// Changer l'une de ces deux lignes change toute l'app (par exemple
/// `TablMatiere.nuit` et `TablTeinte.bleu` pour « Nuit · Bleu »).
abstract final class TablCharte {
  static const matiere = TablMatiere.papier;
  static const teinte = TablTeinte.braise;
}

/// Les couleurs de tout ce qui est posé sur une photo (la caméra, la
/// finalisation, les gestes d'un moment, une couverture) : la nuit, quelle
/// que soit la charte, pour rester lisible sur n'importe quelle image.
/// Dans un widget, on préfère envelopper la zone dans `TablNuit` et lire
/// `TablCouleurs.of(context)` ; ces constantes servent là où il faut une
/// valeur constante.
abstract final class TablSurPhoto {
  static const ivoire = Color(0xFFF5F0E8);
  static const ivoire80 = Color(0xCCF5F0E8);
  static const ivoire66 = Color(0xA8F5F0E8);
  static const ivoire50 = Color(0x80F5F0E8);
  static const ivoire26 = Color(0x42F5F0E8);
  static const ivoire18 = Color(0x2EF5F0E8);
  static const ivoire12 = Color(0x1FF5F0E8);
  static const ivoire08 = Color(0x14F5F0E8);

  /// Le texte posé sur l'ivoire ou sur un accent clair ; la teinte du verre.
  static const encre = Color(0xFF07111F);

  /// La teinte du verre sombre (36 %), posée sur le flou.
  static const verre = Color(0x5C07111F);

  /// Le voile posé sur la photo derrière une feuille (22 %).
  static const voileFeuille = Color(0x3807111F);

  /// Un rond de verre de 44 px, un peu plus sombre (45 %).
  static const verreRond = Color(0x7306080C);

  /// « Où et quand » hors restaurant : le verre se réchauffe.
  static const verreChaud = Color(0xB82E1E10);

  /// Le voile posé sur une photo pour lire le texte (80 %, jusqu'à 0).
  static const voile = Color(0xCC06080C);

  /// Le noir derrière une photo en plein écran (une visionneuse).
  static const fondVisionneuse = Color(0xFF000000);

  /// Supprimer, sur une photo : un corail clair, lisible sur le sombre.
  static const erreur = Color(0xFFF0B4A0);

  /// La corbeille survolée, sur une photo.
  static const erreurFond = Color(0xE07B2F1D);

  /// L'ombre portée de ce qui est posé sur une photo sans fond (texte,
  /// icône) : elle seule le rend lisible sur une image claire.
  static const ombre = Color(0x8C000000);

  /// L'ombre portée d'un texte posé sur une photo.
  static const ombreTexte = [Shadow(blurRadius: 10, color: ombre)];
}

/// Un fond de charte : la nuit ou le papier, avec ses surfaces, ses textes,
/// ses bords et son verre.
@immutable
class TablMatiere {
  const TablMatiere._({
    required this.sombre,
    required this.fond,
    required this.fondLueur,
    required this.pleinBas,
    required this.plein,
    required this.pleinChaud,
    required this.trait,
    required this.texte,
    required this.texteDoux,
    required this.texteDetail,
    required this.texteIndication,
    required this.texteEteint,
    required this.bordFort,
    required this.bord,
    required this.bordFin,
    required this.surTexte,
    required this.erreur,
    required this.verreFond,
    required this.verreNav,
    required this.bordVerre,
    required this.verreBarreHaut,
    required this.verreBarreBas,
    required this.voileHaut,
    required this.reflet,
    required this.ombre,
  });

  final bool sombre;
  final Color fond;
  final Color fondLueur;
  final Color pleinBas;
  final Color plein;

  /// Le papier chaud des cartes de l'Explorer, sous la teinte de l'accent
  /// (voir `TablCouleurs.tuileChaude`).
  final Color pleinChaud;
  final Color trait;
  final Color texte;
  final Color texteDoux;
  final Color texteDetail;
  final Color texteIndication;
  final Color texteEteint;
  final Color bordFort;
  final Color bord;
  final Color bordFin;
  final Color surTexte;
  final Color erreur;
  final Color verreFond;
  final Color verreNav;
  final Color bordVerre;
  final Color verreBarreHaut;
  final Color verreBarreBas;
  final Color voileHaut;

  /// Le reflet d'un trait de lumière en haut du verre (la barre de
  /// navigation).
  final Color reflet;

  /// La couleur des ombres (noir la nuit, encre légère le jour).
  final Color ombre;

  static const nuit = TablMatiere._(
    sombre: true,
    fond: Color(0xFF06080C),
    fondLueur: Color(0xFF2E1E10),
    pleinBas: Color(0xFF110F0C),
    plein: Color(0xFF221C17),
    pleinChaud: Color(0xFF231C16),
    trait: Color(0xFF3A322A),
    texte: TablSurPhoto.ivoire,
    texteDoux: TablSurPhoto.ivoire80,
    texteDetail: TablSurPhoto.ivoire66,
    texteIndication: TablSurPhoto.ivoire50,
    texteEteint: TablSurPhoto.ivoire26,
    bordFort: TablSurPhoto.ivoire18,
    bord: TablSurPhoto.ivoire12,
    bordFin: TablSurPhoto.ivoire08,
    surTexte: TablSurPhoto.encre,
    erreur: Color(0xFFE0685C),
    verreFond: TablSurPhoto.verre,
    verreNav: TablSurPhoto.verreRond,
    bordVerre: TablSurPhoto.ivoire12,
    verreBarreHaut: Color(0x801A1A1D),
    verreBarreBas: Color(0xB808090C),
    voileHaut: Color(0xCC06080C),
    reflet: Color(0x80FFFFFF),
    ombre: Color(0xFF000000),
  );

  static const papier = TablMatiere._(
    sombre: false,
    fond: Color(0xFFF6F3EE),
    fondLueur: Color(0xFFFFFFFF),
    pleinBas: Color(0xFFFFFFFF),
    plein: Color(0xFFFFFFFF),
    pleinChaud: Color(0xFFFFF9F1),
    trait: Color(0xFFDDD6CB),
    texte: Color(0xFF1A1714),
    texteDoux: Color(0xFF3D3832),
    texteDetail: Color(0xFF5B544C),
    texteIndication: Color(0xFF6A6259),
    texteEteint: Color(0x421A1714),
    bordFort: Color(0x2E1A1714),
    bord: Color(0x1C1A1714),
    bordFin: Color(0x121A1714),
    surTexte: Color(0xFFFFFFFF),
    erreur: Color(0xFFB3392E),
    verreFond: Color(0xA8FFFFFF),
    verreNav: Color(0xC2FFFFFF),
    bordVerre: Color(0x171A1714),
    verreBarreHaut: Color(0xD9FFFFFF),
    verreBarreBas: Color(0xE6F8F6F2),
    voileHaut: Color(0xE0F6F3EE),
    reflet: Color(0xCCFFFFFF),
    ombre: Color(0xFF1A1714),
  );
}

/// Un accent de charte, avec sa valeur pour la nuit et pour le jour (plus
/// sombre, pour rester lisible sur le papier).
@immutable
class TablTeinte {
  const TablTeinte._({
    required this.nuit,
    required this.nuitPresse,
    required this.nuitTexte,
    required this.surNuit,
    required this.jour,
    required this.jourPresse,
    required this.jourTexte,
    required this.surJour,
    required this.surPhoto,
  });

  final Color nuit;
  final Color nuitPresse;
  final Color nuitTexte;
  final Color surNuit;
  final Color jour;
  final Color jourPresse;
  final Color jourTexte;
  final Color surJour;

  /// L'accent posé sur une photo (verre sombre), le même la nuit et le jour.
  final Color surPhoto;

  static const braise = TablTeinte._(
    nuit: Color(0xFFE07A55),
    nuitPresse: Color(0xFFC4643F),
    nuitTexte: Color(0xFFE8865F),
    surNuit: TablSurPhoto.encre,
    jour: Color(0xFFB4532F),
    jourPresse: Color(0xFF93421F),
    jourTexte: Color(0xFFA2421F),
    surJour: Color(0xFFFFFFFF),
    surPhoto: Color(0xFFE8865F),
  );

  static const sauge = TablTeinte._(
    nuit: Color(0xFFA3BE8C),
    nuitPresse: Color(0xFF8AA572),
    nuitTexte: Color(0xFFA9C691),
    surNuit: TablSurPhoto.encre,
    jour: Color(0xFF4F6B3B),
    jourPresse: Color(0xFF3E5530),
    jourTexte: Color(0xFF4A6537),
    surJour: Color(0xFFFFFFFF),
    surPhoto: Color(0xFFB0CC98),
  );

  static const bleu = TablTeinte._(
    nuit: Color(0xFF8FB2E6),
    nuitPresse: Color(0xFF7698CC),
    nuitTexte: Color(0xFF9BBBEA),
    surNuit: TablSurPhoto.encre,
    jour: Color(0xFF2D5394),
    jourPresse: Color(0xFF23447A),
    jourTexte: Color(0xFF2D5394),
    surJour: Color(0xFFFFFFFF),
    surPhoto: Color(0xFFA3C2F0),
  );

  /// L'accent prend la couleur du texte : ivoire la nuit, noir le jour.
  static const mono = TablTeinte._(
    nuit: TablSurPhoto.ivoire,
    nuitPresse: Color(0xFFD9D3C8),
    nuitTexte: TablSurPhoto.ivoire,
    surNuit: TablSurPhoto.encre,
    jour: Color(0xFF1A1714),
    jourPresse: Color(0xFF3A3631),
    jourTexte: Color(0xFF1A1714),
    surJour: Color(0xFFFFFFFF),
    surPhoto: TablSurPhoto.ivoire,
  );
}

/// Les tailles, arrondis, espacements et styles de texte.
abstract final class TablTokens {
  // --- Espacements : une échelle, tout est un multiple de 4 ---------------
  static const double espaceXs = 4;
  static const double espaceS = 8;
  static const double espaceM = 16;

  /// La marge des côtés d'un écran principal (Fil, Explorer, Profil…) :
  /// tout s'aligne sur elle, de l'en-tête au contenu.
  static const double margeEcran = espaceM;

  /// La marge des côtés d'une feuille, d'un formulaire.
  static const double margeFeuille = 20;

  /// Le flou d'une bande épinglée en haut d'une liste (onglets du profil,
  /// mois du journal) : le même partout, pour que deux bandes l'une sous
  /// l'autre n'en fassent qu'une.
  static const double flouBandeau = 20;
  static const double espaceL = 24;
  static const double espaceXl = 32;
  static const double espaceXxl = 48;

  // --- Arrondis ------------------------------------------------------------
  /// Petite vignette (la photo d'une notification).
  static const double arrondiS = 8;

  /// Champ, menu, message, photo d'une tuile.
  static const double arrondiM = 16;

  /// Carte pleine : notification, bloc du bilan, tuile.
  static const double arrondiL = 24;

  /// La photo d'un moment, le haut d'une feuille.
  static const double arrondiPhoto = 28;

  /// La barre de navigation.
  static const double arrondiBarre = 32;

  /// Tout ce qui se touche : boutons, pilules, pastilles, recherche.
  static const double arrondiBouton = 999;

  // --- Tailles de ce qu'on touche (44 px au moins) -------------------------
  /// Un champ de saisie d'un formulaire.
  static const double hauteurControle = 52;

  /// Le bouton principal (128 px de large au moins).
  static const double hauteurBouton = 50;

  /// Un bouton rond ; le champ de recherche.
  static const double tailleRond = 44;

  /// Une pilule à un mot (« Plus tard ») ; le bouton « OK ».
  static const double hauteurPilule = 40;

  /// Une pastille à choisir (« Déjeuner »).
  static const double hauteurPastille = 34;

  /// Le haut d'un écran principal, sous la zone sûre.
  static const double hauteurEntete = 64;

  /// Largeur maximale d'un formulaire, pour qu'il ne s'étire pas sur une
  /// tablette.
  static const double largeurMaxFormulaire = 420;

  // --- Mouvement -------------------------------------------------------------
  static const dureeCourte = Duration(milliseconds: 160);
  static const duree = Duration(milliseconds: 250);
  static const dureeLongue = Duration(milliseconds: 320);

  // --- Typographie -------------------------------------------------------------
  /// Instrument Sans, embarquée : la police de toute l'interface.
  static const String police = 'InstrumentSans';

  // L'échelle de la charte. Sans couleur : `TablCouleurs` les colore
  // (`c.titreEcran`, `c.detail`…). Rien entre ces tailles.

  /// Le grand titre d'un écran d'accueil (bienvenue, inscription).
  static const titreAccueil = TextStyle(
    fontFamily: police,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
    height: 1.15,
  );

  /// Le titre d'un écran principal.
  static const titreEcran = TextStyle(
    fontFamily: police,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    height: 1.15,
  );

  /// « Tabl. » en haut du Fil.
  static const marque = TextStyle(
    fontFamily: police,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    height: 1.1,
  );

  /// Le nom du lieu dans la bulle d'une publication.
  static const titreLieu = TextStyle(
    fontFamily: police,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.15,
  );

  /// Le lieu posé sur la photo d'un moment.
  static const lieuPhoto = TextStyle(
    fontFamily: police,
    fontSize: 19,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// Le titre d'une feuille, d'une section, d'un écran secondaire.
  static const titreFeuille = TextStyle(
    fontFamily: police,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.17,
    height: 1.3,
  );

  /// Le libellé d'un bouton.
  static const bouton = TextStyle(
    fontFamily: police,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// Un nom de personne ou de lieu dans une ligne.
  static const nom = TextStyle(
    fontFamily: police,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  /// Le texte courant.
  static const corps = TextStyle(
    fontFamily: police,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  /// Une pastille, une pilule (en 600), un onglet.
  static const pastille = TextStyle(
    fontFamily: police,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );

  /// Un détail sous un nom : date, ville, compte.
  static const detail = TextStyle(
    fontFamily: police,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  /// Le libellé sous un rond, un message d'erreur, une aide.
  static const petit = TextStyle(
    fontFamily: police,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  /// Le libellé sous une icône de la barre de navigation.
  static const libelleOnglet = TextStyle(
    fontFamily: police,
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.2,
  );

  /// Le nom de l'onglet choisi, dans sa pilule de la barre de navigation.
  static const ongletActif = TextStyle(
    fontFamily: police,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.2,
  );

  /// Une rubrique, toujours en capitales.
  static const rubrique = TextStyle(
    fontFamily: police,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.88,
    height: 1.3,
  );

  /// Playfair Display : le logo « Tabl. » et les mots entre « », rien
  /// d'autre. Un getter : `google_fonts` construit le style à l'exécution.
  static TextStyle get titreSerif =>
      GoogleFonts.playfairDisplay(fontWeight: FontWeight.w500);

  /// Le mot d'un moment, entre « », en italique.
  static TextStyle get mot => GoogleFonts.playfairDisplay(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    height: 1.35,
  );

  /// Les commandes posées sur une photo (caméra, finalisation) : du 600,
  /// en ivoire, la nuit dans toutes les chartes.
  static const policeCreation = TextStyle(
    fontFamily: police,
    color: TablSurPhoto.ivoire,
    fontWeight: FontWeight.w600,
  );

  // --- Indicateur de page --------------------------------------------------
  static const double tailleIndicateurPage = 6;
  static const double tailleIndicateurPageActif = 20;
}

/// Les couleurs de la charte, par rôle. Un écran ou un composant fait
/// `final c = TablCouleurs.of(context)` puis `c.fond`, `c.texte`,
/// `c.accent`, `c.titreEcran`… et ne nomme jamais une couleur.
///
/// [charte] : la charte de l'app ; [nuit] : la même avec le fond de nuit,
/// pour ce qui est posé sur une photo (voir `TablNuit`).
@immutable
class TablCouleurs extends ThemeExtension<TablCouleurs> {
  const TablCouleurs(this.matiere, this.teinte);

  final TablMatiere matiere;
  final TablTeinte teinte;

  static const charte = TablCouleurs(TablCharte.matiere, TablCharte.teinte);
  static const nuit = TablCouleurs(TablMatiere.nuit, TablCharte.teinte);

  /// Les couleurs pour ce [context] : la charte, ou la nuit sous un
  /// `TablNuit`. Hors thème Tabl (tests avec un `MaterialApp` nu) : la
  /// charte.
  static TablCouleurs of(BuildContext context) =>
      Theme.of(context).extension<TablCouleurs>() ?? charte;

  /// La charte est-elle sombre (la nuit) ?
  bool get estSombre => matiere.sombre;

  /// L'heure et la batterie, en haut : claires sur la nuit, foncées sur
  /// le papier.
  SystemUiOverlayStyle get barreEtat =>
      estSombre ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

  // --- Le fond et les surfaces pleines -------------------------------------
  /// Le fond de tous les écrans.
  Color get fond => matiere.fond;

  /// La lueur du fond, en dégradé depuis le coin haut gauche.
  Color get fondLueur => matiere.fondLueur;

  /// Une carte posée sur le fond (notification, bilan, tuile).
  Color get pleinBas => matiere.pleinBas;

  /// Ce qui se relève : un champ, un menu, un message, une feuille.
  Color get plein => matiere.plein;

  /// Une tuile de l'Explorer : le papier chaud, à peine teinté de l'accent
  /// (plutôt que du blanc). Suit l'accent de la charte.
  Color get tuileChaude => Color.alphaBlend(
    accent.withValues(alpha: estSombre ? 0.05 : 0.045),
    matiere.pleinChaud,
  );

  /// L'adresse en avant de l'Explorer : la même, plus teintée, pour se
  /// détacher des tuiles ; et son bord.
  Color get carteEnAvant =>
      Color.alphaBlend(accent.withValues(alpha: 0.12), matiere.pleinChaud);
  Color get bordEnAvant =>
      accentTexte.withValues(alpha: estSombre ? 0.22 : 0.18);

  /// Le contour d'un champ au repos.
  Color get trait => matiere.trait;

  // --- Les textes ----------------------------------------------------------
  /// Titres, noms, icônes ; le fond d'un choix coché.
  Color get texte => matiere.texte;

  /// Texte secondaire, libellé d'un champ, icône au repos.
  Color get texteDoux => matiere.texteDoux;

  /// Détails : date, ville, sous-titre d'une ligne.
  Color get texteDetail => matiere.texteDetail;

  /// Indication dans un champ, rubrique : la limite basse pour du texte.
  Color get texteIndication => matiere.texteIndication;

  /// Éteint : poignée, élément désactivé. Jamais pour un texte à lire.
  Color get texteEteint => matiere.texteEteint;

  /// Le texte posé sur [texte] (une pastille choisie, « OK »).
  Color get surTexte => matiere.surTexte;

  // --- Les bords -----------------------------------------------------------
  /// Contour d'une pastille au repos, piste d'un interrupteur éteint.
  Color get bordFort => matiere.bordFort;

  /// Bord d'un menu, d'un message, d'un segment choisi.
  Color get bord => matiere.bord;

  /// Bord d'une carte pleine, trait entre deux lignes d'une liste.
  Color get bordFin => matiere.bordFin;

  // --- L'accent ------------------------------------------------------------
  /// L'action principale de l'écran, en aplat. Une seule par écran.
  Color get accent => estSombre ? teinte.nuit : teinte.jour;

  /// L'accent appuyé.
  Color get accentPresse => estSombre ? teinte.nuitPresse : teinte.jourPresse;

  /// Le texte posé sur [accent].
  Color get surAccent => estSombre ? teinte.surNuit : teinte.surJour;

  /// L'accent en texte ou en icône : onglet actif, geste fait, lien, point.
  Color get accentTexte => estSombre ? teinte.nuitTexte : teinte.jourTexte;

  /// L'accent posé sur une photo.
  Color get accentSurPhoto => teinte.surPhoto;

  /// Erreur de saisie, action qui détruit.
  Color get erreur => matiere.erreur;

  // --- Le verre --------------------------------------------------------------
  /// La teinte d'une bulle de verre (pilule, feuille).
  Color get verreFond => matiere.verreFond;

  /// La teinte d'un rond de verre de la navigation.
  Color get verreNav => matiere.verreNav;

  /// Le bord du verre.
  Color get bordVerre => matiere.bordVerre;

  /// Le dégradé de la barre de navigation.
  Color get verreBarreHaut => matiere.verreBarreHaut;
  Color get verreBarreBas => matiere.verreBarreBas;

  /// Le voile du haut d'un écran sans photo.
  Color get voileHaut => matiere.voileHaut;

  /// Le reflet en haut du verre.
  Color get reflet => matiere.reflet;

  // --- Les ombres : seulement pour ce qui flotte --------------------------
  List<BoxShadow> get ombreBouton => [
    BoxShadow(
      color: matiere.ombre.withValues(alpha: estSombre ? 0.25 : 0.14),
      blurRadius: estSombre ? 22 : 20,
      offset: const Offset(0, 8),
    ),
  ];

  /// Une carte qui se détache à peine : posée sur d'autres (l'éventail
  /// des proches), ou la bulle choisie d'un segment.
  List<BoxShadow> get ombreCarte => [
    BoxShadow(
      color: matiere.ombre.withValues(alpha: estSombre ? 0.4 : 0.08),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  List<BoxShadow> get ombreFlottant => [
    BoxShadow(
      color: matiere.ombre.withValues(alpha: estSombre ? 0.5 : 0.14),
      blurRadius: 32,
      offset: const Offset(0, 12),
    ),
  ];

  List<BoxShadow> get ombreBarre => [
    BoxShadow(
      color: matiere.ombre.withValues(alpha: estSombre ? 0.46 : 0.14),
      blurRadius: estSombre ? 54 : 44,
      offset: Offset(0, estSombre ? 22 : 18),
    ),
    BoxShadow(
      color: matiere.ombre.withValues(alpha: estSombre ? 0.3 : 0.08),
      blurRadius: estSombre ? 10 : 8,
      offset: const Offset(0, 2),
    ),
  ];

  // --- Les styles de texte, colorés --------------------------------------
  TextStyle get titreAccueil => TablTokens.titreAccueil.copyWith(color: texte);
  TextStyle get titreEcran => TablTokens.titreEcran.copyWith(color: texte);
  TextStyle get marque => TablTokens.marque.copyWith(color: texte);
  TextStyle get titreLieu => TablTokens.titreLieu.copyWith(color: texte);
  TextStyle get lieuPhoto => TablTokens.lieuPhoto.copyWith(color: texte);
  TextStyle get titreFeuille => TablTokens.titreFeuille.copyWith(color: texte);
  TextStyle get bouton => TablTokens.bouton.copyWith(color: texte);
  TextStyle get nom => TablTokens.nom.copyWith(color: texte);
  TextStyle get corps => TablTokens.corps.copyWith(color: texte);
  TextStyle get pastille => TablTokens.pastille.copyWith(color: texte);
  TextStyle get detail => TablTokens.detail.copyWith(color: texteDetail);

  /// Un nombre à côté d'un geste (« 12 » j'aime, « 6 » commentaires).
  TextStyle get compteur =>
      TablTokens.detail.copyWith(fontSize: 14, color: texteDoux);
  TextStyle get petit => TablTokens.petit.copyWith(color: texteDetail);
  TextStyle get libelleOnglet =>
      TablTokens.libelleOnglet.copyWith(color: texteDetail);

  /// « DÉCOUVERTE » : l'encre sur la bande ivoire, posée sur une photo.
  TextStyle get ongletActif => TablTokens.ongletActif.copyWith(color: texte);

  /// Le texte tapé dans un champ : 16 px, sinon l'iPhone zoome.
  TextStyle get saisie => corps.copyWith(fontSize: 16);

  /// L'indication d'un champ vide (« Rechercher… »).
  TextStyle get saisieIndication => saisie.copyWith(color: texteIndication);
  TextStyle get rubrique =>
      TablTokens.rubrique.copyWith(color: texteIndication);
  TextStyle get titreSerif => TablTokens.titreSerif.copyWith(color: texte);
  TextStyle get mot => TablTokens.mot.copyWith(color: texte);

  /// Le logo « Tabl. ».
  TextStyle get logo =>
      TablTokens.titreSerif.copyWith(color: texte, fontSize: 24, height: 1.1);

  @override
  TablCouleurs copyWith({TablMatiere? matiere, TablTeinte? teinte}) =>
      TablCouleurs(matiere ?? this.matiere, teinte ?? this.teinte);

  /// Une charte ne s'anime pas d'une valeur à l'autre : elle bascule.
  @override
  TablCouleurs lerp(TablCouleurs? autre, double t) =>
      autre == null || t < 0.5 ? this : autre;
}
