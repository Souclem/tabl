import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'avatar.dart';

/// Un proche à qui demander un avis : sa tête, son nom, sa dernière
/// visite, son ressenti, et une coche d'accent s'il est choisi.
class TablChoixProche extends StatelessWidget {
  const TablChoixProche({
    super.key,
    required this.pseudo,
    required this.photoUrl,
    required this.detail,
    required this.choisi,
    required this.onPresse,
    this.emoji,
  });

  final String pseudo;
  final String? photoUrl;

  /// "Dernière visite il y a 3 semaines".
  final String detail;
  final String? emoji;
  final bool choisi;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      selected: choisi,
      label: '$pseudo. $detail',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          // Choisi : bordé et coché de la couleur du texte (la règle du
          // choisi).
          decoration: BoxDecoration(
            color: c.pleinBas,
            borderRadius: BorderRadius.circular(TablTokens.arrondiM),
            border: Border.all(
              color: choisi ? c.texte : c.bord,
              width: choisi ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              // Profil : on choisit à qui demander, la toucher le coche.
              TablAvatar(pseudo: pseudo, photoUrl: photoUrl, rayon: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pseudo, style: c.nom),
                    Text(detail, style: c.petit.copyWith(color: c.texteDetail)),
                  ],
                ),
              ),
              if (emoji != null) ...[
                Text(emoji!, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
              ],
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: choisi ? c.texte : null,
                  border: Border.all(
                    color: choisi ? c.texte : c.bordFort,
                    width: 1.5,
                  ),
                ),
                child: choisi
                    ? Icon(Icons.check_rounded, size: 14, color: c.surTexte)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une réponse en un toucher (« 😍 Oui, vas-y ») : grande, teintée
/// d'accent quand on l'a choisie.
class TablChoixReponse extends StatelessWidget {
  const TablChoixReponse({
    super.key,
    required this.emoji,
    required this.libelle,
    required this.choisie,
    required this.onPresse,
  });

  final String emoji;
  final String libelle;
  final bool choisie;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      selected: choisie,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: TablTokens.espaceM),
          decoration: BoxDecoration(
            color: choisie
                ? Color.alphaBlend(
                    c.accentTexte.withValues(alpha: 0.1),
                    c.pleinBas,
                  )
                : c.pleinBas,
            borderRadius: BorderRadius.circular(TablTokens.arrondiM),
            border: Border.all(
              color: choisie ? c.accentTexte.withValues(alpha: 0.6) : c.bord,
            ),
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Text(
                libelle,
                style: c.bouton.copyWith(
                  color: choisie ? c.accentTexte : c.texte,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
