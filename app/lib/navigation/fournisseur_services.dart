import 'package:flutter/widgets.dart';
import 'package:app/services/services.dart';

/// Pose les services de l'app ([ServicesTabl]) au-dessus de tous les
/// écrans : `TablApp` avec ceux de Supabase, un test avec des simulés.
class FournisseurServices extends InheritedWidget {
  const FournisseurServices({
    super.key,
    required this.services,
    required super.child,
  });

  final ServicesTabl services;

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

  @override
  bool updateShouldNotify(FournisseurServices ancien) =>
      !identical(ancien.services, services);
}
