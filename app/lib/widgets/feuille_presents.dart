import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'feuille_menu.dart';
import 'ligne_personne.dart';

import '../l10n/textes.dart';

/// Une personne qui était là, prête à afficher ; [onPresse] ouvre son
/// profil (`null` : pas touchable, c'est soi).
typedef PersonneDeLaFeuille = ({
  String pseudo,
  String? photoUrl,
  VoidCallback? onPresse,
});

/// « Qui était là » : ceux qui étaient à table, ouverts depuis leurs têtes
/// en bas de la photo d'une publication. Chacun avec sa photo.
class TablFeuillePresents extends StatelessWidget {
  const TablFeuillePresents({super.key, required this.personnes});

  final List<PersonneDeLaFeuille> personnes;

  static Future<void> ouvrir(
    BuildContext context, {
    required List<PersonneDeLaFeuille> personnes,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => TablFeuillePresents(personnes: personnes),
  );

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: TablTokens.espaceS),
              child: TablPoigneeFeuille(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TablTokens.margeFeuille,
                TablTokens.espaceS,
                TablTokens.margeFeuille,
                TablTokens.espaceXs,
              ),
              child: Text(tr.quiEtaitLa, style: c.titreFeuille),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: TablTokens.espaceM),
                children: [
                  for (final p in personnes)
                    TablLignePersonne(
                      pseudo: p.pseudo,
                      photoUrl: p.photoUrl,
                      onPresse: p.onPresse ?? () {},
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
