import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tabl_theme.dart';
import '../../theme/tokens.dart';
import 'feuille_creation.dart';

const _c = TablCouleurs.nuit;

/// « La recette », pour un repas fait chez soi ou chez quelqu'un : une
/// photo (prise ou choisie dans la photothèque), quelques lignes, ou les
/// deux. Sombre, comme les autres feuilles de la finalisation.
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
    this.photo,
    this.compteur,
  });

  final TextEditingController controleur;

  /// Au-delà, le champ n'accepte plus rien.
  final int longueurMax;
  final ValueChanged<String> onChanged;
  final VoidCallback onPrendrePhoto;
  final VoidCallback onChoisirPhoto;
  final VoidCallback onRetirerPhoto;
  final VoidCallback onValider;

  /// La photo de la recette ; `null` : les deux boutons pour en ajouter une.
  final ImageProvider? photo;

  /// « 3 850 / 4 000 », quand la limite approche.
  final String? compteur;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    return TablCadreFeuilleCreation(
      titre: 'La recette',
      note: 'facultatif',
      libelleAction: 'OK',
      onAction: onValider,
      contenu: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TablRubriqueCreation('En photo', premiere: true),
          if (photo != null)
            _Photo(image: photo, onRetirer: onRetirerPhoto)
          else
            Row(
              children: [
                Expanded(
                  child: _BoutonPhoto(
                    icone: Icons.photo_camera_outlined,
                    libelle: 'Appareil photo',
                    onPresse: onPrendrePhoto,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BoutonPhoto(
                    icone: Icons.photo_library_outlined,
                    libelle: 'Photothèque',
                    onPresse: onChoisirPhoto,
                  ),
                ),
              ],
            ),
          const TablRubriqueCreation('Par écrit'),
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
          height: 76,
          decoration: BoxDecoration(
            color: _c.bord,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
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

class _Photo extends StatelessWidget {
  const _Photo({required this.image, required this.onRetirer});

  final ImageProvider image;
  final VoidCallback onRetirer;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 200,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(image: image, fit: BoxFit.cover, gaplessPlayback: true),
            Positioned(
              top: 8,
              right: 8,
              child: Semantics(
                button: true,
                label: 'Retirer la photo',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onRetirer,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: TablSurPhoto.encre.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: TablSurPhoto.ivoire,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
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
          indication: 'Les ingrédients, les étapes…',
          styleIndication: style.copyWith(color: _c.texteIndication),
        ),
      ),
    );
  }
}
