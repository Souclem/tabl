import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../avatar.dart';
import '../image_reseau.dart';
import '../publication.dart';

/// Une photo de la grille.
class TuileMoment {
  const TuileMoment({
    required this.photoUrl,
    required this.libelle,
    required this.onPresse,
    this.plusieursPhotos = false,
    this.auteur,
    this.onPresseAuteur,
  });

  final String? photoUrl;

  /// "Forno Rosso, 16 octobre" — lu par les lecteurs d'écran.
  final String libelle;
  final VoidCallback onPresse;

  /// D'autres photos derrière celle-ci : deux carrés superposés dans le
  /// coin, comme un carrousel sur Instagram.
  final bool plusieursPhotos;

  /// Publié par quelqu'un d'autre que la personne du profil (l'onglet de
  /// ses tags) : sa tête, en bas à gauche de la photo. `null` : rien.
  final ({String pseudo, String? photoUrl})? auteur;

  /// Sa tête touchée : son profil, pas le moment.
  final VoidCallback? onPresseAuteur;
}

/// L'album d'un profil, comme celui de l'iPhone : une seule grille de trois
/// colonnes, sans coupure entre les mois. Un sliver, à poser dans la page
/// du profil. Des rectangles debout, comme la photo d'un moment dans le
/// Fil ([TablPublication.proportionPhoto]) : la grille montre la même photo,
/// pas un carré coupé dedans.
///
/// La date ne prend pas de place dans la grille : à chaque mise en page,
/// [onPeriodeEnHaut] reçoit la période de la rangée cachée sous le haut de
/// l'écran (`null` tant que l'album n'y est pas arrivé), que l'écran
/// affiche sur un voile flouté ([TablVoilePeriode]).
class TablAlbumMoments extends StatelessWidget {
  const TablAlbumMoments({
    super.key,
    required this.tuiles,
    required this.periodes,
    required this.onPeriodeEnHaut,
  });

  final List<TuileMoment> tuiles;

  /// Une par rangée de trois ("Juin – août 2026").
  final List<String> periodes;

  final ValueChanged<String?> onPeriodeEnHaut;

  static const double _espace = 2;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, contraintes) {
        final largeur = (contraintes.crossAxisExtent - 2 * _espace) / 3;
        final hauteur = largeur * TablPublication.proportionPhoto;
        // Ce qui de l'album est déjà passé sous le haut de l'écran (sous
        // les bandes épinglées comprises).
        final cache = contraintes.scrollOffset + contraintes.overlap;
        final String? enHaut = cache <= 0 || periodes.isEmpty
            ? null
            : periodes[(cache ~/ (hauteur + _espace)).clamp(
                0,
                periodes.length - 1,
              )];
        // Pendant la mise en page, l'écran ne peut pas changer : il
        // l'apprend juste après.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => onPeriodeEnHaut(enHaut),
        );
        return SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: _espace,
            crossAxisSpacing: _espace,
            childAspectRatio: 1 / TablPublication.proportionPhoto,
          ),
          itemCount: tuiles.length,
          itemBuilder: (context, i) => _Tuile(
            tuile: tuiles[i],
            largeur: largeur,
            hauteur: hauteur,
            // Seul le premier écran arrive en cascade ; plus bas, les
            // photos apparaissent simplement en défilant.
            rang: i < 12 ? i : 0,
          ),
        );
      },
    );
  }
}

/// La période de la rangée du haut de l'album (« Juin – août 2026 »), sur
/// un voile flouté posé sur les photos, comme l'album de l'iPhone. Absente
/// tant que [periode] est `null`.
class TablVoilePeriode extends StatelessWidget {
  const TablVoilePeriode({super.key, required this.periode});

  final String? periode;

