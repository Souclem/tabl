import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'souvenirs/verre_camera.dart';

/// Une ligne du détail de la note, prête à afficher : « La cuisine », ses
/// étoiles (1 à 5) et la note écrite (« 4,0 »).
typedef LigneNoteAffichee = ({String libelle, int etoiles, String note});

/// La note d'un moment, posée en haut à droite de sa photo : « 4,5 ★ »
/// dans du verre et, au-dessus, en arc doux comme une couronne, la
/// combientième fois l'auteur y mange (« Découverte », « 2ᵉ fois »). Sans
/// couronne (hors restaurant), une simple pilule. La flèche dit qu'on peut
/// le toucher : il montre ou cache le détail ([TablDetailNote]).
///
/// Toujours la nuit : il est posé sur une photo.
class TablSceauNote extends StatelessWidget {
  const TablSceauNote({
    super.key,
    required this.note,
    required this.onPresse,
    this.couronne,
    this.ouvert = false,
  });

  /// Sa hauteur, pour placer le détail juste dessous.
  static double hauteur({required bool couronne}) =>
      couronne ? _hauteurCouronne : _hauteurPilule;

  /// Celle de la pilule de l'auteur, sur la même ligne.
  static const _hauteurPilule = 36.0;
  static const _hauteurCouronne = 56.0;

  /// Le rayon de l'arc : assez grand pour que la couronne reste douce.
  static const _rayonCouronne = 58.0;

  /// « 4,5 ».
  final String note;

  /// « Découverte », « 2ᵉ fois » ; `null` : pas de couronne.
  final String? couronne;

  /// Le détail est ouvert : la flèche se retourne.
  final bool ouvert;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.nuit;
    final couronne = this.couronne;
    final chiffre = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(note, style: c.titreFeuille.copyWith(height: 1)),
        const SizedBox(width: 2),
        Icon(Icons.star_rounded, size: 14, color: c.accentSurPhoto),
        const SizedBox(width: 2),
        AnimatedRotation(
          turns: ouvert ? 0.5 : 0,
          duration: TablTokens.dureeCourte,
          child: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: c.texteDoux,
          ),
        ),
      ],
    );
    final Widget forme;
    if (couronne == null) {
      forme = SizedBox(
        height: _hauteurPilule,
        child: VerreCamera(
          arrondi: TablTokens.arrondiBouton,
          padding: const EdgeInsets.fromLTRB(12, 0, 6, 0),
          child: Center(widthFactor: 1, child: chiffre),
        ),
      );
    } else {
      final style = c.libelleOnglet.copyWith(
        color: c.accentSurPhoto,
        letterSpacing: 1.1,
      );
      final texte = couronne.toUpperCase();
      final mesure = TextPainter(
        text: TextSpan(text: texte, style: style),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      final largeur = math.max(84.0, mesure.width + 26);
      mesure.dispose();
      forme = SizedBox(
        width: largeur,
        height: _hauteurCouronne,
        child: VerreCamera(
          arrondi: 20,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PeintreCouronne(
                    texte: texte,
                    style: style,
                    rayon: _rayonCouronne,
                    hautDuTexte: 6,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 7,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: chiffre,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      label: couronne == null ? 'Note $note' : 'Note $note, $couronne',
      hint: ouvert ? 'Masquer le détail' : 'Voir le détail',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: forme,
      ),
    );
  }
}

/// Le détail de la note sous le sceau : « Notes de Léa », puis chaque
/// catégorie et chaque plat avec ses étoiles. Sur la photo, en verre.
class TablDetailNote extends StatelessWidget {
  const TablDetailNote({super.key, required this.titre, required this.lignes});

  /// « Notes de Léa », « Vos notes ».
  final String titre;
  final List<LigneNoteAffichee> lignes;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.nuit;
    final texte = c.detail.copyWith(color: c.texte);
    return VerreCamera(
      arrondi: TablTokens.arrondiM,
      teinte: TablSurPhoto.verreRond,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            titre,
            style: c.petit.copyWith(
              fontWeight: FontWeight.w600,
              color: c.texteDoux,
            ),
          ),
          const SizedBox(height: 4),
          for (final ligne in lignes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      ligne.libelle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: texte,
                    ),
                  ),
                  const SizedBox(width: 10),
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: i <= ligne.etoiles
                          ? c.accentSurPhoto
                          : TablSurPhoto.ivoire26,
                    ),
                  SizedBox(
                    width: 30,
                    child: Text(
                      ligne.note,
                      textAlign: TextAlign.right,
                      style: texte.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Un texte écrit en arc sur le haut d'un cercle, centré, lettre après
/// lettre : la couronne du sceau.
class _PeintreCouronne extends CustomPainter {
  _PeintreCouronne({
    required this.texte,
    required this.style,
    required this.rayon,
    required this.hautDuTexte,
  });

  final String texte;
  final TextStyle style;
  final double rayon;

  /// Où commence, en haut, la lettre du milieu.
  final double hautDuTexte;

  @override
  void paint(Canvas canvas, Size size) {
    final lettres = [
      for (final lettre in texte.characters)
        TextPainter(
          text: TextSpan(text: lettre, style: style),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    final longueur = lettres.fold<double>(0, (somme, l) => somme + l.width);
    // Le cercle sous l'arc : la lettre du milieu touche [hautDuTexte].
    final demiHauteur = lettres.isEmpty ? 0.0 : lettres.first.height / 2;
    final centre = Offset(size.width / 2, hautDuTexte + demiHauteur + rayon);
    var angle = -math.pi / 2 - longueur / rayon / 2;
    for (final lettre in lettres) {
      final demi = lettre.width / 2 / rayon;
      angle += demi;
      canvas
        ..save()
        ..translate(
          centre.dx + rayon * math.cos(angle),
          centre.dy + rayon * math.sin(angle),
        )
        ..rotate(angle + math.pi / 2);
      lettre.paint(canvas, Offset(-lettre.width / 2, -lettre.height / 2));
      canvas.restore();
      angle += demi;
      lettre.dispose();
    }
  }

  @override
  bool shouldRepaint(_PeintreCouronne avant) =>
      avant.texte != texte ||
      avant.style != style ||
      avant.rayon != rayon ||
      avant.hautDuTexte != hautDuTexte;
}
