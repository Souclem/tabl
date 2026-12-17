import 'package:flutter/material.dart';

import '../theme/tabl_theme.dart';
import '../theme/tokens.dart';

import '../l10n/textes.dart';

/// Barre de recherche en pilule, loupe à gauche ; une croix apparaît
/// dès qu'il y a du texte, pour tout effacer d'un geste.
class TablBarreRecherche extends StatelessWidget {
  const TablBarreRecherche({
    super.key,
    required this.controleur,
    required this.indication,
    required this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controleur;

  /// Le clavier s'ouvre tout de suite (une recherche qu'on vient d'ouvrir).
  final bool autofocus;
  final String indication;

  /// Aussi appelé avec `''` quand on efface par la croix.
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Container(
      height: TablTokens.tailleRond,
      decoration: BoxDecoration(
        color: c.pleinBas,
        borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
        border: Border.all(color: c.bordFin),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Icon(Icons.search_rounded, size: 20, color: c.texteDetail),
          const SizedBox(width: TablTokens.espaceS),
          Expanded(
            child: TextField(
              // Longueur : une recherche, rien n'est enregistré.
              controller: controleur,
              autofocus: autofocus,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              cursorColor: c.accentTexte,
              style: c.saisie,
              decoration: TablTheme.champNu(
                indication: indication,
                styleIndication: c.saisieIndication,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controleur,
            builder: (context, valeur, _) => valeur.text.isEmpty
                ? const SizedBox(width: 14)
                : IconButton(
                    tooltip: tr.effacer,
                    onPressed: () {
                      controleur.clear();
                      onChanged('');
                    },
                    icon: Icon(
                      Icons.cancel_rounded,
                      size: 18,
                      color: c.texteDetail,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
