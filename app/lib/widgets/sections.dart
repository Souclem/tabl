import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'verre.dart';

/// Une rubrique en capitales au-dessus d'une section (« NOUVELLES »,
/// « AVEC QUI TU PARTAGES TES TABLES »…). Ne prend pas de marge sur les
/// côtés : elle s'aligne sur ce qu'elle surmonte.
class TablTitreSection extends StatelessWidget {
  const TablTitreSection({super.key, required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(texte.toUpperCase(), style: c.rubrique),
    );
  }
}

/// Des lignes groupées dans une carte pleine, séparées d'un trait fin
/// (comme une liste groupée d'iOS) : notifications, demandes, personnes.
///
/// Le trait commence à [retrait] du bord, sous le texte plutôt que sous
/// la photo : par défaut, la marge plus une photo de 44 et son écart.
class TablListeGroupee extends StatelessWidget {
  const TablListeGroupee({
    super.key,
    required this.lignes,
    this.retrait = TablTokens.margeEcran + TablTokens.tailleRond + 12,
  });

  final List<Widget> lignes;
  final double retrait;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return TablCartePleine(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < lignes.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: retrait,
                color: c.bordFin,
              ),
            lignes[i],
          ],
        ],
      ),
    );
  }
}
