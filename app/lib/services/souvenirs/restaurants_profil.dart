import 'couverture_profil.dart';

import '../../l10n/textes.dart';

import '../recherche_texte.dart';
import '../restaurants/type_cuisine.dart';
import '../carte/noms_villes.dart';

/// Un restaurant de l'onglet Restaurants d'un profil : combien de fois on
/// y est allé, et quand pour la dernière fois.
class RestaurantDuProfil {
  const RestaurantDuProfil({
    required this.nom,
    required this.ville,
    required this.visites,
    required this.derniereVisite,
    this.restaurantId,
    this.latitude,
    this.longitude,
    this.categories = const [],
  });

  final String? restaurantId;
  final String nom;
  final String ville;
  final int visites;
  final DateTime derniereVisite;
  final double? latitude;
  final double? longitude;
  final List<String> categories;

  /// Pour une liste ou une clé de widget : l'id, sinon le nom.
  String get cle => restaurantId ?? nom;
}

/// Les tris de l'onglet Restaurants.
enum TriRestaurantsProfil {
  visites,
  recents,
  alphabetique;

  String get libelle => switch (this) {
    visites => tr.visites,
    recents => tr.recents,
    alphabetique => tr.aAZ,
  };
}

/// Les restaurants d'un profil (pas les lieux personnels), un par lieu,
/// triés par [tri] ; seulement ceux dont le nom ou la ville contient
/// [recherche] (sans accents ni majuscules).
List<RestaurantDuProfil> restaurantsDuProfil(
  List<VisiteProfil> visites, {
  TriRestaurantsProfil tri = TriRestaurantsProfil.visites,
  String recherche = '',
}) {
  final parLieu = <String, List<VisiteProfil>>{};
  for (final v in visites) {
    if (v.lieuPersonnel) continue;
    (parLieu[v.restaurantId ?? v.nom] ??= []).add(v);
  }
  final q = normaliserPourRecherche(recherche.trim());
  final liste = [
    for (final groupe in parLieu.values)
      if (q.isEmpty ||
          normaliserPourRecherche(
            '${groupe.first.nom} ${groupe.first.ville} '
            '${nomVilleLisible(groupe.first.ville)}',
          ).contains(q))
        RestaurantDuProfil(
          restaurantId: groupe.first.restaurantId,
          nom: groupe.first.nom,
          ville: groupe.first.ville,
          latitude: groupe.first.latitude,
          longitude: groupe.first.longitude,
          categories: groupe.first.categories,
          visites: groupe.length,
          derniereVisite: groupe
              .map((v) => v.dateVisite)
              .reduce((a, b) => a.isAfter(b) ? a : b),
        ),
  ];
  int recents(RestaurantDuProfil a, RestaurantDuProfil b) =>
      b.derniereVisite.compareTo(a.derniereVisite);
  int alpha(RestaurantDuProfil a, RestaurantDuProfil b) =>
      normaliserPourRecherche(a.nom).compareTo(normaliserPourRecherche(b.nom));
  liste.sort(switch (tri) {
    TriRestaurantsProfil.visites => (a, b) {
      final ecart = b.visites.compareTo(a.visites);
      return ecart != 0 ? ecart : recents(a, b);
    },
    TriRestaurantsProfil.recents => recents,
    TriRestaurantsProfil.alphabetique => alpha,
  });
  return liste;
}

/// Les villes d'un profil, de celle qui a le plus d'adresses à celle qui
/// en a le moins, avec leurs restaurants (les plus visités d'abord) : les
/// listes par ville de l'onglet Listes.
List<({String ville, List<RestaurantDuProfil> restaurants})> guidesParVille(
  List<VisiteProfil> visites,
) {
  final parVille = <String, List<RestaurantDuProfil>>{};
  for (final r in restaurantsDuProfil(visites)) {
    final ville = r.ville.trim();
    if (ville.isEmpty) continue;
    (parVille[ville] ??= []).add(r);
  }
  final ordre = parVille.keys.toList();
  return [for (final v in ordre) (ville: v, restaurants: parVille[v]!)]..sort((
    a,
    b,
  ) {
    final ecart = b.restaurants.length.compareTo(a.restaurants.length);
    return ecart != 0 ? ecart : ordre.indexOf(a.ville) - ordre.indexOf(b.ville);
  });
}

/// Les types de restaurants d'un profil (« Italien », « Brasserie »…), du
/// plus au moins fréquenté, avec leurs restaurants : les listes par
/// cuisine de l'onglet Listes.
List<({TypeCuisine type, List<RestaurantDuProfil> restaurants})>
listesParCuisine(List<VisiteProfil> visites) {
  final parType = <TypeCuisine, List<RestaurantDuProfil>>{};
  for (final r in restaurantsDuProfil(visites)) {
    final type = typeDeCuisine(r.categories);
    if (type != null) (parType[type] ??= []).add(r);
  }
  final ordre = parType.keys.toList();
  return [for (final t in ordre) (type: t, restaurants: parType[t]!)]
    ..sort((a, b) {
      final ecart = b.restaurants.length.compareTo(a.restaurants.length);
      return ecart != 0 ? ecart : ordre.indexOf(a.type) - ordre.indexOf(b.type);
    });
}
