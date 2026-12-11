import '../position/position_service.dart';
import 'lieu_restaurant.dart';
import 'publication_partagee.dart';
import 'reperage_publication.dart';

/// Un restaurant enregistré depuis une publication : sa ligne dans Tabl,
/// et s'il vient d'entrer dans mes envies (`false` : il y était déjà).
typedef EnregistrementPartage = ({String restaurantId, bool nouveau});

/// Les publications partagées vers Tabl depuis une autre app (TikTok,
/// Instagram, YouTube…) : les recevoir, les lire, enregistrer leur
/// restaurant avec leur lien, et retrouver ce lien sur la fiche.
abstract interface class PartageService {
  /// Ce que les autres apps ont partagé vers Tabl depuis la dernière fois
  /// (un lien, souvent avec du texte). Pris : chacun n'arrive qu'une fois.
  Future<List<String>> prendreRecus();

  /// La publication avec ce que sa plateforme en laisse voir (sa légende)
  /// et son vrai lien (les liens courts suivis). Rien de lu : telle quelle.
  Future<PublicationPartagee> lire(PublicationPartagee publication);

  /// Le restaurant de la publication lue : trouvé sans doute possible
  /// quand elle en dit assez (une adresse, le lieu tagué, une ville et un
  /// nom sans pareil), sinon les restaurants possibles, autour de là où
  /// elle se passe — ou de [ici]. Voir [ReperageRestaurant].
  Future<RestaurantRepere> reperer(
    PublicationPartagee publication, {
    Coordonnees? ici,
  });

  /// Enregistre [lieu] (l'y fait entrer s'il n'est que dans l'annuaire)
  /// avec le lien de [publication]. Déjà enregistré : son premier lien
  /// reste (`nouveau` à `false`).
  Future<EnregistrementPartage> enregistrer(
    LieuRestaurant lieu,
    PublicationPartagee publication,
  );

  /// « Ce n'est pas le bon restaurant » : retiré de mes envies.
  Future<void> retirer(String restaurantId);

  /// La publication d'où vient mon enregistrement de ce restaurant ;
  /// `null` : pas enregistré, ou enregistré à la main.
  Future<PublicationPartagee?> source(String restaurantId);
}
