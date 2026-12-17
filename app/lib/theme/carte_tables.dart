import 'package:flutter/widgets.dart';

/// La carte des tables de l'Explorer garde le style de sa maquette
/// (artefact « Tabl · Carte des tables », v12 et v13, 2026-12-15) : ses
/// fonds de carte, ses étiquettes, ses bulles et ses lumières, au point
/// près. Hors de la charte, comme la couverture du profil
/// (docs/decisions.md, Carte et Explorer) : ces valeurs sont définies ici,
/// et nulle part ailleurs.
///
/// Les fonds suivent les recettes « Mapbox Studio » de la maquette (v10) :
/// chacun a son jour et sa nuit ; les repères (étiquettes, bulles) ne
/// changent pas d'un fond à l'autre.

/// Les fonds de carte à essayer. [duo] est celui de l'app : Nappe le jour,
/// Vol de nuit la nuit.
enum StyleCarte {
  duo('Nappe + Vol de nuit'),
  nappe('Nappe'),
  volDeNuit('Vol de nuit'),
  ardoise('Ardoise'),
  encre('Encre'),
  terracotta('Terracotta'),
  sorbet('Sorbet'),
  tabl('Tabl (v9)');

  const StyleCarte(this.nomEssai);

  /// Son nom dans le sélecteur d'essai (versions de test seulement : pas
  /// traduit).
  final String nomEssai;

  /// Les couleurs de ce fond, de jour ou de nuit.
  PaletteFond palette({required bool sombre}) => switch (this) {
    duo => sombre ? PaletteFond.volDeNuitNuit : PaletteFond.nappeJour,
    nappe => sombre ? PaletteFond.nappeNuit : PaletteFond.nappeJour,
    volDeNuit => sombre ? PaletteFond.volDeNuitNuit : PaletteFond.volDeNuitJour,
    ardoise => sombre ? PaletteFond.ardoiseNuit : PaletteFond.ardoiseJour,
    encre => sombre ? PaletteFond.encreNuit : PaletteFond.encreJour,
    terracotta =>
      sombre ? PaletteFond.terracottaNuit : PaletteFond.terracottaJour,
    sorbet => sombre ? PaletteFond.sorbetNuit : PaletteFond.sorbetJour,
    tabl => sombre ? PaletteFond.tablNuit : PaletteFond.tablJour,
  };
}

/// La texture posée sur tout le fond (terre et eau), sous les routes.
enum MotifFond {
  /// Le grain du lin d'une nappe. Sans la trame de la maquette : Mapbox
  /// agrandit une texture entre deux zooms, et la carte se voyait quadrillée.
  lin,

  /// Le grain de la craie sur l'ardoise.
  craie,

  /// La craie, claire, sur l'ardoise de nuit.
  craieNuit,
}

/// La police des noms de la carte : celles que Mapbox sert (aucune
/// police de l'app ne s'y trouve).
enum PoliceFond { sans, serif }

/// Les couleurs et les noms d'un fond de carte, de jour ou de nuit.
class PaletteFond {
  const PaletteFond._({
    required this.sombre,
    required this.terre,
    required this.frontiere,
    required this.eau,
    required this.ville,
    required this.riviere,
    required this.route,
    required this.autoroute,
    this.lisere,
    this.lueur,
    this.hachures,
    this.traitsFins = false,
    this.motif,
    this.police = PoliceFond.sans,
    required this.nomsVilles,
    required this.nomsCapitales,
    required this.nomsQuartiers,
    required this.nomsPays,
    required this.nomsMers,
    required this.nomsBulles,
    this.espacePays = 0.14,
    this.taillePays = 10.5,
    this.paysEnCapitales = true,
    this.paysEnItalique = false,
    this.espaceMers = 0.32,
    this.tailleMers = 12.5,
    this.mersEnCapitales = true,
    this.opaciteMers = 1,
    this.bullesEnCapitales = false,
  });

  final bool sombre;

  /// La terre, sous tout le reste.
  final Color terre;

  /// Les frontières des pays.
  final Color frontiere;
  final Color eau;