  static const double hauteur = 40;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final texte = periode;
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: texte == null ? 0 : 1,
        duration: const Duration(milliseconds: 200),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              height: hauteur,
              width: double.infinity,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.margeEcran,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    c.fond.withValues(alpha: 0.86),
                    c.fond.withValues(alpha: 0.5),
                  ],
                ),
              ),
              child: Text(
                texte ?? '',
                style: c.nom.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile({
    required this.tuile,
    required this.largeur,
    required this.hauteur,
    required this.rang,
  });

  final TuileMoment tuile;
  final double largeur;
  final double hauteur;

  /// Ordre d'apparition : les tuiles arrivent l'une après l'autre.
  final int rang;

  @override
  Widget build(BuildContext context) {
    final retard = (rang.clamp(0, 12)) * 35;
    final duree = 380 + retard;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: duree),
      curve: Interval(retard / duree, 1, curve: Curves.easeOutCubic),
      builder: (context, v, enfant) => Opacity(
        opacity: v,
        child: Transform.scale(scale: 0.94 + 0.06 * v, child: enfant),
      ),
      child: Semantics(
        button: true,
        label: tuile.libelle,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: tuile.onPresse,
          child: SizedBox(
            width: largeur,
            height: hauteur,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _Photo(url: tuile.photoUrl),
                if (tuile.plusieursPhotos)
                  const Positioned(
                    top: 7,
                    right: 7,
                    child: TablSignePlusieursPhotos(),
                  ),
                if (tuile.auteur case final auteur?)
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: TablVersProfil(
                      pseudo: auteur.pseudo,
                      onPresse: tuile.onPresseAuteur,
                      child: _TeteAuteur(
                        pseudo: auteur.pseudo,
                        photoUrl: auteur.photoUrl,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La tête de qui a publié la photo, cerclée de blanc pour se détacher
/// de n'importe quelle photo.
class _TeteAuteur extends StatelessWidget {
  const _TeteAuteur({required this.pseudo, required this.photoUrl});

  final String pseudo;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final nuit = TablCouleurs.nuit;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: nuit.texte, width: 2),
        boxShadow: nuit.ombreCarte,
      ),
      // Profil : la tuile l'enveloppe de TablVersProfil.
      child: TablAvatar(pseudo: pseudo, photoUrl: photoUrl, rayon: 12),
    );
  }
}

/// La photo d'un moment, ou un fond neutre s'il n'en a pas — partagée
/// entre la tuile et le moment agrandi pour que le vol reste fluide.
class _Photo extends StatelessWidget {
  const _Photo({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return ColoredBox(
      color: c.plein,
      child: url == null
          ? Center(child: Icon(Icons.restaurant_rounded, color: c.texteDetail))
          : SizedBox.expand(child: TablImageReseau(url!)),
    );
  }
}

/// Le vol d'une photo entre sa tuile et le moment agrandi : en ligne
/// droite, comme la galerie de l'iPhone (l'arc par défaut de Material
/// fait un détour).
RectTween volEnLigneDroite(Rect? debut, Rect? fin) =>
    RectTween(begin: debut, end: fin);

/// La même photo, pour le moment agrandi (voir [TablAlbumMoments]).
class TablPhotoMoment extends StatelessWidget {
  const TablPhotoMoment({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) => _Photo(url: url);
}

/// Deux carrés arrondis superposés, celui de devant plein : il y a
/// d'autres photos derrière. Ivoire, avec une ombre pour rester lisible
/// sur n'importe quelle photo.
class TablSignePlusieursPhotos extends StatelessWidget {
  const TablSignePlusieursPhotos({super.key});

  static const double taille = 18;

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: taille,
    child: CustomPaint(painter: _PeintreCarres()),
  );
}

class _PeintreCarres extends CustomPainter {
  const _PeintreCarres();

  @override
  void paint(Canvas canvas, Size size) {
    final cote = size.width * 0.74;
    final rayon = Radius.circular(size.width * 0.16);
    final derriere = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - cote, 0, cote, cote),
      rayon,
    );
    final devant = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, size.height - cote, cote, cote),
      rayon,
    );
    final ombre = Paint()
      ..color = TablSurPhoto.encre.withValues(alpha: 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    canvas
      ..drawRRect(derriere.shift(const Offset(0, 0.5)), ombre)
      ..drawRRect(devant.shift(const Offset(0, 0.5)), ombre);
    // Le carré de derrière n'est qu'un contour, visible là où celui de
    // devant ne le cache pas.
    canvas.drawRRect(
      derriere.deflate(0.8),
      Paint()
        ..color = TablSurPhoto.ivoire
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Un liseré sombre autour de celui de devant le détache du contour.
    canvas
      ..drawRRect(
        devant.inflate(1.2),
        Paint()..color = TablSurPhoto.encre.withValues(alpha: 0.3),
      )
      ..drawRRect(devant, Paint()..color = TablSurPhoto.ivoire);
  }

  @override
  bool shouldRepaint(_PeintreCarres ancien) => false;
}
