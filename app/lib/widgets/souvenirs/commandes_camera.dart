import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'verre_camera.dart';

/// « Importer », à gauche du déclencheur tant qu'aucune photo n'est prise :
/// la photothèque du téléphone. Sans fond derrière, comme tout ce qui est
/// posé sur le viseur.
class BoutonImporterCamera extends StatelessWidget {
  const BoutonImporterCamera({
    super.key,
    required this.libelle,
    required this.onPresse,
  });

  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPresse,
      child: SizedBox(
        height: 44,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 26,
              color: c.texte,
              shadows: TablSurPhoto.ombreTexte,
            ),
            const SizedBox(width: 8),
            Text(
              libelle,
              style: TablTokens.policeCreation.copyWith(
                fontSize: 15,
                shadows: TablSurPhoto.ombreTexte,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une icône posée sur le viseur, sans fond derrière (le flash) : 44 px
/// pour le doigt, une ombre pour la lire.
class BoutonIconeCamera extends StatelessWidget {
  const BoutonIconeCamera({
    super.key,
    required this.icone,
    required this.libelle,
    required this.onPresse,
    this.enAccent = false,
  });

  final IconData icone;

  /// Lu par les lecteurs d'écran et affiché en info-bulle.
  final String libelle;
  final VoidCallback onPresse;

  /// L'icône en accent : le réglage est forcé (flash activé).
  final bool enAccent;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Tooltip(
      message: libelle,
      child: Semantics(
        button: true,
        label: libelle,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: SizedBox.square(
            dimension: TablTokens.tailleRond,
            child: Icon(
              icone,
              size: 26,
              color: enAccent ? c.accentTexte : c.texte,
              shadows: TablSurPhoto.ombreTexte,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sous le viseur, au centre : l'objectif, comme l'appareil photo de
/// l'iPhone (« 0,5 » et « 1× »). Les libellés arrivent prêts ; [choisi]
/// est le rang de celui qui filme.
class SelecteurObjectifCamera extends StatelessWidget {
  const SelecteurObjectifCamera({
    super.key,
    required this.libelles,
    required this.libellesLecteur,
    required this.choisi,
    required this.onChoisir,
  });

  final List<String> libelles;

  /// Pour les lecteurs d'écran (« Grand angle », « Objectif principal »).
  final List<String> libellesLecteur;
  final int choisi;
  final ValueChanged<int> onChoisir;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TablSurPhoto.ivoire08,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < libelles.length; i++)
              Semantics(
                button: true,
                selected: i == choisi,
                label: libellesLecteur[i],
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => onChoisir(i),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == choisi
                            ? TablSurPhoto.ivoire18
                            : Colors.transparent,
                      ),
                      child: Text(
                        libelles[i],
                        maxLines: 1,
                        style: TablTokens.policeCreation.copyWith(
                          fontSize: i == choisi ? 13 : 12,
                          color: i == choisi ? c.accentTexte : c.texte,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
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

/// Sous le viseur, à droite : retourner la caméra (selfie), comme sur
/// Instagram. Sur le noir, pas sur la photo : un rond discret.
class BoutonRetournerCamera extends StatelessWidget {
  const BoutonRetournerCamera({
    super.key,
    required this.libelle,
    required this.onPresse,
  });

  /// Lu par les lecteurs d'écran et affiché en info-bulle.
  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Tooltip(
      message: libelle,
      child: Semantics(
        button: true,
        label: libelle,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: TablTokens.tailleRond,
            height: TablTokens.tailleRond,
            decoration: const BoxDecoration(
              color: TablSurPhoto.ivoire12,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.flip_camera_ios_outlined,
              size: 23,
              color: c.texte,
            ),
          ),
        ),
      ),
    );
  }
}

/// Le bouton clair de la caméra : « OK » de la visionneuse.
class BoutonClairCamera extends StatelessWidget {
  const BoutonClairCamera({
    super.key,
    required this.libelle,
    required this.onPresse,
  });

  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) => _pilule(TablCouleurs.nuit);

  Widget _pilule(TablCouleurs c) {
    return Material(
      color: c.texte,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onPresse,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: 44,
            child: Center(
              widthFactor: 1,
              child: Text(
                libelle,
                maxLines: 1,
                style: TablTokens.policeCreation.copyWith(
                  color: c.fond,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ce qui apparaît un instant au-dessus de la pile après chaque photo :
/// « 3 photos gardées ».
class CompteurPhotosCamera extends StatelessWidget {
  const CompteurPhotosCamera({
    super.key,
    required this.nombre,
    required this.libelle,
    required this.visible,
  });

  final int nombre;
  final String libelle;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.3),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutBack,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 220),
          child: VerreCamera(
            arrondi: 15,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: 30,
              child: Center(
                widthFactor: 1,
                child: Text(
                  '$nombre $libelle',
                  maxLines: 1,
                  style: TablTokens.policeCreation.copyWith(
                    fontSize: 13.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Au centre du viseur, quand il n'y a pas d'image à montrer : caméra
/// refusée ou absente.
class MessageViseurCamera extends StatelessWidget {
  const MessageViseurCamera({
    super.key,
    required this.titre,
    required this.detail,
  });

  final String titre;
  final String detail;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.no_photography_outlined, size: 34, color: c.texteDetail),
          const SizedBox(height: 12),
          Text(
            titre,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: c.texte,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: c.texteDetail,
              fontSize: 13.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
