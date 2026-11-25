import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';

// Signaler, bloquer, débloquer : les mêmes gestes depuis une publication,
// un commentaire ou un profil.

/// Le motif, puis le message à l'équipe (« Aide et contact », type
/// signalement). [retours] : celui des services de l'app par défaut.
Future<void> signalerContenu(
  BuildContext context, {
  required ObjetSignale objet,
  required String id,
  required String pseudo,
  String? extrait,
  RetourService? retours,
}) async {
  final service = retours ?? FournisseurServices.of(context).retour;
  final motif = await TablFeuilleMenu.ouvrir<MotifSignalement>(
    context,
    titre: 'Signaler ${objet.designation}',
    options: [
      for (final m in MotifSignalement.values)
        OptionFeuilleMenu(valeur: m, libelle: m.libelle),
    ],
  );
  if (motif == null || !context.mounted) return;
  try {
    await service.envoyer(
      type: TypeRetour.signalement,
      texte: texteSignalement(
        objet: objet,
        id: id,
        pseudo: pseudo,
        motif: motif,
        extrait: extrait,
      ),
    );
  } catch (e) {
    debugPrint('Signaler : $e');
    if (context.mounted) afficherMessage(context, messageErreurGenerique);
    return;
  }
  if (context.mounted) afficherMessage(context, 'Merci, l’équipe va regarder.');
}

/// Après confirmation. Rend `true` une fois le compte bloqué.
Future<bool> bloquerCompte(
  BuildContext context, {
  required AbonnementService abonnements,
  required String profilId,
  required String pseudo,
}) async {
  final confirme = await demanderConfirmation(
    context,
    titre: 'Bloquer $pseudo ?',
    texte:
        'Ses moments et ses commentaires disparaîtront pour vous, et les '
        'vôtres pour ce compte. Vos abonnements mutuels seront retirés. '
        'Personne n’en est averti.',
    action: 'Bloquer',
    destructive: true,
  );
  if (!confirme || !context.mounted) return false;
  try {
    await abonnements.bloquer(profilId);
  } catch (e) {
    debugPrint('Bloquer : $e');
    if (context.mounted) afficherMessage(context, messageErreurGenerique);
    return false;
  }
  if (context.mounted) afficherMessage(context, 'Compte bloqué.');
  return true;
}

/// Après confirmation. Rend `true` une fois le compte débloqué.
Future<bool> debloquerCompte(
  BuildContext context, {
  required AbonnementService abonnements,
  required String profilId,
  required String pseudo,
}) async {
  final confirme = await demanderConfirmation(
    context,
    titre: 'Débloquer $pseudo ?',
    texte:
        'Ses moments pourront de nouveau apparaître. Vos abonnements, eux, '
        'ne reviennent pas.',
    action: 'Débloquer',
  );
  if (!confirme || !context.mounted) return false;
  try {
    await abonnements.debloquer(profilId);
  } catch (e) {
    debugPrint('Débloquer : $e');
    if (context.mounted) afficherMessage(context, messageErreurGenerique);
    return false;
  }
  if (context.mounted) afficherMessage(context, 'Compte débloqué.');
  return true;
}
