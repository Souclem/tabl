import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../avatar.dart';
import '../verre.dart';

import '../../l10n/textes.dart';

/// Ce que deux personnes ont vécu ensemble à table, en haut du profil de
/// l'autre : « Toi & Arthur ».
class TablCarteDuo extends StatelessWidget {
  const TablCarteDuo({
    super.key,
    required this.monPseudo,
    required this.sonPseudo,
    required this.depuis,
    required this.resume,
    required this.onRevoir,
    this.maPhotoUrl,
    this.saPhotoUrl,
  });

  final String monPseudo;
  final String? maPhotoUrl;
  final String sonPseudo;
  final String? saPhotoUrl;

  /// "À table ensemble depuis mars 2025".
  final String depuis;

  /// "7 moments ensemble, dans 5 adresses. Le dernier : …".
  final String resume;
  final VoidCallback onRevoir;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    Widget tete(String pseudo, String? photo) => Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: c.pleinBas, shape: BoxShape.circle),
      // Profil : « Toi & Léa », sur son profil : on y est déjà.
      child: TablAvatar(pseudo: pseudo, photoUrl: photo, rayon: 22),
    );
    return _Carte(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.espaceM,
        TablTokens.espaceM,
        TablTokens.espaceM,
        TablTokens.espaceXs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 74,
                height: 48,
                child: Stack(
                  children: [
                    Positioned(left: 26, child: tete(sonPseudo, saPhotoUrl)),
                    tete(monPseudo, maPhotoUrl),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.toiSonPseudo(sonPseudo),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.titreFeuille,
                    ),
                    const SizedBox(height: 2),
                    Text(depuis, style: c.detail),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(resume, style: c.corps.copyWith(color: c.texteDoux)),
          TextButton.icon(
            onPressed: onRevoir,
            style: TextButton.styleFrom(
              foregroundColor: c.accentTexte,
              padding: EdgeInsets.zero,
            ),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward_rounded, size: 17),
            label: Text(tr.revoirVosMoments),
          ),
        ],
      ),
    );
  }
}

/// Fond de la carte : une carte pleine, posée sur le fond.
class _Carte extends StatelessWidget {
  const _Carte({
    required this.child,
    this.padding = const EdgeInsets.all(TablTokens.espaceM),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) =>
      TablCartePleine(padding: padding, child: child);
}
