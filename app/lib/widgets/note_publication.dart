import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'souvenirs/verre_camera.dart';

/// Une ligne du détail de la note, prête à afficher : « La cuisine », ses
/// étoiles (1 à 5) et la note écrite (« 4,0 »).
typedef LigneNoteAffichee = ({String libelle, int etoiles, String note});

/// La note d'un moment, posée en haut à droite de sa photo : « 4 ★ »
/// dans une pilule de verre, toujours de la même taille. Autour de son
/// haut, comme une couronne, une bande ivoire arrondie qui en épouse le
/// bord dit la combientième fois l'auteur y mange (« Découverte »,
/// « 2ᵉ fois »), le texte suivant la courbe ; hors restaurant, pas de
/// couronne. La flèche dit qu'on peut le toucher : il
/// montre ou cache le détail ([TablDetailNote]) ; sans [onPresse], rien à
/// détailler, pas de flèche.
///
/// Toujours la nuit : il est posé sur une photo.
class TablSceauNote extends StatelessWidget {
  const TablSceauNote({
    super.key,
    required this.note,
    this.onPresse,
    this.couronne,
    this.ouvert = false,
  });

  /// Sa hauteur, celle de la pilule de l'auteur, sur la même ligne : la
  /// couronne déborde au-dessus sans la changer.
  static const double hauteur = 36;

  /// La place laissée de chaque côté de la pilule pour la couronne, qui
  /// descend sur ses flancs.
  static const double _margeCouronne = 8;

  /// « 4 ».
  final String note;

  /// « Découverte », « 2ᵉ fois » ; `null` : pas de couronne.
  final String? couronne;

  /// Le détail est ouvert : la flèche se retourne.
  final bool ouvert;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.nuit;
    final couronne = this.couronne;
    final detaillable = onPresse != null;
    final pilule = SizedBox(
      height: hauteur,
      child: VerreCamera(
        arrondi: TablTokens.arrondiBouton,
        padding: EdgeInsets.fromLTRB(12, 0, detaillable ? 6 : 12, 0),
        child: Center(
          widthFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(note, style: c.titreFeuille.copyWith(height: 1)),
              const SizedBox(width: 2),
              Icon(Icons.star_rounded, size: 14, color: c.accentSurPhoto),
              if (detaillable) ...[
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
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: detaillable,
      label: couronne == null ? 'Note $note' : 'Note $note, $couronne',
      hint: !detaillable
          ? null
          : ouvert
          ? 'Masquer le détail'
          : 'Voir le détail',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: couronne == null
            ? pilule
            : CustomPaint(
                foregroundPainter: _PeintreCouronne(
                  texte: couronne.toUpperCase(),
                  style: c.couronne,
                  marge: _margeCouronne,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _margeCouronne,
                  ),
                  child: pilule,
                ),
              ),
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

/// La couronne du sceau : une bande ivoire fine qui suit le bord du haut
/// de la pilule, son dessus puis ses deux arrondis — toujours, même pour
/// un texte court, sinon elle redevient une barre droite ; plus loin si le
/// texte le demande. Les lettres d'encre la suivent une à une, centrées.
class _PeintreCouronne extends CustomPainter {
  _PeintreCouronne({
    required this.texte,
    required this.style,
    required this.marge,
  });

  final String texte;
  final TextStyle style;

  /// La place laissée de chaque côté de la pilule.
  final double marge;

  static const _epaisseur = 11.0;

  /// La bande mord un peu sur le bord de la pilule : posée dessus comme
  /// une couronne, et elle reste dans la marge en haut de la photo.
  static const _chevauchement = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final lettres = [
      for (final lettre in texte.characters)
        TextPainter(
          text: TextSpan(text: lettre, style: style),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.noScaling,
        )..layout(),
    ];
    if (lettres.isEmpty) return;
    final rayon = size.height / 2;
    final rho = rayon - _chevauchement + _epaisseur / 2;
    final gauche = Offset(marge + rayon, rayon);
    final droite = Offset(size.width - marge - rayon, rayon);
    // Le milieu de la bande, à égale distance du bord de la pilule.
    final mesure =
        (Path()
              ..addArc(
                Rect.fromCircle(center: gauche, radius: rho),
                math.pi,
                math.pi / 2,
              )
              ..lineTo(droite.dx, rayon - rho)
              ..arcTo(
                Rect.fromCircle(center: droite, radius: rho),
                -math.pi / 2,
                math.pi / 2,
                false,
              ))
            .computeMetrics()
            .first;
    final longueurTexte = lettres.fold<double>(0, (s, l) => s + l.width);
    final milieu = mesure.length / 2;
    // Au moins le dessus et les deux tiers de chaque arrondi.
    final arrondie = (droite.dx - gauche.dx) / 2 + rho * math.pi / 3;
    final demi = math.min(milieu, math.max(arrondie, longueurTexte / 2 + 1.5));
    final bande = mesure.extractPath(milieu - demi, milieu + demi);
    Paint trait(Color couleur) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _epaisseur
      ..strokeCap = StrokeCap.round
      ..color = couleur;
    canvas
      ..drawPath(
        bande.shift(const Offset(0, 1)),
        trait(TablSurPhoto.encre.withValues(alpha: 0.4))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      )
      ..drawPath(bande, trait(TablSurPhoto.ivoire));
    // Les capitales centrées dans la bande, un peu bas : l'accent du É
    // reste dedans.
    final ligne = lettres.first.computeLineMetrics().first;
    final hautCapitales = style.fontSize! * 0.7;
    final versLeCentre = ligne.baseline - hautCapitales / 2 + 0.6;
    var position = milieu - longueurTexte / 2;
    for (final lettre in lettres) {
      final tangente = mesure.getTangentForOffset(position + lettre.width / 2);
      if (tangente != null) {
        canvas
          ..save()
          ..translate(tangente.position.dx, tangente.position.dy)
          ..rotate(-tangente.angle);
        lettre.paint(canvas, Offset(-lettre.width / 2, -versLeCentre));
        canvas.restore();
      }
      position += lettre.width;
      lettre.dispose();
    }
  }

  @override
  bool shouldRepaint(_PeintreCouronne avant) =>
      avant.texte != texte || avant.style != style || avant.marge != marge;
}
