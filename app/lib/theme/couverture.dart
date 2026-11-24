import 'package:flutter/material.dart';

/// La couverture-statistiques du profil garde le style de sa maquette
/// (artefact « Tabl. · Profil », 2026-11-17), hors de la charte : ses six
/// palettes, ses trois polices et les drapeaux des pays sont définis ici,
/// et nulle part ailleurs (docs/decisions.md, Profil).
@immutable
class PaletteCouverture {
  const PaletteCouverture({
    required this.affiche,
    required this.fond,
    required this.encre,
    required this.accent,
    this.fantome = const Color(0x00000000),
    this.sombre = false,
  });

  /// L'affiche (capitales condensées) ou l'ardoise (craie en italique).
  final bool affiche;
  final Color fond;
  final Color encre;
  final Color accent;

  /// Le grand chiffre en contour, derrière le premier (l'affiche).
  final Color fantome;

  /// Fond sombre : l'heure et les boutons posés dessus en clair.
  final bool sombre;

  /// La capsule des boutons posés sur la couverture : un voile clair sur
  /// un fond sombre, un voile d'encre sur un fond clair.
  Color get boutonFond =>
      sombre ? const Color(0x24FFFFFF) : encre.withValues(alpha: 0.08);
  Color get boutonContour =>
      sombre ? const Color(0x38FFFFFF) : encre.withValues(alpha: 0.14);

  static const afficheIvoire = PaletteCouverture(
    affiche: true,
    fond: Color(0xFFF1EBDF),
    encre: Color(0xFF17140F),
    accent: Color(0xFFC8372D),
    fantome: Color(0x2917140F),
  );
  static const afficheMoutarde = PaletteCouverture(
    affiche: true,
    fond: Color(0xFFE9B949),
    encre: Color(0xFF1D1A12),
    accent: Color(0xFF7E2416),
    fantome: Color(0x331D1A12),
  );
  static const afficheBleuNuit = PaletteCouverture(
    affiche: true,
    fond: Color(0xFF18233A),
    encre: Color(0xFFF2ECE1),
    accent: Color(0xFFF0B44C),
    fantome: Color(0x2EF2ECE1),
    sombre: true,
  );
  static const ardoiseVerte = PaletteCouverture(
    affiche: false,
    fond: Color(0xFF26332C),
    encre: Color(0xFFECE8DE),
    accent: Color(0xFFECE8DE),
    sombre: true,
  );
  static const ardoiseNoire = PaletteCouverture(
    affiche: false,
    fond: Color(0xFF1D1D1B),
    encre: Color(0xFFEDEAE3),
    accent: Color(0xFFE9C46A),
    sombre: true,
  );
  static const ardoiseBordeaux = PaletteCouverture(
    affiche: false,
    fond: Color(0xFF4A1E22),
    encre: Color(0xFFF3E9E2),
    accent: Color(0xFFF3B7A8),
    sombre: true,
  );

  /// Archivo, resserrée (largeur 66) : les noms de l'affiche.
  static const archivo = 'Archivo';

  /// Instrument Serif : la craie de l'ardoise.
  static const serif = 'InstrumentSerif';

  /// Geist Mono : les petites capitales (« TOP 3 RESTAURANTS »).
  static const mono = 'GeistMono';
}

/// Comment dessiner le drapeau d'un pays, d'après son code ISO : des
/// bandes (verticales `v` ou horizontales `h`, avec leurs poids) et
/// parfois un motif, ou une forme à part. Repris de la maquette.
@immutable
class Drapeau {
  const Drapeau(
    this.forme,
    this.couleurs, {
    this.poids,
    this.motif,
    this.couleurMotif,
    this.rapport = 1.5,
  });

  /// `v`, `h`, `disque`, `etoile`, `croix`, `croixDouble`, `suisse`,
  /// `coree`, `grece`, `usa`, `tcheque`, `bresil`, `turquie`.
  final String forme;
  final List<Color> couleurs;
  final List<int>? poids;

  /// Sur les bandes : `rond`, `disquePortugal`, `arbre`, `etoile`,
  /// `anneau`.
  final String? motif;
  final Color? couleurMotif;

  /// Largeur / hauteur.
  final double rapport;

  /// Un pays sans drapeau connu : trois bandes grises.
  static const inconnu = Drapeau('v', [
    Color(0xFF8A8A8A),
    Color(0xFFC9C9C9),
    Color(0xFF8A8A8A),
  ]);

  static const _b = Color(0xFFFFFFFF);

