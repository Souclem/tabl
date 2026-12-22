import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// La barre de navigation garde le style de sa maquette (artefact
/// « Navigation Lab 5.0 », « Porcelaine, + au milieu », 2026-12-01) : son
/// verre, ses tailles et ses mouvements, au point près. Hors de la charte,
/// comme la couverture du profil (docs/decisions.md, Barre de navigation) :
/// ces valeurs sont définies ici, et nulle part ailleurs.
///
/// Ses couleurs, elles, sont celles de la charte (le vert de la maquette
/// n'allait pas avec l'app) : l'onglet choisi en encre, comme tout choix
/// fait, le « + » en accent, l'action principale.
///
/// De jour, un fond blanc plein ; la nuit, le verre du fond noir.
class TablStyleBarre {
  const TablStyleBarre._({
    required this.capsule,
    required this.pilule,
    required this.publier,
    required this.nomActif,
    required this.inactif,
    required this.plus,
    required this.aureole,
    required this.bulle,
  });

  factory TablStyleBarre.of(BuildContext context) {
    final c = TablCouleurs.of(context);
    return TablStyleBarre._(
      capsule: c.estSombre ? _verreNuit : _verreJour,
      pilule: MatiereBarre(fond: c.texte),
      publier: MatiereBarre(
        fond: c.accent,
        haut: TablSurPhoto.ivoire.withValues(alpha: 0.18),
        ombre: c.matiere.ombre.withValues(alpha: 0.22),
        decalage: c.estSombre ? 4 : 3,
        flou: c.estSombre ? 12 : 8,
      ),
      nomActif: c.surTexte,
      inactif: c.texteDoux,
      plus: c.surAccent,
      aureole: c.accentTexte.withValues(alpha: 0.9),
      bulle: c.estSombre ? _bulleNuit : _bulleJour,
    );
  }

  /// De jour, un fond blanc plein : ce qui passe derrière ne se voit pas
  /// sous les icônes (2026-12-07, pas le flou d'Instagram).
  static const _verreJour = MatiereBarre(
    fond: Color(0xFFFFFFFF),
    haut: Color(0xF2FFFFFF),
    filet: Color(0x99FFFFFF),
    contour: Color(0x1A000000),
    epaisseurContour: 0.5,
    ombre: Color(0x1F000000),
    decalage: 12,
    flou: 30,
  );

  /// La bulle qui suit le doigt : un verre presque clair, qui laisse voir
  /// la loupe, avec son éclat et son ombre.
  static const _bulleJour = MatiereBarre(
    fond: Color(0x26FFFFFF),
    haut: Color(0xF2FFFFFF),
    filet: Color(0xB3FFFFFF),
    contour: Color(0x14000000),
    epaisseurContour: 0.5,
    ombre: Color(0x29000000),
    decalage: 8,
    flou: 22,
  );

  /// La bulle de nuit, aussi sur le noir de la caméra (le choix de
  /// l'objectif), qui est toujours de nuit.
  static const bulleDeNuit = _bulleNuit;

  static const _bulleNuit = MatiereBarre(
    fond: Color(0x1AFFFFFF),
    haut: Color(0x99FFFFFF),
    bas: Color(0x1FFFFFFF),
    filet: Color(0x40FFFFFF),
    ombre: Color(0x59000000),
    decalage: 10,
    flou: 26,
  );

  static const _verreNuit = MatiereBarre(
    fond: Color(0x24FFFFFF),
    haut: Color(0x80FFFFFF),
    bas: Color(0x1AFFFFFF),
    filet: Color(0x2EFFFFFF),
    ombre: Color(0x4D000000),
    decalage: 14,
    flou: 34,
  );

  /// La capsule, la pilule de l'onglet choisi, le disque du « + ».
  final MatiereBarre capsule;
  final MatiereBarre pilule;
  final MatiereBarre publier;

  /// L'icône et le nom de l'onglet choisi, l'icône des autres.
  final Color nomActif;
  final Color inactif;

  final Color plus;

  /// L'auréole, autour du « + » tant que le doigt est posé.
  final Color aureole;

  /// La bulle de verre qui suit le doigt posé sur la barre.
  final MatiereBarre bulle;

  // --- Les tailles : pleine, et tassée (au défilement) ------------------

  static const hauteur = 64.0;
  static const hauteurTassee = 52.0;
  static const largeur = 358.0;
  static const largeurTassee = 262.0;

  /// Tassée, elle descend d'autant.
  static const descente = 4.0;

  /// Entre le bord de la capsule et ses onglets, et la pilule.
  static const bord = 6.0;

  /// Le disque du « + » : moins haut que la capsule ; sa place, plus large.
  static const retraitPublier = 10.0;
  static const placePublier = 4.0;

  static const pilulePleine = 104.0;
  static const piluleTassee = 54.0;

  /// Ce qui reste au moins à l'onglet voisin, dans la même moitié.
  static const voisin = 40.0;

  static const icone = 21.0;
  static const iconePlus = 22.0;
  static const trait = 1.7;
  static const traitActif = 1.9;
  static const traitPlus = 2.3;

  /// L'auréole déborde d'autant autour du disque.
  static const debordAureole = 5.0;

