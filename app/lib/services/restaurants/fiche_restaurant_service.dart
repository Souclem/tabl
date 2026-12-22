import 'infos_restaurant.dart';
import 'proposition.dart';

/// Ce que la fiche d'un restaurant demande à toute l'app : ce que chacun y
/// a vu, la place de mes proches parmi tous ceux qui y sont allés, qui
/// y est venu le premier, et « On y va ? ».
abstract interface class FicheRestaurantService {
  /// Ce que tous ont vu, en comptes (jamais qui), dès trois personnes.
  Future<ComptesInfos> infos(String restaurantId);

  /// Ma réponse ; `null` si je n'ai pas encore répondu.
  Future<ReponseInfos?> maReponse(String restaurantId);

  /// Ma réponse, qui remplace la précédente.
  Future<void> repondre(String restaurantId, ReponseInfos reponse);

  /// La place de mes abonnements qui y sont allés, et la mienne.
  Future<List<PlaceRestaurant>> classement(String restaurantId);

  /// Qui y a publié le premier moment ; `null` si personne.
  Future<Decouverte?> decouverte(String restaurantId);

  /// Chaque restaurant où mes abonnements sont allés, et ce qu'ils en ont
  /// fait : de quoi calculer les badges d'une fiche.
  Future<List<ChiffresRestaurant>> restaurantsDeMesAbonnements();

  /// « On y va ? » : propose [restaurantId] à chacune des personnes de
  /// [a] (des comptes que je suis), pour [quand]. Chacune est prévenue.
  Future<void> proposer(
    String restaurantId, {
    required List<String> a,
    required QuandProposition quand,
  });
}
