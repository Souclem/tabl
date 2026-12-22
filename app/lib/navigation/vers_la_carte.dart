import 'package:flutter/widgets.dart';
import 'package:app/services/services.dart';

/// Une carte demandée n'importe où (« Voir sur la carte » d'une liste, la
/// ville d'une publication, « Sa carte », une Table) : les pages ouvertes
/// par-dessus se referment, et l'onglet Carte montre ce qui est demandé.
/// Avant, une seconde carte s'ouvrait par-dessus, sans onglets, et il
/// fallait tout refermer (retour d'un testeur, 2026-12-20).
///
/// Posé avec les services ([FournisseurServices.versLaCarteDe]) ;
/// `EcranPrincipal`, qui tient les onglets, s'y branche tant qu'il est là.
class VersLaCarte {
  ValueChanged<DemandeCarte>? _ouvrirOnglet;

  void brancher(ValueChanged<DemandeCarte> ouvrirOnglet) =>
      _ouvrirOnglet = ouvrirOnglet;

  void debrancher(ValueChanged<DemandeCarte> ouvrirOnglet) {
    if (_ouvrirOnglet == ouvrirOnglet) _ouvrirOnglet = null;
  }

  /// Rend `false` si rien n'est branché : à l'appelant de faire sans.
  bool ouvrir(BuildContext context, DemandeCarte demande) {
    final ouvrirOnglet = _ouvrirOnglet;
    if (ouvrirOnglet == null) return false;
    Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    ouvrirOnglet(demande);
    return true;
  }
}
