import 'package:flutter/widgets.dart';
import 'package:app/services/services.dart';

import 'mon_profil.dart';

/// Pose les services de l'app ([ServicesTabl]) au-dessus de tous les
/// écrans : `TablApp` avec ceux de Supabase, un test avec des simulés.
class FournisseurServices extends InheritedWidget {
  const FournisseurServices({
    super.key,
    required this.services,
    required super.child,
    this.monProfil,
  });

  final ServicesTabl services;

  /// Ma tête touchée, n'importe où : mon onglet Profil ; `null` : rien à
  /// ouvrir (un test d'écran seul).
  final MonProfil? monProfil;

  static MonProfil? monProfilDe(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FournisseurServices>()?.monProfil;

  /// Les services de l'app. Ils ne changent jamais : la lecture ne
  /// s'abonne à rien, elle est permise dès `initState`.
  static ServicesTabl of(BuildContext context) {
    final fournisseur = context
        .getInheritedWidgetOfExactType<FournisseurServices>();
    assert(
      fournisseur != null,
      'Aucun FournisseurServices au-dessus de cet écran : TablApp le '
      'pose dans l’app, un test doit le poser lui-même.',
    );
    return fournisseur!.services;
  }

  /// Les services, s'il y en a : seulement pour ce qui sait s'en passer
  /// (les premiers pas, muets dans le test d'un écran seul).
  static ServicesTabl? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FournisseurServices>()?.services;

  @override
  bool updateShouldNotify(FournisseurServices ancien) =>
      !identical(ancien.services, services);
}