  /// Les villes vues de loin, puis les quartiers habités.
  final Color ville;
  final Color riviere;
  final Color route;
  final Color autoroute;

  /// Un liseré sous les routes (Nappe, Ardoise…), ou [lueur] : une lueur
  /// large et floue (Vol de nuit).
  final Color? lisere;
  final Color? lueur;

  /// L'eau en hachures : une ligne de 1 point tous les 4 (Encre).
  final Color? hachures;

  /// Les routes plus fines (Encre).
  final bool traitsFins;
  final MotifFond? motif;
  final PoliceFond police;

  /// Les noms posés par la carte : villes, capitales, quartiers, pays,
  /// mers et océans.
  final Color nomsVilles;
  final Color nomsCapitales;
  final Color nomsQuartiers;
  final Color nomsPays;
  final Color nomsMers;

  /// Le nom d'une ville ou d'un quartier sous sa bulle (Pays, Ville).
  final Color nomsBulles;

  /// Les pays : espacement des lettres (en em), taille, capitales ou
  /// italique.
  final double espacePays;
  final double taillePays;
  final bool paysEnCapitales;
  final bool paysEnItalique;

  /// Les mers et les océans, de même.
  final double espaceMers;
  final double tailleMers;
  final bool mersEnCapitales;
  final double opaciteMers;

  /// Les noms sous les bulles en petites capitales espacées (Encre).
  final bool bullesEnCapitales;

  // --- Les noms par défaut (v9), repris par les fonds qui n'en changent
  // pas -------------------------------------------------------------------

  static const _villesJour = Color(0xFF8A857C);
  static const _capitalesJour = Color(0xFF6E695F);
  static const _quartiersJour = Color(0xFF7E786F);
  static const _villesNuit = Color(0xFF7C828D);
  static const _capitalesNuit = Color(0xFF7E848F);
  static const _quartiersNuit = Color(0xFF8C929D);

  /// Nappe : le lin d'une nappe, et des noms comme sur la carte d'un
  /// restaurant (des lettres à empattements, les pays en italique).
  static const nappeJour = PaletteFond._(
    sombre: false,
    terre: Color(0xFFF4EFE6),
    frontiere: Color(0xFFD6CAB6),
    eau: Color(0xFFDCE3E1),
    ville: Color(0xFFEBE3D5),
    riviere: Color(0xFFC8D5D2),
    route: Color(0xFFFFFFFF),
    autoroute: Color(0xFFFFFFFF),
    lisere: Color(0xFFDFD3BF),
    motif: MotifFond.lin,
    police: PoliceFond.serif,
    nomsVilles: _villesJour,
    nomsCapitales: _capitalesJour,
    nomsQuartiers: _quartiersJour,
    nomsPays: Color(0xFFA08F76),
    nomsMers: Color(0xFFAFB9B6),
    nomsBulles: Color(0xFF3B3127),
    espacePays: 0.02,
    taillePays: 12,
    paysEnCapitales: false,
    paysEnItalique: true,
    espaceMers: 0.08,
    tailleMers: 14,
    mersEnCapitales: false,
  );

  static const nappeNuit = PaletteFond._(
    sombre: true,
    terre: Color(0xFF1E1916),
    frontiere: Color(0xFF3D332B),
    eau: Color(0xFF110F0D),
    ville: Color(0xFF28211B),
    riviere: Color(0xFF1E2624),
    route: Color(0xFF3A3029),
    autoroute: Color(0xFF4E4034),
    police: PoliceFond.serif,
    nomsVilles: _villesNuit,
    nomsCapitales: _capitalesNuit,
    nomsQuartiers: _quartiersNuit,
    nomsPays: Color(0xFF6F6356),
    nomsMers: Color(0xFF2E3633),
    nomsBulles: Color(0xFFEADFCC),
    espacePays: 0.02,
    taillePays: 12,
    paysEnCapitales: false,
    paysEnItalique: true,
    espaceMers: 0.08,
    tailleMers: 14,
    mersEnCapitales: false,
  );

