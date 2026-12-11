import '../carte/lieu_carte.dart';

import '../../l10n/textes.dart';
import '../carte/noms_villes.dart';

/// Le nom d'une liste : 60 caractères au plus (la base en accepte 80).
const longueurMaxNomListe = 60;

/// Sa description (la base en accepte 300).
const longueurMaxDescriptionListe = 250;

/// Un restaurant d'une liste, dans l'ordre choisi par son auteur.
class RestaurantDeListe {
  const RestaurantDeListe({
    required this.restaurantId,
    required this.nom,
    required this.ville,
    this.latitude,
    this.longitude,
  });

  final String restaurantId;
  final String nom;
  final String ville;
  final double? latitude;
  final double? longitude;
}

/// Une liste de restaurants d'un profil (onglet Listes) : privée (son
/// auteur seul la voit) ou publique (elle suit alors la confidentialité du
/// profil). Ce que la base laisse voir est déjà filtré.
class ListeRestaurants {
  const ListeRestaurants({
    required this.id,
    required this.auteurId,
    required this.auteurPseudo,
    required this.nom,
    required this.publique,
    required this.restaurants,
    this.description,
    this.estAMoi = false,
    this.enregistree = false,
  });

  final String id;
  final String auteurId;
  final String auteurPseudo;
  final String nom;
  final String? description;
  final bool publique;
  final List<RestaurantDeListe> restaurants;

  /// Ma liste : je la modifie ; celle d'un autre : je l'enregistre.
  final bool estAMoi;

  /// Celle d'un autre, que j'ai enregistrée.
  final bool enregistree;

  /// « 4 restaurants · Liège, Namur » : le nombre et trois villes au plus.
  String get resume {
    final n = restaurants.length;
    final villes = <String>[];
    for (final r in restaurants) {
      final v = nomVilleLisible(r.ville.trim());
      if (v.isNotEmpty && !villes.contains(v)) villes.add(v);
    }
    final compte = tr.nbRestaurants(n);
    return villes.isEmpty ? compte : '$compte · ${villes.take(3).join(', ')}';
  }

  ListeRestaurants copierAvec({
    String? nom,
    String? description,
    bool? publique,
    List<RestaurantDeListe>? restaurants,
    bool? enregistree,
  }) => ListeRestaurants(
    id: id,
    auteurId: auteurId,
    auteurPseudo: auteurPseudo,
    nom: nom ?? this.nom,
    description: description ?? this.description,
    publique: publique ?? this.publique,
    restaurants: restaurants ?? this.restaurants,
    estAMoi: estAMoi,
    enregistree: enregistree ?? this.enregistree,
  );
}

/// Les listes de restaurants : les miennes, celles des autres, celles que
/// j'ai enregistrées. La RLS décide de ce qui se voit
/// (`20261117010000_listes.sql`).
abstract interface class ListeService {
  /// Les listes d'un profil que je peux voir, de la plus récente à la plus
  /// ancienne (toutes les miennes sur mon profil).
  Future<List<ListeRestaurants>> listesDe(String auteurId);

  /// Les listes des autres que j'ai enregistrées (et que je vois encore).
  Future<List<ListeRestaurants>> listesEnregistrees();

  /// Crée une liste à moi, avec ses restaurants dans cet ordre.
  Future<ListeRestaurants> creer({
    required String nom,
    String? description,
    required bool publique,
    required List<RestaurantDeListe> restaurants,
  });

  /// Enregistre ce que [liste] est devenue : nom, description, privée ou
  /// publique, et ses restaurants dans leur nouvel ordre.
  Future<void> modifier(ListeRestaurants liste);

  Future<void> supprimer(String listeId);

  /// Enregistre la liste d'un autre, ou l'oublie.
  Future<void> enregistrer(String listeId, {required bool enregistrer});
}

/// Les restaurants d'une liste qui ont une position, en lieux pour la
/// carte (« Voir sur la carte »).
List<LieuCarte> lieuxDeListe(List<RestaurantDeListe> restaurants) => [
  for (final r in restaurants)
    if (r.latitude != null && r.longitude != null)
      LieuCarte(
        nom: r.nom,
        ville: r.ville,
        latitude: r.latitude!,
        longitude: r.longitude!,
        restaurantId: r.restaurantId,
        visiteParMoi: true,
      ),
];

/// « Qui peut voir cette liste ? » : moi seul, ou — publique — mes
/// abonnés si mon profil est privé, tout le monde sinon.
String libelleVisibiliteListe({
  required bool publique,
  required bool profilPrive,
}) => !publique
    ? tr.moiSeul
    : profilPrive
    ? tr.mesAbonnes
    : tr.toutLeMonde;
