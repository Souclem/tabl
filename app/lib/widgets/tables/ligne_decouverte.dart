import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

import '../../l10n/textes.dart';

/// Une adresse "À découvrir" (megaprompt Bloc 3, règles 38, 78). CTA
/// principal toujours "Garder" — jamais "On y va ?" ici (règle 37, 102).
class TablLigneDecouverte extends StatelessWidget {
  const TablLigneDecouverte({
    super.key,
    required this.restaurantNom,
    required this.sousTitreLieu,
    required this.connaisseursTexte,
    required this.dejaGarde,
    required this.onBasculerGarder,
    required this.onVoirSurLaCarte,
    this.emotions = const [],
  });

  final String restaurantNom;
  final String sousTitreLieu;
  final String connaisseursTexte;
  final List<String> emotions;
  final bool dejaGarde;
  final ValueChanged<bool> onBasculerGarder;
  final VoidCallback onVoirSurLaCarte;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TablTokens.espaceM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(restaurantNom, style: c.corps),
                    Text(
                      sousTitreLieu,
                      style: c.detail.copyWith(color: c.texteDetail),
                    ),
                  ],
                ),
              ),
              if (emotions.isNotEmpty) Text(emotions.join(' ')),
            ],
          ),
          const SizedBox(height: 2),
          Text(connaisseursTexte, style: c.detail),
          const SizedBox(height: TablTokens.espaceS),
          // L'un sous l'autre quand les deux ne tiennent pas côte à côte.
          Wrap(
            spacing: TablTokens.espaceS,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton(
                onPressed: () => onBasculerGarder(!dejaGarde),
                style: OutlinedButton.styleFrom(
                  backgroundColor: dejaGarde ? c.accent : null,
                  foregroundColor: dejaGarde ? c.surAccent : c.texte,
                ),
                child: Text(dejaGarde ? tr.garde : tr.garder),
              ),
              TextButton(
                onPressed: onVoirSurLaCarte,
                child: Text(tr.voirSurLaCarte),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
