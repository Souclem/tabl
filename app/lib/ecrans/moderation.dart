import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';

import '../l10n/textes.dart';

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
    titre: tr.signalerDesignation(objet.designation),
    options: [
      for (final m in MotifSignalement.values)
        OptionFeuilleMenu(valeur: m, libelle: m.libelle),
    ],
  );
  if (motif == null || !context.mounted) return;
  // Le merci aussitôt (rien ne se passait le temps de l'envoi) ; une
  // erreur le remplace.
  afficherMessage(context, tr.merciLEquipeVaRegarder);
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
    if (context.mounted) afficherErreur(context);
  }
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
    titre: tr.bloquerPseudo(pseudo),
    texte: tr.sesMomentsEtSesCommentairesDisparaitront,
    action: tr.bloquer,
    destructive: true,
  );
  if (!confirme || !context.mounted) return false;
  // Dit aussitôt (une demi-seconde sans rien, avant) ; une erreur le
  // remplace.
  afficherMessage(context, tr.compteBloquePoint);
  try {
    await abonnements.bloquer(profilId);
  } catch (e) {
    debugPrint('Bloquer : $e');
    if (context.mounted) afficherErreur(context);
    return false;
  }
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
    titre: tr.debloquerPseudo(pseudo),
    texte: tr.sesMomentsPourrontDeNouveau,
    action: tr.debloquer,
  );
  if (!confirme || !context.mounted) return false;
  afficherMessage(context, tr.compteDebloque);
  try {
    await abonnements.debloquer(profilId);
  } catch (e) {
    debugPrint('Débloquer : $e');
    if (context.mounted) afficherErreur(context);
    return false;
  }
  return true;
}