  static const ecartNom = 7.0;

  /// Jusqu'où le nom se resserre pour tenir dans la pilule.
  static const reductionMaxNom = 0.8;

  /// Le nom de l'onglet choisi.
  static const nom = TextStyle(
    fontFamily: TablTokens.police,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.13,
    height: 1.2,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // --- Les mouvements ---------------------------------------------------

  static const duree = Duration(milliseconds: 320);
  static const courbe = Cubic(0.2, 0.8, 0.2, 1);

  /// Quand elle suit le doigt, la barre ne se resserre (ni ne revient)
  /// jamais plus vite que d'un bout à l'autre en ce temps-là : même un
  /// défilement très rapide laisse voir le mouvement, comme sur Instagram.
  static const dureeTassementMin = Duration(milliseconds: 320);

  /// Un appui : vite enfoncé, lentement revenu.
  static const dureeAppui = Duration(milliseconds: 90);
  static const dureeRetourPublier = Duration(milliseconds: 420);
  static const appuiOnglet = 0.9;
  static const appuiPublier = 0.95;

  /// La bulle : le doigt posé sur un onglet le temps de [delaiBulle] (ou
  /// qui glisse le long de la barre) la fait apparaître ; elle grossit ce
  /// qu'elle survole de [loupe] et déborde de la capsule de [debordBulle].
  static const delaiBulle = Duration(milliseconds: 200);
  static const dureeBulle = Duration(milliseconds: 240);
  static const largeurBulle = 100.0;
  static const debordBulle = 7.0;
  static const loupe = 1.18;

  static const dureeAureole = Duration(milliseconds: 260);
  static const dureeRetourAureole = Duration(milliseconds: 520);
  static const echelleAureole = 0.92;

  /// Le verre : ce qui passe derrière, flou, plus vif, un peu plus clair.
  static final verre = ImageFilter.compose(
    outer: const ColorFilter.matrix(_vif),
    inner: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
  );

  // saturate(180 %) puis brightness(105 %).
  static const _vif = <double>[
    1.7111, -0.6006, -0.0605, 0, 0, //
    -0.1789, 1.2894, -0.0605, 0, 0,
    -0.1789, -0.6006, 1.8295, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

/// Une matière de la barre, comme les `box-shadow` de sa maquette : un fond
/// translucide, un éclat d'un point en haut (et en bas), un filet dedans,
/// un contour et une ombre dehors, qui ne se voit pas à travers.
class MatiereBarre {
  const MatiereBarre({
    required this.fond,
    this.haut,
    this.bas,
    this.filet,
    this.contour,
    this.epaisseurContour = 0,
    this.ombre,
    this.decalage = 0,
    this.flou = 0,
  });

  final Color fond;
  final Color? haut;
  final Color? bas;
  final Color? filet;
  final Color? contour;
  final double epaisseurContour;
  final Color? ombre;
  final double decalage;

  /// Comme en CSS : deux fois l'écart type.
  final double flou;

  static RRect _forme(Size taille) => RRect.fromRectAndRadius(
    Offset.zero & taille,
    Radius.circular(taille.height / 2),
  );

  /// Ce qui est hors de la forme : l'ombre et le contour.
  void peindreDehors(Canvas canvas, Size taille) {
    final forme = _forme(taille);
    final ombre = this.ombre;
    if (ombre != null) {
      canvas
        ..save()
        ..clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(forme.outerRect.inflate(flou * 2 + decalage))
            ..addRRect(forme),
        )
        ..drawRRect(
          forme.shift(Offset(0, decalage)),
          Paint()
            ..color = ombre
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, flou / 2),
        )
        ..restore();
    }
    final contour = this.contour;
    if (contour != null) {
      canvas.drawDRRect(
        forme.inflate(epaisseurContour),
        forme,
        Paint()..color = contour,
      );
    }
  }

  /// Ce qui est dans la forme : son fond, l'éclat, le filet.
  void peindreDedans(Canvas canvas, Size taille) {
    final forme = _forme(taille);
    canvas.drawRRect(forme, Paint()..color = fond);
    void liseret(Color? couleur, double dy) {
      if (couleur == null) return;
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(forme),
          Path()..addRRect(forme.shift(Offset(0, dy))),
        ),
        Paint()..color = couleur,
      );
    }

    liseret(haut, 1);
    liseret(bas, -1);
    final filet = this.filet;
    if (filet != null) {
      canvas.drawDRRect(forme, forme.deflate(1), Paint()..color = filet);
    }
  }
}

/// Peint une [MatiereBarre] : dehors, dedans, ou les deux.
class PeintreMatiereBarre extends CustomPainter {
  const PeintreMatiereBarre(
    this.matiere, {
    this.dehors = true,
    this.dedans = true,
  });

  final MatiereBarre matiere;
  final bool dehors;
  final bool dedans;

  @override
  void paint(Canvas canvas, Size size) {
    if (dehors) matiere.peindreDehors(canvas, size);
    if (dedans) matiere.peindreDedans(canvas, size);
  }

  @override
  bool shouldRepaint(PeintreMatiereBarre ancien) =>
      ancien.matiere != matiere ||
      ancien.dehors != dehors ||
      ancien.dedans != dedans;
}
