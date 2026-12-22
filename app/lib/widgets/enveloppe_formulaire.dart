import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'bouton_retour.dart';
import 'logo.dart';

/// Mise en page commune aux écrans de connexion et d'inscription.
///
/// Une barre fixe en haut (le retour, le logo), puis le formulaire aligné
/// sur la même marge, limité en largeur pour qu'il ne s'étire pas sur
/// grand écran, et défilable — sinon le clavier qui s'ouvre écrase le
/// formulaire et Flutter affiche une bande jaune et noire.
class EnveloppeFormulaire extends StatelessWidget {
  const EnveloppeFormulaire({
    super.key,
    required this.titre,
    required this.sousTitre,
    required this.children,
    this.onRetour,
  });

  final String titre;
  final String sousTitre;
  final List<Widget> children;

  /// Si fourni, affiche un bouton retour circulaire en haut de l'écran —
  /// pour revenir à l'écran qui a ouvert ce formulaire, sans dépendre du
  /// bouton retour natif ni de la pile de navigation.
  final VoidCallback? onRetour;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Scaffold(
      backgroundColor: c.fond,
      body: SafeArea(
        child: Column(
          children: [
            // La barre du haut : le retour à gauche, le logo au centre, sur
            // le même axe.
            SizedBox(
              width: double.infinity,
              height: TablTokens.hauteurEntete,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const TablLogo(),
                  if (onRetour != null)
                    Positioned(
                      left: TablTokens.margeFeuille,
                      child: TablBoutonRetour(onPresse: onRetour!),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeFeuille,
                  TablTokens.espaceL,
                  TablTokens.margeFeuille,
                  TablTokens.espaceXl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: TablTokens.largeurMaxFormulaire,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(titre, style: c.titreAccueil),
                        const SizedBox(height: TablTokens.espaceS),
                        Text(
                          sousTitre,
                          style: c.corps.copyWith(color: c.texteDetail),
                        ),
                        const SizedBox(height: TablTokens.espaceXl),
                        ...children,
                      ],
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
