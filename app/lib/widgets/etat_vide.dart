import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Ce qu'un écran montre quand il n'a encore rien : une icône dans un rond
/// plein, une phrase, ce qui apparaîtra ici, et parfois une action.
///
/// Composant pur : reçoit ses textes prêts à afficher ; [action] est un
/// bouton déjà construit par l'écran (seulement s'il remplit l'écran).
class TablEtatVide extends StatelessWidget {
  const TablEtatVide({
    super.key,
    required this.icone,
    required this.titre,
    this.texte,
    this.action,
  });

  final IconData icone;
  final String titre;

  /// Ce qui apparaîtra ici (« Quand quelqu'un aimera vos moments… »).
  final String? texte;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TablTokens.espaceXl,
        vertical: TablTokens.espaceXl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: c.plein,
              shape: BoxShape.circle,
              border: Border.all(color: c.bordFin),
            ),
            child: Icon(icone, size: 26, color: c.texteDoux),
          ),
          const SizedBox(height: TablTokens.espaceM),
          Text(titre, textAlign: TextAlign.center, style: c.titreFeuille),
          if (texte case final texte?) ...[
            const SizedBox(height: TablTokens.espaceS),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                texte,
                textAlign: TextAlign.center,
                style: c.corps.copyWith(color: c.texteDetail),
              ),
            ),
          ],
          if (action case final action?) ...[
            const SizedBox(height: TablTokens.espaceL),
            action,
          ],
        ],
      ),
    );
  }
}

/// Une phrase discrète, centrée, à la place d'une liste qui n'a rien à
/// montrer (« Aucun moment à afficher ») ou qui n'a pas pu se charger.
class TablMessageDiscret extends StatelessWidget {
  const TablMessageDiscret({super.key, required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.all(TablTokens.espaceXl),
      child: Text(
        texte,
        textAlign: TextAlign.center,
        style: c.corps.copyWith(color: c.texteDetail),
      ),
    );
  }
}