  /// Vol de nuit : la ville vue d'avion, la nuit, des routes de lumière.
  static const volDeNuitJour = PaletteFond._(
    sombre: false,
    terre: Color(0xFFF3EFEA),
    frontiere: Color(0xFFD8CFC3),
    eau: Color(0xFFDEE4EB),
    ville: Color(0xFFEAE2D7),
    riviere: Color(0xFFC8D2DD),
    route: Color(0xFFE9C07E),
    autoroute: Color(0xFFE1A14A),
    lueur: Color(0x29E1A14A),
    nomsVilles: _villesJour,
    nomsCapitales: _capitalesJour,
    nomsQuartiers: _quartiersJour,
    nomsPays: Color(0xFFB6A288),
    nomsMers: Color(0xFFA9B4C2),
    nomsBulles: Color(0xFF4B3A25),
    espacePays: 0.3,
  );

  static const volDeNuitNuit = PaletteFond._(
    sombre: true,
    terre: Color(0xFF0A0B0E),
    frontiere: Color(0xFF24252B),
    eau: Color(0xFF040508),
    ville: Color(0xFF15120E),
    riviere: Color(0xFF10151D),
    route: Color(0x80EBAA50),
    autoroute: Color(0xFFF2A845),
    lueur: Color(0x33FFA842),
    nomsVilles: _villesNuit,
    nomsCapitales: _capitalesNuit,
    nomsQuartiers: _quartiersNuit,
    nomsPays: Color(0xFF5E5140),
    nomsMers: Color(0xFF1C2330),
    nomsBulles: Color(0xFFF6E3C2),
    espacePays: 0.3,
  );

  /// Ardoise : l'ardoise d'un bistrot, des traits de craie.
  static const ardoiseJour = PaletteFond._(
    sombre: false,
    terre: Color(0xFFE3E8E3),
    frontiere: Color(0xFFA5B3AB),
    eau: Color(0xFFCAD7D2),
    ville: Color(0xFFD7DFD9),
    riviere: Color(0xFFB3C7C0),
    route: Color(0xFFFFFFFF),
    autoroute: Color(0xFFFFFFFF),
    lisere: Color(0xFFC3CEC7),
    motif: MotifFond.craie,
    nomsVilles: _villesJour,
    nomsCapitales: _capitalesJour,
    nomsQuartiers: _quartiersJour,
    nomsPays: Color(0xFF7F928A),
    nomsMers: Color(0xFF9DB0A8),
    nomsBulles: Color(0xFF22302A),
    espacePays: 0.2,
  );

  static const ardoiseNuit = PaletteFond._(
    sombre: true,
    terre: Color(0xFF1C2622),
    frontiere: Color(0xFF5A6F65),
    eau: Color(0xFF111915),
    ville: Color(0xFF24302B),
    riviere: Color(0xFF2C3D37),
    route: Color(0x47E2ECE6),
    autoroute: Color(0x8CECF4EF),
    motif: MotifFond.craieNuit,
    nomsVilles: _villesNuit,
    nomsCapitales: _capitalesNuit,
    nomsQuartiers: _quartiersNuit,
    nomsPays: Color(0xFF7D938A),
    nomsMers: Color(0xFF33463F),
    nomsBulles: Color(0xFFEEF3EF),
    espacePays: 0.2,
  );

  /// Encre : noir et blanc, l'eau en hachures ; seules nos couleurs
  /// restent.
  static const encreJour = PaletteFond._(
    sombre: false,
    terre: Color(0xFFFFFFFF),
    frontiere: Color(0xFF1A1714),
    eau: Color(0xFFFFFFFF),
    hachures: Color(0x331A1714),
    ville: Color(0xFFF1F1EF),
    riviere: Color(0xFF1A1714),
    route: Color(0xFF3A3632),
    autoroute: Color(0xFF1A1714),
    traitsFins: true,
    nomsVilles: _villesJour,
    nomsCapitales: _capitalesJour,
    nomsQuartiers: _quartiersJour,
    nomsPays: Color(0xFF1A1714),
    nomsMers: Color(0xFF1A1714),
    nomsBulles: Color(0xFF1A1714),
    espacePays: 0.26,
    taillePays: 9.5,
    espaceMers: 0.4,
    tailleMers: 11,
    opaciteMers: 0.6,
    bullesEnCapitales: true,
  );

