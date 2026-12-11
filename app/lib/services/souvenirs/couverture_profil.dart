import '../restaurants/categories_lieu.dart';

import '../../l10n/textes.dart';
import '../carte/noms_villes.dart';

/// Un repas publié d'un profil, réduit à ce qu'en disent la couverture et
/// l'onglet Restaurants : son lieu et sa date. Lu pour tous les repas du
/// profil (et pas seulement les derniers chargés avec leurs photos), que
/// la RLS laisse voir.
class VisiteProfil {
  const VisiteProfil({
    required this.nom,
    required this.ville,
    required this.dateVisite,
    this.restaurantId,
    this.categories = const [],
    this.latitude,
    this.longitude,
    this.lieuPersonnel = false,
  });

  final String? restaurantId;
  final String nom;
  final String ville;
  final List<String> categories;
  final DateTime dateVisite;

  /// `null` pour un lieu sans position (un lieu personnel, un restaurant
  /// saisi sans épingle).
  final double? latitude;
  final double? longitude;

  /// Chez moi, chez quelqu'un, ailleurs : un repas, pas un restaurant.
  final bool lieuPersonnel;
}

/// Une ligne d'une page de la couverture : « Tuttara », 10 visites.
class RangCouverture {
  const RangCouverture(this.nom, this.visites);

  final String nom;
  final int visites;

  @override
  bool operator ==(Object other) =>
      other is RangCouverture && other.nom == nom && other.visites == visites;

  @override
  int get hashCode => Object.hash(nom, visites);

  @override
  String toString() => '$nom ($visites)';
}

/// Un pays visité, pour son drapeau : son code ISO à deux lettres
/// (`null` si on ne lui connaît pas de drapeau) et son nom.
class PaysVisite {
  const PaysVisite({required this.nom, this.code});

  final String nom;
  final String? code;

  @override
  bool operator ==(Object other) =>
      other is PaysVisite && other.nom == nom && other.code == code;

  @override
  int get hashCode => Object.hash(nom, code);
}

/// Les pages de la couverture, dans l'ordre où on les fait glisser.
enum PageCouverture {
  restaurants,
  villes,
  pays,
  cuisine;

  String get titre => switch (this) {
    restaurants => tr.top3Restaurants,
    villes => tr.top3Villes,
    pays => tr.paysVisites,
    cuisine => tr.cuisinePreferee,
  };
}

/// Ce que montre la couverture d'un profil, et ses deux chiffres
/// (« 40 restaurants · 83 expériences »).
class StatsCouverture {
  const StatsCouverture({
    required this.restaurants,
    required this.villes,
    required this.pays,
    required this.cuisines,
    required this.nombreRestaurants,
    required this.nombreExperiences,
    this.paysLus = false,
  });

  static const vide = StatsCouverture(
    restaurants: [],
    villes: [],
    pays: [],
    cuisines: [],
    nombreRestaurants: 0,
    nombreExperiences: 0,
  );

  /// Trois au plus, du plus visité au moins visité.
  final List<RangCouverture> restaurants;
  final List<RangCouverture> villes;
  final List<RangCouverture> cuisines;

  /// Du pays le plus visité au moins visité.
  final List<PaysVisite> pays;

  /// Les pays ont été cherchés (ils arrivent après le reste).
  final bool paysLus;

  /// Les restaurants différents (pas les lieux personnels).
  final int nombreRestaurants;

  /// Tous les repas publiés, lieux personnels compris.
  final int nombreExperiences;

  /// Les lignes d'une page ; la page Pays a ses drapeaux ([pays]).
  List<RangCouverture> rangs(PageCouverture page) => switch (page) {
    PageCouverture.restaurants => restaurants,
    PageCouverture.villes => villes,
    PageCouverture.pays => const [],
    PageCouverture.cuisine => cuisines,
  };

  /// Les pages qui ont quelque chose à montrer, dans l'ordre ; aucune
  /// sans restaurant (la couverture attend alors en pointillés).
  List<PageCouverture> get pages => [
    for (final page in PageCouverture.values)
      if (page == PageCouverture.pays
          ? pays.isNotEmpty
          : rangs(page).isNotEmpty)
        page,
  ];
}

/// « visite » ou « visites », sous un chiffre de la couverture.
String uniteVisites(int n) => n > 1 ? tr.visitesMinuscule : tr.visite;

/// « 12 pays visités ».
String libellePaysVisites(int n) => tr.nbPaysVisites(n);

/// Les chiffres de la couverture. [paysDe] dit le pays d'une position
/// (`null` : inconnu) ; sans lui, pas de pays.
///
/// Seuls les restaurants comptent pour les restaurants, les villes, les
/// pays et la cuisine ; un repas à la maison compte seulement comme
/// expérience. À égalité, le premier repas venu passe devant.
StatsCouverture statsCouverture(
  List<VisiteProfil> visites, {
  PaysVisite? Function(double latitude, double longitude)? paysDe,
}) {
  final restaurants = [
    for (final v in visites)
      if (!v.lieuPersonnel) v,
  ];
  final parRestaurant = _compter(restaurants, (v) => v.restaurantId ?? v.nom);
  final nomDe = {
    for (final v in restaurants.reversed) v.restaurantId ?? v.nom: v.nom,
  };
  final pays = <String, PaysVisite>{};
  final comptePays = _compter(restaurants, (v) {
    final lat = v.latitude, lon = v.longitude;
    if (paysDe == null || lat == null || lon == null) return null;
    final p = paysDe(lat, lon);
    if (p == null) return null;
    pays[p.nom] = p;
    return p.nom;
  });
  return StatsCouverture(
    restaurants: [
      for (final (cle, n) in parRestaurant.take(3))
        RangCouverture(nomDe[cle]!, n),
    ],
    villes: [
      for (final (ville, n) in _compter(
        restaurants,
        (v) => v.ville.trim().isEmpty ? null : v.ville.trim(),
      ).take(3))
        RangCouverture(nomVilleLisible(ville), n),
    ],
    pays: [for (final (nom, _) in comptePays) pays[nom]!],
    paysLus: paysDe != null,
    cuisines: [
      for (final (cuisine, n) in _compter(
        restaurants,
        (v) =>
            v.categories.isEmpty ? null : libelleCategorie(v.categories.first),
      ).take(3))
        RangCouverture(cuisine, n),
    ],
    nombreRestaurants: parRestaurant.length,
    nombreExperiences: visites.length,
  );
}

/// Combien de fois chaque clé revient, de la plus fréquente à la moins
/// fréquente ; à égalité, dans l'ordre d'arrivée. Une clé `null` ne
/// compte pas.
List<(String, int)> _compter(
  List<VisiteProfil> visites,
  String? Function(VisiteProfil) cle,
) {
  final comptes = <String, int>{};
  for (final v in visites) {
    final k = cle(v);
    if (k != null) comptes[k] = (comptes[k] ?? 0) + 1;
  }
  final ordre = comptes.keys.toList();
  return [for (final k in ordre) (k, comptes[k]!)]..sort((a, b) {
    final ecart = b.$2.compareTo(a.$2);
    return ecart != 0
        ? ecart
        : ordre.indexOf(a.$1).compareTo(ordre.indexOf(b.$1));
  });
}
