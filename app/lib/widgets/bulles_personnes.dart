import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'avatar.dart';

import '../l10n/textes.dart';

/// Une personne montrée par sa tête, dans une bulle.
class BullePersonne {
  const BullePersonne({required this.pseudo, this.photoUrl, this.onPresse});

  final String pseudo;
  final String? photoUrl;

  /// Ouvre son profil ; `null` : pas touchable.
  final VoidCallback? onPresse;
}

/// Les têtes de plusieurs personnes, qui se chevauchent un peu — « avec
/// qui » se lit d'un coup d'œil, comme les « aimé par » d'Instagram. La
/// première est au-dessus des autres.
class TablBullesPersonnes extends StatelessWidget {
  const TablBullesPersonnes({
    super.key,
    required this.bulles,
    this.taille = 32,
  });

  final List<BullePersonne> bulles;

  /// Diamètre d'une bulle, contour compris.
  final double taille;

  @override
  Widget build(BuildContext context) {
    if (bulles.isEmpty) return const SizedBox.shrink();
    final pas = taille * 0.7;
    return SizedBox(
      width: taille + pas * (bulles.length - 1),
      height: taille,
      child: Stack(
        children: [
          // Peintes de la dernière à la première : la première recouvre
          // les suivantes.
          for (var i = bulles.length - 1; i >= 0; i--)
            Positioned(
              left: pas * i,
              child: _Bulle(bulle: bulles[i], taille: taille),
            ),
        ],
      ),
    );
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle({required this.bulle, required this.taille});

  final BullePersonne bulle;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final tete = Container(
      width: taille,
      height: taille,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: TablCouleurs.of(context).fond,
        shape: BoxShape.circle,
      ),
      // Profil : la bulle l'ouvre par bulle.onPresse, juste en dessous.
      child: TablAvatar(
        pseudo: bulle.pseudo,
        photoUrl: bulle.photoUrl,
        rayon: taille / 2 - 2,
      ),
    );
    return Semantics(
      button: bulle.onPresse != null,
      label: bulle.onPresse != null
          ? tr.voirLeProfilDePseudo(bulle.pseudo)
          : bulle.pseudo,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: bulle.onPresse,
        behavior: HitTestBehavior.opaque,
        child: tete,
      ),
    );
  }
}

/// Une personne à choisir, par sa tête et son pseudo : cerclée d'accent,
/// une coche au coin, une fois choisie.
class TablVisageAChoisir extends StatelessWidget {
  const TablVisageAChoisir({
    super.key,
    required this.pseudo,
    required this.choisi,
    required this.onPresse,
    this.photoUrl,
  });

  final String pseudo;
  final String? photoUrl;
  final bool choisi;
  final VoidCallback onPresse;

  static const _taille = 58.0;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      selected: choisi,
      label: pseudo,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: _taille + 8,
              height: _taille + 8,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  AnimatedContainer(
                    duration: TablTokens.dureeCourte,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: choisi
                            ? c.accent
                            : c.accent.withValues(alpha: 0),
                        width: 2.5,
                      ),
                    ),
                    // Profil : une personne à choisir, la toucher la coche.
                    child: TablAvatar(
                      pseudo: pseudo,
                      photoUrl: photoUrl,
                      rayon: _taille / 2 - 2,
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: AnimatedScale(
                      duration: TablTokens.dureeCourte,
                      scale: choisi ? 1 : 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: c.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.plein, width: 2),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: c.surAccent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              pseudo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: c.petit.copyWith(
                fontWeight: FontWeight.w700,
                color: c.texte,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