  static const encreNuit = PaletteFond._(
    sombre: true,
    terre: Color(0xFF0E0E0F),
    frontiere: Color(0xFFE9E9E9),
    eau: Color(0xFF0E0E0F),
    hachures: Color(0x2BE9E9E9),
    ville: Color(0xFF19191B),
    riviere: Color(0xFFE9E9E9),
    route: Color(0xFFB9B9B9),
    autoroute: Color(0xFFE9E9E9),
    traitsFins: true,
    nomsVilles: _villesNuit,
    nomsCapitales: _capitalesNuit,
    nomsQuartiers: _quartiersNuit,
    nomsPays: Color(0xFFE9E9E9),
    nomsMers: Color(0xFFE9E9E9),
    nomsBulles: Color(0xFFF2F2F2),
    espacePays: 0.26,
    taillePays: 9.5,
    espaceMers: 0.4,
    tailleMers: 11,
    opaciteMers: 0.6,
    bullesEnCapitales: true,
  );

  /// Terracotta : la Méditerranée, sable, terre cuite et turquoise.
  static const terracottaJour = PaletteFond._(
    sombre: false,
    terre: Color(0xFFF3E6D5),
    frontiere: Color(0xFFDAB896),
    eau: Color(0xFFB9DEE0),
    ville: Color(0xFFECCDB2),
    riviere: Color(0xFF98D0D4),
    route: Color(0xFFFFFFFF),
    autoroute: Color(0xFFF6D2A8),
    lisere: Color(0xFFE5C9AB),
    nomsVilles: _villesJour,
    nomsCapitales: _capitalesJour,
    nomsQuartiers: _quartiersJour,
    nomsPays: Color(0xFFB98A63),
    nomsMers: Color(0xFF6FB3B8),
    nomsBulles: Color(0xFF5A3B27),
  );

  static const terracottaNuit = PaletteFond._(
    sombre: true,
    terre: Color(0xFF221B21),
    frontiere: Color(0xFF523D40),
    eau: Color(0xFF0D1A26),
    ville: Color(0xFF2E232A),
    riviere: Color(0xFF1A3346),
    route: Color(0xFF3C2E2E),
    autoroute: Color(0xFF70482F),
    nomsVilles: _villesNuit,
    nomsCapitales: _capitalesNuit,
    nomsQuartiers: _quartiersNuit,
    nomsPays: Color(0xFF7D5D55),
    nomsMers: Color(0xFF1F4257),
    nomsBulles: Color(0xFFF2DCC4),
  );

  /// Sorbet : des pastels doux, jeunes et joyeux.
  static const sorbetJour = PaletteFond._(
    sombre: false,
    terre: Color(0xFFF8EDF1),
    frontiere: Color(0xFFE4C6D5),
    eau: Color(0xFFD9DCF8),
    ville: Color(0xFFF1E0E9),
    riviere: Color(0xFFC6CBF5),
    route: Color(0xFFFFFFFF),
    autoroute: Color(0xFFFCE1C8),
    lisere: Color(0xFFEAD5E0),
    nomsVilles: _villesJour,
    nomsCapitales: _capitalesJour,
    nomsQuartiers: _quartiersJour,
    nomsPays: Color(0xFFB597AE),
    nomsMers: Color(0xFF9FA6E6),
    nomsBulles: Color(0xFF5B3A5E),
  );

  static const sorbetNuit = PaletteFond._(
    sombre: true,
    terre: Color(0xFF1D192E),
    frontiere: Color(0xFF3E3458),
    eau: Color(0xFF120E22),
    ville: Color(0xFF272139),
    riviere: Color(0xFF2B2957),
    route: Color(0xFF342C4B),
    autoroute: Color(0xFF523F66),
    nomsVilles: _villesNuit,
    nomsCapitales: _capitalesNuit,
    nomsQuartiers: _quartiersNuit,
    nomsPays: Color(0xFF6E5F92),
    nomsMers: Color(0xFF3A3570),
    nomsBulles: Color(0xFFE7DEFA),
  );

