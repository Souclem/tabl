import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../image_reseau.dart';

/// Une photo de la grille.
class TuileMoment {
  const TuileMoment({
    required this.cleHero,
    required this.photoUrl,
    required this.libelle,
    required this.onPresse,
    this.marquant = false,
  });

  /// Relie la tuile au moment agrandi : la photo vole de l'une à l'autre.
  final Object cleHero;
  final String? photoUrl;

  /// "Forno Rosso, 16 octobre" — lu par les lecteurs d'écran.
  final String libelle;
  final VoidCallback onPresse;

  /// Coup de cœur : petit cœur doré dans le coin.
  final bool marquant;
}

/// L'album d'un profil, comme celui de l'iPhone : une seule grille de trois
/// colonnes, carrée, sans coupure entre les mois. Un sliver, à poser dans
/// la page du profil.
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
        final cote = (contraintes.crossAxisExtent - 2 * _espace) / 3;
        // Ce qui de l'album est déjà passé sous le haut de l'écran (sous
        // les bandes épinglées comprises).
        final cache = contraintes.scrollOffset + contraintes.overlap;
        final String? enHaut = cache <= 0 || periodes.isEmpty
            ? null
            : periodes[(cache ~/ (cote + _espace)).clamp(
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
          ),
          itemCount: tuiles.length,
          itemBuilder: (context, i) => _Tuile(
            tuile: tuiles[i],
            taille: cote,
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
  const _Tuile({required this.tuile, required this.taille, required this.rang});

  final TuileMoment tuile;
  final double taille;

  /// Ordre d'apparition : les tuiles arrivent l'une après l'autre.
  final int rang;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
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
            width: taille,
            height: taille,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(
                  tag: tuile.cleHero,
                  createRectTween: volEnLigneDroite,
                  child: _Photo(url: tuile.photoUrl),
                ),
                if (tuile.marquant)
                  Positioned(
                    top: 7,
                    right: 7,
                    child: Icon(
                      Icons.favorite_rounded,
                      size: 17,
                      color: c.accentSurPhoto,
                      shadows: const [
                        Shadow(color: Colors.black54, blurRadius: 6),
                      ],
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
