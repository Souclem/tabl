import 'package:flutter/material.dart';

import '../navigation/fournisseur_services.dart';
import 'ecran_profil_autre.dart';

/// Le profil de quelqu'un, en page par-dessus l'écran : où qu'on touche
/// sa tête ou son pseudo, on arrive là (règle du propriétaire,
/// 2026-12-17). Les services viennent de ceux de l'app : un écran ne les
/// prend pas pour les passer ici. Le mien : mon onglet Profil
/// ([MonProfil]), les pages par-dessus refermées.
Future<void> ouvrirProfilDePersonne(
  BuildContext context, {
  required String id,
  required String pseudo,
}) async {
  final monProfil = FournisseurServices.monProfilDe(context);
  if (monProfil != null && monProfil.id == id) {
    monProfil.ouvrir(context);
    return;
  }
  final services = FournisseurServices.of(context);
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EcranProfilAutre(
        profilId: id,
        pseudo: pseudo,
        abonnementService: services.abonnements,
        souvenirService: services.souvenirs,
      ),
    ),
  );
}
