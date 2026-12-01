import 'package:flutter/material.dart';

import '../../theme/apparence.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';

/// Ce qu'une tuile dit d'une adresse, par son bord. Toutes sont des
/// cartes de papier chaud, posées sur le fond uni de la liste.
enum GenreTuile {
  /// Mes abonnements y sont allés : bord fin.
  cercle,

  /// Mes proches y retournent : bord d'accent.
  retour,

  /// J'y suis allé moi aussi : bord franc.
  vous,

  /// Seul le réseau étendu y est allé : le papier nu, sans la teinte
  /// chaude.
  etendu,
}

/// Une adresse dans la grille de l'Explorer (maquette de Martin) : son
/// nom, les visages de ceux qui y sont allés, la distance et la cuisine,
/// la note dans l'encoche du coin, le marque-page des envies.
///
/// Composant pur : tout arrive prêt à afficher.
class TablTuileLieu extends StatelessWidget {
  const TablTuileLieu({
    super.key,
    required this.nom,
    required this.genre,
    required this.onPresse,
    this.visages = const [],
    this.autres,
    this.autresNombreux = false,
    this.etVous = false,
    this.enGras,
    this.detail,
    this.note,
    this.envie = false,
    this.onVisages,
    this.onEnvie,
  });

  final String nom;
  final GenreTuile genre;

  /// Trois au plus.
  final List<({String pseudo, String? photoUrl})> visages;

  /// "+4" ; `null` : personne de plus.
  final String? autres;

  /// Beaucoup de monde (« +10 ») : la pastille prend l'accent.
  final bool autresNombreux;

  /// « et vous » après les visages.
  final bool etVous;

  /// "50 m", en gras, puis [detail] ("Japonais").
  final String? enGras;
  final String? detail;

  /// "4,0" ; `null` : pas d'encoche.
  final String? note;
  final bool envie;
  final VoidCallback onPresse;

  /// Les visages ouvrent « Qui y est allé ».
  final VoidCallback? onVisages;
  final VoidCallback? onEnvie;