  /// La carte de la v9, pour comparer.
  static const tablJour = PaletteFond._(
    sombre: false,
    terre: Color(0xFFEEECE8),
    frontiere: Color(0xFFCFCAC1),
    eau: Color(0xFFD8E2E8),
    ville: Color(0xFFE7E4DE),
    riviere: Color(0xFFC2D3DD),
    route: Color(0xFFE0DCD5),
    autoroute: Color(0xFFD6D1C8),
    nomsVilles: _villesJour,
    nomsCapitales: _capitalesJour,
    nomsQuartiers: _quartiersJour,
    nomsPays: Color(0xFFA8A39A),
    nomsMers: Color(0xFFA7B8C3),
    nomsBulles: Color(0xFF2E2A25),
  );

  static const tablNuit = PaletteFond._(
    sombre: true,
    terre: Color(0xFF16181D),
    frontiere: Color(0xFF2C3038),
    eau: Color(0xFF0B0E13),
    ville: Color(0xFF1B1E24),
    riviere: Color(0xFF162230),
    route: Color(0xFF21242B),
    autoroute: Color(0xFF292C33),
    nomsVilles: _villesNuit,
    nomsCapitales: _capitalesNuit,
    nomsQuartiers: _quartiersNuit,
    nomsPays: Color(0xFF454A54),
    nomsMers: Color(0xFF22303D),
    nomsBulles: Color(0xFFECE5DB),
  );
}

/// Les repères posés sur la carte : l'étiquette d'une table (sa note,
/// pointée vers elle), la bulle de plusieurs tables, la capsule « NEW »,
/// les lumières du niveau Monde. Les mêmes sur tous les fonds.
class ReperesTables {
  const ReperesTables._({
    required this.sombre,
    required this.fondAFaire,
    required this.texteAFaire,
    required this.contourAFaire,
    required this.fondFaite,
    required this.texteFaite,
    required this.contourFaite,
    required this.ombre,
    required this.ombreVogue,
    this.lueurFaite,
    required this.fondBulle,
    required this.contourBulle,
    required this.niveauBulle,
    required this.lueurBulleFaite,
    required this.nouveauHaut,
    required this.nouveauBas,
    required this.texteNouveau,
    required this.contourNouveau,
    required this.lueurNouveau,
    required this.lumiere,
    required this.coeurLumiere,
    required this.contourPays,
  });

  static ReperesTables of({required bool sombre}) => sombre ? nuit : jour;

  final bool sombre;

  /// Une table où je ne suis pas allé : noire.
  final Color fondAFaire;
  final Color texteAFaire;
  final Color contourAFaire;

  /// Une table où je suis allé : une perle le jour, une lumière chaude la
  /// nuit ([lueurFaite]).
  final Color fondFaite;
  final Color texteFaite;
  final Color? contourFaite;
  final Color? lueurFaite;

  /// L'ombre portée d'une étiquette, plus marquée en vogue.
  final Color ombre;
  final Color ombreVogue;

  /// Une bulle : son verre, son trait, le blanc qui monte avec ce que j'ai
  /// fait, et sa lueur la nuit quand j'ai tout fait.
  final Color fondBulle;
  final Color contourBulle;
  final Color niveauBulle;
  final Color? lueurBulleFaite;

  /// La capsule « NEW » : un dégradé de l'orange de Tabl, un trait et
  /// une lueur.
  final Color nouveauHaut;
  final Color nouveauBas;
  final Color texteNouveau;
  final Color contourNouveau;
  final Color lueurNouveau;

  /// La lumière du niveau Monde (là où mes amis ont mangé) et son cœur.
  final Color lumiere;
  final Color coeurLumiere;

  /// Le contour des pays où il y a des tables.
  final Color contourPays;

  /// La force de la lumière : son souffle, très doux, et sa lueur.
  double get forceSouffle => sombre ? 0.07 : 0.12;
  double get forceLueur => sombre ? 0.7 : 0.6;

