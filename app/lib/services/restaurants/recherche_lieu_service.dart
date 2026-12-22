import '../carte/lieu_carte.dart';
import 'lieu_restaurant.dart';

/// Des lieux trop serrés pour être montrés un par un sur la carte :
/// combien, et à leur position moyenne (une bulle chiffrée).
typedef GroupeLieux = ({double latitude, double longitude, int nombre});

/// Ce que la base rend pour une zone de la carte où l'on choisit un
/// restaurant : les lieux épars un par un, les serrés en groupes.
typedef LieuxDeZone = ({List<LieuRestaurant> lieux, List<GroupeLieux> groupes});

/// Chercher un restaurant pendant la frappe : les lieux déjà dans Tabl
/// et l'annuaire (Foursquare OS Places), triés par pertinence puis par
/// proximité si une position est connue.
abstract interface class RechercheLieuService {
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  });

  /// Les lieux à moins de [rayonM] d'un point (là où une photo a été
  /// prise), du plus proche au plus loin, avec leur distance à ce point.
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  });

  /// Les lieux de [zone] (la carte où l'on choisit un restaurant),
  /// regardée au zoom [zoom] : ceux de Tabl et l'annuaire, chacun une
  /// fois, un par un là où ils sont épars, en groupes chiffrés là où ils
  /// sont serrés (comptés par la base : la carte ne charge pas tout).
  /// Sans distance.
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom});

  /// Mes lieux personnels (« Chez mes parents »), par ordre alphabétique :
  /// la recherche ne les propose jamais, à personne.
  Future<List<LieuRestaurant>> mesLieuxPersonnels();
}