  @override
  Widget build(BuildContext context) {
    final palette = PaletteExplorer.of(context);
    final c = TablCouleurs.of(context);
    final contour = switch (genre) {
      GenreTuile.cercle => c.bordFin,
      GenreTuile.retour => c.accentTexte.withValues(alpha: 0.55),
      GenreTuile.vous => c.texteIndication,
      GenreTuile.etendu => c.bordFin,
    };
    final fond = genre == GenreTuile.etendu ? c.fond : c.tuileChaude;
    final note = this.note;
    return Semantics(
      button: true,
      label: nom,
      child: GestureDetector(
        onTap: onPresse,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 146),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _FondTuile(
                    couleur: fond,
                    contour: contour,
                    epaisseur:
                        genre == GenreTuile.cercle || genre == GenreTuile.etendu
                        ? 1
                        : 1.5,
                    encoche: note != null,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.espaceM,
                  TablTokens.espaceM,
                  TablTokens.espaceM,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 26),
                      child: Text(
                        nom,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: c.titreFeuille.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          height: 1.15,
                        ),
                      ),
                    ),
                    if (visages.isNotEmpty || autres != null || etVous)
                      Padding(
                        padding: const EdgeInsets.only(
                          top: TablTokens.espaceS + 2,
                        ),
                        child: GestureDetector(
                          onTap: onVisages,
                          behavior: HitTestBehavior.opaque,
                          child: _Visages(
                            visages: visages,
                            autres: autres,
                            autresNombreux: autresNombreux,
                            etVous: etVous,
                            fondTuile: fond,
                            genre: genre,
                          ),
                        ),
                      ),
                    if (enGras != null || detail != null)
                      Padding(
                        padding: EdgeInsets.only(
                          top: TablTokens.espaceS,
                          bottom: note != null ? 32 : 0,
                        ),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              if (enGras != null)
                                TextSpan(
                                  text: enGras,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: c.texte,
                                  ),
                                ),
                              if (enGras != null && detail != null)
                                const TextSpan(text: ' · '),
                              if (detail != null) TextSpan(text: detail),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: c.detail,
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: IconButton(
                  tooltip: envie
                      ? 'Retirer de mes envies'
                      : 'Garder pour plus tard',
                  visualDensity: VisualDensity.compact,
                  onPressed: onEnvie,
                  icon: Icon(
                    envie
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 19,
                    color: envie ? c.accentTexte : c.texteDetail,
                  ),
                ),
              ),
              if (note != null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  width: 94,
                  height: 42,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.star_rounded, size: 14, color: palette.etoile),
                      const SizedBox(width: 3),
                      Text(
                        note,
                        style: c.nom.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Visages extends StatelessWidget {
  const _Visages({
    required this.visages,
    required this.autres,
    required this.autresNombreux,
    required this.etVous,
    required this.fondTuile,
    required this.genre,
  });

  final List<({String pseudo, String? photoUrl})> visages;
  final String? autres;
  final bool autresNombreux;
  final bool etVous;
  final Color fondTuile;
  final GenreTuile genre;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final autres = this.autres;
    final (fondPlus, textePlus) = autresNombreux
        ? (c.accentTexte.withValues(alpha: 0.14), c.accentTexte)
        : (c.bord, c.texte);
    Widget visage(int i) => Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: fondTuile, shape: BoxShape.circle),
      child: TablAvatar(
        pseudo: visages[i].pseudo,
        photoUrl: visages[i].photoUrl,
        rayon: 13,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visages.length; i++)
          // Chaque visage mord de 7 points sur le précédent.
          i == 0
              ? visage(i)
              : Align(
                  alignment: Alignment.centerRight,
                  widthFactor: 23 / 30,
                  child: visage(i),
                ),
        if (autres != null)
          Padding(
            padding: const EdgeInsets.only(left: 5),
            child: Container(
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fondPlus,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                autres,
                style: c.rubrique.copyWith(
                  letterSpacing: 0,
                  fontWeight: FontWeight.w700,
                  color: textePlus,
                ),
              ),
            ),
          ),
        if (etVous)
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(left: 7),
              child: Text(
                'et vous',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: c.petit.copyWith(
                  fontWeight: FontWeight.w600,
                  color: c.texte,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Le fond d'une tuile : arrondi, avec l'encoche du coin bas-droit où se
/// pose la note (forme reprise de la maquette).
class _FondTuile extends CustomPainter {
  const _FondTuile({
    required this.couleur,
    required this.encoche,
    this.contour,
    this.epaisseur = 1,
  });

  final Color couleur;
  final bool encoche;
  final Color? contour;
  final double epaisseur;

  Path _forme(Size taille) {
    final fond = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & taille,
          const Radius.circular(TablTokens.arrondiL),
        ),
      );
    if (!encoche) return fond;
    // Chemin de la maquette, 100 × 58, collé au coin bas-droit.
    final dx = taille.width - 100;
    final dy = taille.height - 58;
    final coin = Path()
      ..moveTo(dx, dy + 58)
      ..lineTo(dx + 100, dy + 58)
      ..lineTo(dx + 100, dy)
      ..cubicTo(dx + 100, dy + 6.7, dx + 93.3, dy + 16, dx + 84, dy + 16)
      ..lineTo(dx + 35.2, dy + 16)
      ..cubicTo(dx + 17.6, dy + 16, dx + 16.8, dy + 58, dx, dy + 58)
      ..close();
    return Path.combine(PathOperation.difference, fond, coin);
  }

  @override
  void paint(Canvas canvas, Size taille) {
    final forme = _forme(taille);
    canvas.drawPath(forme, Paint()..color = couleur);
    final contour = this.contour;
    if (contour != null && contour.a > 0) {
      canvas.drawPath(
        forme,
        Paint()
          ..color = contour
          ..style = PaintingStyle.stroke
          ..strokeWidth = epaisseur,
      );
    }
  }

  @override
  bool shouldRepaint(_FondTuile ancien) =>
      ancien.couleur != couleur ||
      ancien.encoche != encoche ||
      ancien.contour != contour ||
      ancien.epaisseur != epaisseur;
}
