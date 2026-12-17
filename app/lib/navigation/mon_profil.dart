import 'package:flutter/widgets.dart';

/// Mon profil, d'où que je touche ma propre tête ou mon pseudo : les pages
/// ouvertes par-dessus se referment, et l'onglet Profil s'ouvre (règle du
/// propriétaire, 2026-12-17 : une tête touchée mène toujours au profil).
///
/// Posé avec les services ([FournisseurServices.monProfil]) ;
/// `EcranPrincipal`, qui tient les onglets, s'y branche tant qu'il est là.
class MonProfil {
  String? _id;
  VoidCallback? _ouvrirOnglet;

  /// Mon compte ; `null` : personne n'est branché (un test, l'accueil).
  String? get id => _id;

  /// La langue vient de changer depuis les Réglages : l'app repart de
  /// zéro, et rouvre sur mon profil plutôt que sur le Fil (on y était).
  bool _rouvrir = false;

  void rouvrirApresLangue() => _rouvrir = true;

  /// Une fois : `true` si l'app qui démarre doit s'ouvrir sur mon profil.
  bool aRouvrir() {
    final rouvrir = _rouvrir;
    _rouvrir = false;
    return rouvrir;
  }

  void brancher({required String id, required VoidCallback ouvrirOnglet}) {
    _id = id;
    _ouvrirOnglet = ouvrirOnglet;
  }

  void debrancher(VoidCallback ouvrirOnglet) {
    if (!identical(_ouvrirOnglet, ouvrirOnglet)) return;
    _id = null;
    _ouvrirOnglet = null;
  }

  /// Rend `false` si rien n'est branché : à l'appelant de faire sans.
  bool ouvrir(BuildContext context) {
    final ouvrirOnglet = _ouvrirOnglet;
    if (ouvrirOnglet == null) return false;
    Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    ouvrirOnglet();
    return true;
  }
}
