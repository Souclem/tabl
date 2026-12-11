import '../../l10n/textes.dart';

/// Le style de la couverture d'un profil, choisi par son propriétaire
/// (« Personnaliser ma couverture ») et vu de tous ceux qui voient le
/// profil. Deux familles : l'affiche (grandes capitales condensées) et
/// l'ardoise (craie, en italique), chacune en trois teintes.
enum StyleCouverture {
  afficheIvoire('affiche_ivoire'),
  afficheMoutarde('affiche_moutarde'),
  afficheBleuNuit('affiche_bleu_nuit'),
  ardoiseVerte('ardoise_verte'),
  ardoiseNoire('ardoise_noire'),
  ardoiseBordeaux('ardoise_bordeaux');

  const StyleCouverture(this.enBase);
  String get libelle => switch (this) {
    afficheIvoire => tr.ivoireEtRouge,
    afficheMoutarde => tr.moutarde,
    afficheBleuNuit => tr.bleuNuit,
    ardoiseVerte => tr.verteMate,
    ardoiseNoire => tr.noireCraieJaune,
    ardoiseBordeaux => tr.bordeaux,
  };

  /// Tel qu'enregistré dans `profils.style_couverture`.
  final String enBase;

  bool get estAffiche => switch (this) {
    afficheIvoire || afficheMoutarde || afficheBleuNuit => true,
    _ => false,
  };

  /// Le style par défaut, et celui d'une valeur inconnue (une app plus
  /// ancienne que la base).
  static const parDefaut = afficheIvoire;

  static StyleCouverture depuisBase(String? valeur) =>
      values.firstWhere((s) => s.enBase == valeur, orElse: () => parDefaut);
}
