import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tabl_theme.dart';
import '../../theme/tokens.dart';
import '../visionneuse_zoom.dart';
import 'feuille_creation.dart';

import '../../l10n/textes.dart';

const _c = TablCouleurs.nuit;

/// « La recette », pour un repas fait chez soi ou chez quelqu'un : des
/// photos (prises ou choisies dans la photothèque, [photosMax] au plus),
/// quelques lignes, ou les deux. Sombre, comme les autres feuilles de la
/// finalisation. Une photo touchée s'ouvre en grand, à lire et agrandir
/// ([TablVisionneuseZoom]).
class TablFeuilleRecette extends StatelessWidget {
  const TablFeuilleRecette({
    super.key,
    required this.controleur,
    required this.longueurMax,
    required this.onChanged,
    required this.onPrendrePhoto,
    required this.onChoisirPhoto,
    required this.onRetirerPhoto,
    required this.onValider,
    required this.photosMax,
    this.photos = const [],
    this.compteur,
  });

  final TextEditingController controleur;

  /// Au-delà, le champ n'accepte plus rien.
  final int longueurMax;
  final ValueChanged<String> onChanged;
  final VoidCallback onPrendrePhoto;
  final VoidCallback onChoisirPhoto;

  /// La photo à ce rang.
  final ValueChanged<int> onRetirerPhoto;
  final VoidCallback onValider;

  /// Les photos de la recette, dans l'ordre ; aucune : les deux boutons
  /// pour en ajouter.
  final List<ImageProvider> photos;

  /// Au-delà, plus de quoi en ajouter.
  final int photosMax;

  /// « 3 850 / 4 000 », quand la limite approche.
  final String? compteur;

  static const double _hauteurVignette = 132;

  @override
  Widget build(BuildContext context) {
    return TablCadreFeuilleCreation(
      titre: tr.laRecette,
      libelleAction: tr.ok,
      onAction: onValider,
      contenu: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TablRubriqueCreation(tr.enPhoto, premiere: true),
          if (photos.isEmpty)
            Row(
              children: [
                Expanded(
                  child: _BoutonPhoto(
                    icone: Icons.photo_camera_outlined,
                    libelle: tr.appareilPhoto,
                    onPresse: onPrendrePhoto,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BoutonPhoto(
                    icone: Icons.photo_library_outlined,
                    libelle: tr.phototheque,
                    onPresse: onChoisirPhoto,
                  ),
                ),
              ],
            )
          else
            SizedBox(
              height: _hauteurVignette,
              child: ListView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                children: [
                  for (final (i, image) in photos.indexed) ...[
                    _Photo(
                      image: image,
                      rang: i + 1,
                      onOuvrir: () => TablVisionneuseZoom.ouvrir(
                        context,
                        nombre: photos.length,
                        depart: i,
                        photo: (_, j) => Image(
                          image: photos[j],
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                        ),
                      ),
                      onRetirer: () => onRetirerPhoto(i),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (photos.length < photosMax) ...[
                    _AjoutCompact(
                      icone: Icons.photo_camera_outlined,
                      libelle: tr.appareilPhoto,
                      onPresse: onPrendrePhoto,
                    ),
                    const SizedBox(width: 8),
                    _AjoutCompact(
                      icone: Icons.photo_library_outlined,
                      libelle: tr.phototheque,
                      onPresse: onChoisirPhoto,
                    ),
                  ],
                ],
              ),
            ),
          TablRubriqueCreation(tr.parEcrit),
          _Champ(
            controleur: controleur,
            longueurMax: longueurMax,
            onChanged: onChanged,
          ),
          if (compteur case final compteur?)
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 4),
              child: Text(
                compteur,
                textAlign: TextAlign.right,
                style: TablTokens.policeCreation.copyWith(
                  fontSize: 12,
                  color: _c.texteDetail,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Ajouter une photo de plus, à côté de celles déjà là : l'icône seule.
class _AjoutCompact extends StatelessWidget {
  const _AjoutCompact({
    required this.icone,
    required this.libelle,
    required this.onPresse,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: Container(
          width: 64,
          decoration: BoxDecoration(
            color: _c.bord,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 16, color: _c.texteDoux),
              const SizedBox(height: 2),
              Icon(icone, size: 22, color: _c.texte),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoutonPhoto extends StatelessWidget {
  const _BoutonPhoto({
    required this.icone,
    required this.libelle,
    required this.onPresse,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: Container(
          // 76 px, plus si le texte du téléphone est plus grand.
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: _c.bord,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, size: 22, color: _c.texte),
              const SizedBox(height: 6),
              Text(
                libelle,
                style: TablTokens.policeCreation.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: _c.texteDoux,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une photo de la recette, en vignette : touchée, elle s'ouvre en grand ;
/// la croix la retire.
class _Photo extends StatelessWidget {
  const _Photo({
    required this.image,
    required this.rang,
    required this.onOuvrir,
    required this.onRetirer,
  });

  final ImageProvider image;
  final int rang;
  final VoidCallback onOuvrir;
  final VoidCallback onRetirer;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: tr.photoValeurDeLaRecette(rang),
            child: GestureDetector(
              onTap: onOuvrir,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image(
                  image: image,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Semantics(
              button: true,
              label: tr.retirerLaPhotoRang(rang),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onRetirer,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: TablSurPhoto.encre.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: TablSurPhoto.ivoire,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Champ extends StatelessWidget {
  const _Champ({
    required this.controleur,
    required this.longueurMax,
    required this.onChanged,
  });

  final TextEditingController controleur;
  final int longueurMax;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final style = TablTokens.policeCreation.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 22 / 16,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _c.bord,
        borderRadius: BorderRadius.circular(18),
      ),
      child: TextField(
        controller: controleur,
        onChanged: onChanged,
        minLines: 5,
        maxLines: 12,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [LengthLimitingTextInputFormatter(longueurMax)],
        style: style,
        cursorColor: _c.accent,
        decoration: TablTheme.champNu(
          indication: tr.lesIngredientsLesEtapes,
          styleIndication: style.copyWith(color: _c.texteIndication),
        ),
      ),
    );
  }
}
