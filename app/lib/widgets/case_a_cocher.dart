import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Une case à cocher suivie de son texte (« J'ai 16 ans ou plus »). Toute
/// la ligne se touche, et fait au moins 44 px de haut. Comme les champs,
/// elle ne valide rien : le message d'[erreur] lui est donné tout prêt.
class TablCaseACocher extends StatelessWidget {
  const TablCaseACocher({
    super.key,
    required this.libelle,
    required this.cochee,
    required this.onChange,
    this.erreur,
    this.actif = true,
  });

  final String libelle;
  final bool cochee;
  final ValueChanged<bool> onChange;

  /// Message à afficher sous la case. `null` = pas d'erreur.
  final String? erreur;
  final bool actif;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final enErreur = erreur != null;
    final bord = enErreur ? c.erreur : (cochee ? c.accentTexte : c.trait);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          checked: cochee,
          enabled: actif,
          child: InkWell(
            onTap: actif ? () => onChange(!cochee) : null,
            borderRadius: BorderRadius.circular(TablTokens.arrondiM),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: cochee ? c.accentTexte : null,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: bord, width: 1.5),
                    ),
                    child: cochee
                        ? Icon(Icons.check_rounded, size: 16, color: c.fond)
                        : null,
                  ),
                  const SizedBox(width: TablTokens.espaceM),
                  Expanded(child: Text(libelle, style: c.corps)),
                ],
              ),
            ),
          ),
        ),
        if (enErreur)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline_rounded, size: 14, color: c.erreur),
              const SizedBox(width: TablTokens.espaceXs),
              Expanded(
                child: Text(erreur!, style: c.petit.copyWith(color: c.erreur)),
              ),
            ],
          ),
      ],
    );
  }
}
