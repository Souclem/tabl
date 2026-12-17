import 'package:flutter/material.dart';

import '../l10n/textes.dart';
import '../navigation/fournisseur_services.dart';
import '../widgets/messages.dart';

/// [rafraichir], quand on tire l'écran vers le bas. Sans réseau, ce qui
/// est gardé sur le téléphone reste affiché et l'écran le dit (« Aucune
/// connexion internet »), comme Instagram, au lieu de faire comme si
/// tout était à jour.
Future<void> Function() rafraichirEnLeDisant(
  BuildContext context,
  Future<void> Function() rafraichir,
) => () async {
  await rafraichir();
  if (!context.mounted) return;
  final reseau = FournisseurServices.maybeOf(context)?.reseau;
  if (reseau?.sansReseau.value ?? false) {
    afficherErreur(context, tr.aucuneConnexionInternet);
  }
};