  static const parCode = <String, Drapeau>{
    'BE': Drapeau('v', [
      Color(0xFF000000),
      Color(0xFFFDDA24),
      Color(0xFFEF3340),
    ], rapport: 15 / 13),
    'FR': Drapeau('v', [Color(0xFF002654), _b, Color(0xFFCE1126)]),
    'IT': Drapeau('v', [Color(0xFF009246), _b, Color(0xFFCE2B37)]),
    'ES': Drapeau(
      'h',
      [Color(0xFFAA151B), Color(0xFFF1BF00), Color(0xFFAA151B)],
      poids: [1, 2, 1],
    ),
    'PT': Drapeau(
      'v',
      [Color(0xFF046A38), Color(0xFFDA291C)],
      poids: [2, 3],
      motif: 'disquePortugal',
      couleurMotif: Color(0xFFFFE000),
    ),
    'NL': Drapeau('h', [Color(0xFFAE1C28), _b, Color(0xFF21468B)]),
    'DE': Drapeau('h', [
      Color(0xFF000000),
      Color(0xFFDD0000),
      Color(0xFFFFCE00),
    ], rapport: 5 / 3),
    'GR': Drapeau('grece', [Color(0xFF0D5EAF), _b]),
    'CH': Drapeau('suisse', [Color(0xFFDA291C), _b], rapport: 1),
    'AT': Drapeau('h', [Color(0xFFC8102E), _b, Color(0xFFC8102E)]),
    'IE': Drapeau('v', [Color(0xFF169B62), _b, Color(0xFFFF883E)], rapport: 2),
    'DK': Drapeau('croix', [Color(0xFFC8102E), _b], rapport: 37 / 28),
    'SE': Drapeau('croix', [
      Color(0xFF006AA7),
      Color(0xFFFECC00),
    ], rapport: 1.6),
    'NO': Drapeau('croixDouble', [
      Color(0xFFBA0C2F),
      _b,
      Color(0xFF00205B),
    ], rapport: 22 / 16),
    'FI': Drapeau('croix', [_b, Color(0xFF002F6C)], rapport: 18 / 11),
    'IS': Drapeau('croixDouble', [
      Color(0xFF02529C),
      _b,
      Color(0xFFDC1E35),
    ], rapport: 25 / 18),
    'PL': Drapeau('h', [_b, Color(0xFFDC143C)], rapport: 1.6),
    'CZ': Drapeau('tcheque', [_b, Color(0xFFD7141A), Color(0xFF11457E)]),
    'HU': Drapeau('h', [Color(0xFFCE2939), _b, Color(0xFF477050)]),
    'LU': Drapeau('h', [Color(0xFFEA141D), _b, Color(0xFF51ADDA)]),
    'EE': Drapeau('h', [
      Color(0xFF0072CE),
      Color(0xFF000000),
      _b,
    ], rapport: 11 / 7),
    'LT': Drapeau('h', [
      Color(0xFFFDB913),
      Color(0xFF006A44),
      Color(0xFFC1272D),
    ], rapport: 5 / 3),
    'RO': Drapeau('v', [
      Color(0xFF002B7F),
      Color(0xFFFCD116),
      Color(0xFFCE1126),
    ]),
    'BG': Drapeau('h', [_b, Color(0xFF00966E), Color(0xFFD62612)]),
    'TR': Drapeau('turquie', [Color(0xFFE30A17), _b]),
    'JP': Drapeau('disque', [_b, Color(0xFFBC002D)]),
    'KR': Drapeau('coree', [_b, Color(0xFFCD2E3A), Color(0xFF0047A0)]),
    'CN': Drapeau('etoile', [Color(0xFFDE2910), Color(0xFFFFDE00)]),
    'VN': Drapeau('etoile', [Color(0xFFDA251D), Color(0xFFFFCD00)]),
    'TH': Drapeau(
      'h',
      [
        Color(0xFFA51931),
        Color(0xFFF4F5F8),
        Color(0xFF2D2A4A),
        Color(0xFFF4F5F8),
        Color(0xFFA51931),
      ],
      poids: [1, 1, 2, 1, 1],
    ),
    'IN': Drapeau(
      'h',
      [Color(0xFFFF9933), _b, Color(0xFF138808)],
      motif: 'anneau',
      couleurMotif: Color(0xFF000080),
    ),
    'ID': Drapeau('h', [Color(0xFFCE1126), _b]),
    'LB': Drapeau(
      'h',
      [Color(0xFFED1C24), _b, Color(0xFFED1C24)],
      poids: [1, 2, 1],
      motif: 'arbre',
      couleurMotif: Color(0xFF00A651),
    ),
    'MA': Drapeau('etoile', [Color(0xFFC1272D), Color(0xFF006233)]),
    'TN': Drapeau('disque', [Color(0xFFE70013), _b]),
    'SN': Drapeau(
      'v',
      [Color(0xFF00853F), Color(0xFFFDEF42), Color(0xFFE31B23)],
      motif: 'etoile',
      couleurMotif: Color(0xFF00853F),
    ),
    'CI': Drapeau('v', [Color(0xFFF77F00), _b, Color(0xFF009E60)]),
    'NG': Drapeau('v', [Color(0xFF008751), _b, Color(0xFF008751)], rapport: 2),
    'US': Drapeau('usa', [
      Color(0xFFB22234),
      _b,
      Color(0xFF3C3B6E),
    ], rapport: 1.9),
    'CA': Drapeau(
      'v',
      [Color(0xFFD52B1E), _b, Color(0xFFD52B1E)],
      poids: [1, 2, 1],
      motif: 'etoile',
      couleurMotif: Color(0xFFD52B1E),
      rapport: 2,
    ),
    'MX': Drapeau(
      'v',
      [Color(0xFF006847), _b, Color(0xFFCE1126)],
      motif: 'rond',
      couleurMotif: Color(0xFF9B6A2F),
      rapport: 1.75,
    ),
    'PE': Drapeau('v', [Color(0xFFD91023), _b, Color(0xFFD91023)]),
    'AR': Drapeau(
      'h',
      [Color(0xFF74ACDF), _b, Color(0xFF74ACDF)],
      motif: 'rond',
      couleurMotif: Color(0xFFF6B40E),
    ),
    'BR': Drapeau('bresil', [
      Color(0xFF009C3B),
      Color(0xFFFFDF00),
      Color(0xFF002776),
    ], rapport: 10 / 7),
    'CO': Drapeau(
      'h',
      [Color(0xFFFCD116), Color(0xFF003893), Color(0xFFCE1126)],
      poids: [2, 1, 1],
    ),
  };

  static Drapeau de(String? code) => parCode[code] ?? inconnu;
}