  /// L'ombre de la capsule « NEW » et de la pastille des nouveaux, l'éclat
  /// qui traverse la capsule et le fil de lumière de son bord haut.
  static const ombreNouveau = Color(0x40140C06);
  static const ombrePastille = Color(0x33140C06);
  static const eclatNouveau = Color(0x52FFFFFF);
  static const filNouveau = Color(0x8CFFFFFF);

  /// L'orange de Tabl, de jour et de nuit.
  static const orange = Color(0xFFC4461A);
  static const orangeNuit = Color(0xFFFF8A5B);

  static const jour = ReperesTables._(
    sombre: false,
    fondAFaire: Color(0xFF1A1714),
    texteAFaire: Color(0xFFFBF8F4),
    contourAFaire: Color(0xF2FFFFFF),
    fondFaite: Color(0xFFFFFFFF),
    texteFaite: Color(0xFF1A1714),
    contourFaite: Color(0xFF1A1714),
    ombre: Color(0x33140C06),
    ombreVogue: Color(0x4D140C06),
    fondBulle: Color(0xFF1A1714),
    contourBulle: Color(0xF2FFFFFF),
    niveauBulle: Color(0xFFFFFFFF),
    lueurBulleFaite: null,
    nouveauHaut: Color(0xFFF07F3C),
    nouveauBas: orange,
    texteNouveau: Color(0xFFFFFFFF),
    contourNouveau: Color(0xFFFFFFFF),
    lueurNouveau: Color(0x59C4461A),
    lumiere: Color(0xFFFFBA56),
    coeurLumiere: Color(0xFFFFAA3C),
    contourPays: Color(0xB8CC1E34),
  );

  static const nuit = ReperesTables._(
    sombre: true,
    fondAFaire: Color(0xFF2B2724),
    texteAFaire: Color(0xFFF4EEE8),
    contourAFaire: Color(0x52FFFFFF),
    fondFaite: Color(0xFFF8F4EC),
    texteFaite: Color(0xFF1A1714),
    contourFaite: null,
    lueurFaite: Color(0x4DFFE8BE),
    ombre: Color(0x80000000),
    ombreVogue: Color(0x99000000),
    fondBulle: Color(0xFF302C28),
    contourBulle: Color(0x85FFFFFF),
    niveauBulle: Color(0xFFF8F4EC),
    lueurBulleFaite: Color(0x66FFE8BE),
    nouveauHaut: Color(0xFFFFB48F),
    nouveauBas: orangeNuit,
    texteNouveau: Color(0xFF1A1714),
    contourNouveau: Color(0xFF16181D),
    lueurNouveau: Color(0x73FF8A5B),
    lumiere: Color(0xFFFFE9C6),
    coeurLumiere: Color(0xFFFFF4E2),
    contourPays: Color(0xB8FF565C),
  );

  // --- Les mesures de la maquette (en points) ------------------------------

  /// L'étiquette : sa hauteur, son arrondi, ses marges, sa police ; plus
  /// grande de près ([grande], à partir du niveau Rue).
  static double hauteur({required bool grande}) => grande ? 29 : 26;
  static double marge({required bool grande}) => grande ? 10 : 9;
  static double taille({required bool grande}) => grande ? 14.5 : 13.5;

  /// Plus grande d'autant quand la table est en vogue.
  static const echelleVogue = 1.17;

  /// La pointe : un carré de 8 tourné d'un quart, qui dépasse de 4 ; le
  /// trait qui entoure l'étiquette.
  static const pointe = 8.0;
  static const depassePointe = 4.0;
  static const trait = 1.5;

  /// Entre l'étiquette et sa table, pointe comprise.
  static const ecartTable = 6.0;

  /// La capsule « NEW » : petite, posée à cheval sur le bord de
  /// l'étiquette, dont elle dépasse aux trois quarts.
  static const hauteurNouveau = 14.0;
  static const depasseNouveau = 11.0;
  static const tailleNouveau = 9.5;

  /// « vu » : plus petit, plus discret.
  static const tailleVu = 11.0;

  /// Le nom sous une bulle.
  static const tailleNomBulle = 12.0;

