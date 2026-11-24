/// Le style de la couverture d'un profil, choisi par son propriétaire
/// (« Personnaliser ma couverture ») et vu de tous ceux qui voient le
/// profil. Deux familles : l'affiche (grandes capitales condensées) et
/// l'ardoise (craie, en italique), chacune en trois teintes.
enum StyleCouverture {
  afficheIvoire('affiche_ivoire', 'Ivoire et rouge'),
  afficheMoutarde('affiche_moutarde', 'Moutarde'),
  afficheBleuNuit('affiche_bleu_nuit', 'Bleu nuit'),
  ardoiseVerte('ardoise_verte', 'Verte mate'),
  ardoiseNoire('ardoise_noire', 'Noire, craie jaune'),
  ardoiseBordeaux('ardoise_bordeaux', 'Bordeaux');

  const StyleCouverture(this.enBase, this.libelle);

  /// Tel qu'enregistré dans `profils.style_couverture`.
  final String enBase;
  final String libelle;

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
