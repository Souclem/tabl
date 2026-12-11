import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

/// Les vues de la barre du haut de l'Explorer, dans l'ordre : Abonnements,
/// Envies, Mes adresses, Constellation.
const modesBarreExplorer = [
  ModeExplorer.cercle,
  ModeExplorer.envies,
  ModeExplorer.mesAdresses,
  ModeExplorer.maCarte,
];

/// Ce que la barre du haut montre de chaque vue : son nom et son icône.
/// Relu à chaque fois : le nom suit la langue.
List<VueBarreExplorer> get vuesBarreExplorer => [
  for (final mode in modesBarreExplorer)
    (
      libelle: mode.libelle,
      icone: switch (mode) {
        ModeExplorer.cercle => Icons.map_outlined,
        ModeExplorer.envies => Icons.bookmark_border_rounded,
        ModeExplorer.mesAdresses => Icons.where_to_vote_outlined,
        ModeExplorer.maCarte => Icons.auto_awesome_rounded,
      },
      accent: mode == ModeExplorer.maCarte,
    ),
];
