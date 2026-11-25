import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Affiche un message furtif en bas de l'écran (erreur, confirmation...).
///
/// Centralisé ici pour que tous les écrans affichent leurs messages de la
/// même façon, sans redéfinir `ScaffoldMessenger.of(context).showSnackBar`
/// à chaque endroit.
void afficherMessage(BuildContext context, String texte) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
}

/// Message générique pour une erreur inattendue (réseau, serveur...) — pas
/// une erreur métier typée, qui porte déjà un message présentable.
/// Mieux vaut ça qu'un écran silencieusement figé sans aucun retour.
const String messageErreurGenerique = 'Une erreur est survenue. Réessaie.';

/// Une question avant un geste qui compte (« Bloquer bibo ? ») : `true`
/// si l'on confirme, `false` si l'on annule ou touche à côté.
/// [destructive] : le bouton d'action en rouge.
Future<bool> demanderConfirmation(
  BuildContext context, {
  required String titre,
  required String texte,
  required String action,
  bool destructive = false,
}) async {
  final c = TablCouleurs.of(context);
  final confirme = await showDialog<bool>(
    context: context,
    builder: (contexteDialogue) => AlertDialog(
      backgroundColor: c.plein,
      title: Text(titre),
      content: Text(texte),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(contexteDialogue).pop(false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.of(contexteDialogue).pop(true),
          child: Text(
            action,
            style: destructive ? TextStyle(color: c.erreur) : null,
          ),
        ),
      ],
    ),
  );
  return confirme ?? false;
}