  /// La pastille qui compte les nouveaux sur une bulle.
  static const hauteurPastille = 18.0;
}

/// La nuit de la vue Moi, la même dans l'app de jour et dans l'app de
/// nuit : la Terre vue de l'espace, et mes restaurants en étoiles.
abstract final class NuitDuCiel {
  static const terre = Color(0xFF1B1612);
  static const eau = Color(0xFF0B0908);

  /// Le soir qui tombe, entre le jour et la nuit : le couchant, puis le
  /// brun rouge.
  static const couchant = Color(0xFFD9764A);
  static const soir = Color(0xFF4A2A2E);
  static const cote = Color(0xFF8A7560);
  static const frontiere = Color(0xFF8C7A68);

  /// Les pays où j'ai mangé : une terre plus claire, bordée d'or.
  static const paysAllume = Color(0xFF4A3322);
  static const bordPays = Color(0xFFE9B35C);

  /// Les grandes routes, allumées.
  static const route = Color(0xFFB98A5E);

  /// L'espace autour de la Terre, du haut en bas.
  static const espaceHaut = Color(0xFF1A120D);
  static const espaceMilieu = Color(0xFF0A0807);
  static const espaceBas = Color(0xFF050403);

  /// L'air autour de la Terre, et le soleil qui l'effleure.
  static const air = Color(0xFFFF9A55);
  static const aurore = Color(0xFFFFE3B8);

  /// La Voie lactée.
  static const voieFroide = Color(0xFF7A5A48);
  static const voieVive = Color(0xFF9A4F3A);
  static const voieChaude = Color(0xFFE0A878);

  /// Mes étoiles : d'or quand j'y retourne, sinon des couleurs de vraies
  /// étoiles.
  static const or = Color(0xFFFFC76B);
  static const etoiles = [
    Color(0xFFFFF1D6),
    Color(0xFFCFE0FF),
    Color(0xFFFFD9B0),
    Color(0xFFFFF9F0),
  ];
  static const coeur = Color(0xFFFFF6E6);
  static const halo = Color(0xFFFFB24D);
  static const fil = Color(0xFFF3C77F);

  static const nom = Color(0xFFFFF8EC);
  static const detail = Color(0xFFE8C58C);
  static const ombreNom = Color(0xE6080504);

  /// Ma planète, celle de la carte ; puis celles des autres, chacune sa
  /// teinte, à tour de rôle.
  static const TeintePlanete maPlanete = (
    mer: eau,
    terre: Color(0xFF33241A),
    cote: bordPays,
    air: air,
  );

  /// Le gaz de la galaxie autour de moi, du cœur vers les bords.
  static const gaz = [
    Color(0xFFFFB56B),
    Color(0xFFE0705A),
    Color(0xFFB0507E),
    Color(0xFF7A4A9A),
  ];

  static const planetes = <TeintePlanete>[
    (
      mer: Color(0xFF06181A),
      terre: Color(0xFF1F4A44),
      cote: Color(0xFF6FBFAF),
      air: Color(0xFF5FD8C0),
    ),
    (
      mer: Color(0xFF140A1E),
      terre: Color(0xFF4A305E),
      cote: Color(0xFFB08FD0),
      air: Color(0xFFB58CFF),
    ),
    (
      mer: Color(0xFF15100A),
      terre: Color(0xFF6E5A40),
      cote: Color(0xFFE0C79C),
      air: Color(0xFFFFD9A0),
    ),
    (
      mer: Color(0xFF1C0A10),
      terre: Color(0xFF66303C),
      cote: Color(0xFFD98A98),
      air: Color(0xFFFF8FA0),
    ),
    (
      mer: Color(0xFF12130B),
      terre: Color(0xFF474A28),
      cote: Color(0xFFB8BC80),
      air: Color(0xFFD8DC8C),
    ),
  ];

  static const tailleNom = 14.0;
  static const tailleGrandNom = 16.5;
  static const tailleDetail = 11.5;
}

/// Les couleurs d'une planète vue de loin.
typedef TeintePlanete = ({Color mer, Color terre, Color cote, Color air});
