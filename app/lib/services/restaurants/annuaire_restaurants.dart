import '../carte/lieu_carte.dart';
import 'lieu_restaurant.dart';
import 'recherche_lieu_service.dart';

/// L'annuaire des restaurants : deux mondes complètement séparés
/// (décision du 2026-12-08). Un seul interrupteur, en base, pour toute
/// l'app (`annuaire_actif`, migration `20261208010000_mondes_separes`) ;
/// l'app le suit (`AnnuaireSelonLaBase`). Chaque restaurant appartient au
/// monde où il a été créé, ceux écrits à la main et les lieux personnels
/// compris, et la base ne montre que ceux du monde en cours, leurs
/// moments, envies, listes… Rien n'est commun, sauf les comptes et les
/// abonnements.
///
/// Brancher une nouvelle source : un nom ici, une implémentation
/// d'[AnnuaireRestaurants] (le compilateur dit ce qui manque), une ligne
/// dans `annuaireRestaurants` (`services_tabl.dart`), et en base sa table
/// d'identifiants, sa colonne sur `restaurants` et sa place dans `source`
/// (comme `lieux_google`).
enum SourceAnnuaire {
  /// Foursquare OS Places, copié dans la base (`lieux_reference`, licence
  /// Apache 2.0 : le stockage est permis) : `AnnuaireFoursquare`.
  foursquare,

  /// Google Places (API « New »), consulté en direct : `AnnuaireGoogle`.
  google;

  /// D'après son nom en base (`annuaire_actif.source`) ; Foursquare s'il
  /// est inconnu.
  static SourceAnnuaire depuisNom(String nom) => values.firstWhere(
    (s) => s.name == nom.trim().toLowerCase(),
    orElse: () => foursquare,
  );
}

/// Retrouver la ligne `restaurants` d'un lieu choisi, et la créer la
/// première fois : ce dont ont besoin ceux qui enregistrent un restaurant
/// (un moment, un partage, une proposition de Table, une envie).
abstract interface class RegistreRestaurants {
  /// L'id `restaurants` de [lieu] : déjà dans Tabl, personnel, saisi à la
  /// main, ou trouvé par l'annuaire (créé la première fois qu'il sert,
  /// jamais deux fois).
  Future<String> idPour(LieuRestaurant lieu);
}

/// Un annuaire de restaurants : tout ce que l'app lui demande, chercher
/// ([RechercheLieuService]) et enregistrer ([RegistreRestaurants]).
///
/// Une implémentation par annuaire (`AnnuaireFoursquare`,
/// `AnnuaireGoogle`), créée à un seul endroit (`annuaireRestaurants`,
/// dans `services_tabl.dart`) ; l'app passe par celle du monde en cours
/// (`AnnuaireSelonLaBase`).
abstract interface class AnnuaireRestaurants
    implements RechercheLieuService, RegistreRestaurants {
  SourceAnnuaire get source;
}

/// Un annuaire consulté en direct par Internet (l'API de Google Places,
/// demain une autre).
///
/// Il rend des lieux prêts pour l'app : le nom, la ville, l'adresse sans
/// la ville (« Rue du Pont 16 »), la position, les catégories dans le
/// vocabulaire de l'app (celui de Foursquare : « Italian Restaurant »,
/// voir `libelleCategorie`), et [LieuRestaurant.annuaire] rempli.
/// Seulement des lieux où l'on mange ou boit.
abstract interface class ApiLieux {
  /// Les lieux qui portent [texte], les plus proches de ([latitude],
  /// [longitude]) d'abord quand on les connaît, avec leur distance.
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  });

  /// Les lieux à moins de [rayonM] d'un point, du plus proche au plus
  /// loin, avec leur distance.
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  });

  /// Les lieux les plus connus de [zone], sans distance.
  Future<List<LieuRestaurant>> lieuxDansZone(ZoneCarte zone);
}
