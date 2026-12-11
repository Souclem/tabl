import 'lieu_restaurant.dart';
import 'recherche_lieu_service.dart';

/// Ce qui relie un restaurant de Tabl à son annuaire : une colonne de
/// `restaurants` (`fsq_place_id`, `lieu_google_id`) et sa valeur.
typedef LienAnnuaire = ({String colonne, String valeur});

/// Le dépôt des restaurants de Tabl (la table `restaurants` et ses
/// fonctions de recherche), partagé par tous les annuaires.
///
/// La base n'y montre que les restaurants de l'annuaire en cours, plus
/// ceux saisis à la main et les lieux personnels, communs aux deux. Quand
/// l'annuaire est copié dans la base (Foursquare), sa recherche y mêle
/// aussi les lieux de l'annuaire pas encore dans Tabl.
abstract interface class RestaurantsTabl implements RechercheLieuService {
  /// L'id d'un lieu qui ne vient d'aucun annuaire : déjà dans Tabl,
  /// personnel, ou saisi à la main (même nom et même ville = même
  /// restaurant), créé s'il le faut. `null` pour un lieu trouvé par un
  /// annuaire : c'est à lui de le retrouver ([idPar], [creer]).
  Future<String?> idSansAnnuaire(LieuRestaurant lieu);

  /// Le restaurant relié à son annuaire par [lien], ou `null`.
  Future<String?> idPar(LienAnnuaire lien);

  /// Crée le restaurant de [lieu], relié par [lien] ; si un autre l'a créé
  /// au même instant, rend le sien.
  Future<String> creer(LieuRestaurant lieu, LienAnnuaire lien);
}
