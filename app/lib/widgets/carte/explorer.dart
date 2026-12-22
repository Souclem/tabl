import 'package:flutter/material.dart';

import '../../theme/apparence.dart';
import '../../theme/tokens.dart';
import '../image_reseau.dart';

import '../../l10n/textes.dart';

/// Un filtre actif, qu'on retire d'un tap sur sa croix (« Dîner ✕ »).
class TablPuceRetirable extends StatelessWidget {
  const TablPuceRetirable({
    super.key,
    required this.libelle,
    required this.onRetirer,
  });

  final String libelle;
  final VoidCallback onRetirer;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      label: tr.retirerLeFiltreLibelle(libelle),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onRetirer,
        // Un filtre choisi : une pastille de la couleur du texte.
        child: Container(
          height: TablTokens.hauteurPastille,
          padding: const EdgeInsets.only(left: 13, right: 10),
          decoration: BoxDecoration(
            color: c.texte,
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(libelle, style: c.pastille.copyWith(color: c.surTexte)),
              const SizedBox(width: TablTokens.espaceXs + 2),
              Icon(Icons.close_rounded, size: 15, color: c.surTexte),
            ],
          ),
        ),
      ),
    );
  }
}

/// La photo d'un lieu, ou à défaut sa première lettre sur un fond sombre
/// — jamais une image inventée.
class TablPhotoLieu extends StatelessWidget {
  const TablPhotoLieu({
    super.key,
    required this.nom,
    required this.url,
    this.taille = 64,
    this.rayon = TablTokens.arrondiM - 2,
    this.tailleLettre,
  });

  final String nom;
  final String? url;

  /// `null` : prend toute la place qu'on lui donne.
  final double? taille;
  final double rayon;
  final double? tailleLettre;

  @override
  Widget build(BuildContext context) {
    final lettre = nom.trim().isEmpty ? '·' : nom.trim()[0].toUpperCase();
    final palette = PaletteExplorer.of(context);
    final repli = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.action, palette.repliBas],
        ),
      ),
      child: Align(
        alignment: const Alignment(0.75, 0.65),
        child: Text(
          lettre,
          style: TablTokens.titreAccueil.copyWith(
            fontSize: tailleLettre ?? (taille ?? 120) * 0.42,
            color: palette.c.bordFort,
          ),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(rayon),
      child: SizedBox(
        width: taille,
        height: taille,
        child: url == null ? repli : TablImageReseau(url!, erreur: repli),
      ),
    );
  }
}
