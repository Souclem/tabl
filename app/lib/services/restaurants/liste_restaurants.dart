import 'dart:typed_data';

import '../carte/lieu_carte.dart';
import 'lieu_restaurant.dart';

import '../../l10n/textes.dart';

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
    this.categories = const [],
  });

  final String restaurantId;
  final String nom;
  final String ville;

  /// Celles de l'annuaire, la principale en tête.
  final List<String> categories;
  final double? latitude;
  final double? longitude;
}

/// Ce qui remplit seule une liste par ville ou par cuisine.
enum GenreRegle { ville, cuisine }

/// La règle d'une liste par ville (« Liège ») ou par cuisine (le nom d'un
/// `TypeCuisine`, « italien ») : ses restaurants y entrent seuls.
typedef RegleListe = ({GenreRegle genre, String valeur});

/// Une liste de restaurants d'un profil (onglet Listes) : privée (son
/// auteur seul la voit) ou publique (elle suit alors la confidentialité du
/// profil). Ce que la base laisse voir est déjà filtré.
///
/// Une liste par ville ou par cuisine que son auteur a touchée garde sa
/// [regle] : ses [restaurants] rangés et ajoutés à la main, ceux qu'il a
/// retirés ([retraits], qui ne reviennent pas), et [supprimee] (on la
/// retrouve dans « Listes supprimées »).
class ListeRestaurants {
  const ListeRestaurants({
    required this.id,
    required this.auteurId,
    required this.auteurPseudo,
    required this.nom,
    required this.publique,
    required this.restaurants,
    this.description,
    this.auteurPhotoUrl,
    this.estAMoi = false,
    this.enregistree = false,
    this.couverture = const [],
    this.regle,
    this.retraits = const [],
    this.supprimee = false,
  });

  final String id;
  final String auteurId;
  final String auteurPseudo;

  /// La photo de son auteur (une liste d'un autre la montre) ; `null` :
  /// aucune.
  final String? auteurPhotoUrl;
  final String nom;
  final String? description;
  final bool publique;
  final List<RestaurantDeListe> restaurants;

  /// Ma liste : je la modifie ; celle d'un autre : je l'enregistre.
  final bool estAMoi;

  /// Celle d'un autre, que j'ai enregistrée.
  final bool enregistree;

  /// Les photos choisies pour sa couverture (chemins du bucket
  /// `souvenirs`), la grande en premier ; vide : les plus aimées.
  final List<String> couverture;

  /// `null` : une liste faite maison.
  final RegleListe? regle;
  final List<RestaurantDeListe> retraits;
  final bool supprimee;

  ListeRestaurants copierAvec({
    String? nom,
    String? description,
    bool? publique,
    List<RestaurantDeListe>? restaurants,
    bool? enregistree,
    List<String>? couverture,
    List<RestaurantDeListe>? retraits,
    bool? supprimee,
  }) => ListeRestaurants(
    id: id,
    auteurId: auteurId,
    auteurPseudo: auteurPseudo,
    auteurPhotoUrl: auteurPhotoUrl,
    nom: nom ?? this.nom,
    description: description ?? this.description,
    publique: publique ?? this.publique,
    restaurants: restaurants ?? this.restaurants,
    estAMoi: estAMoi,
    enregistree: enregistree ?? this.enregistree,
    couverture: couverture ?? this.couverture,
    regle: regle,
    retraits: retraits ?? this.retraits,
    supprimee: supprimee ?? this.supprimee,
  );
}

/// Ce qu'une liste montre d'une adresse, tel que je peux le voir : la
/// photo du moment le plus aimé de l'auteur de la liste, ses ressentis, et
/// mes abonnements qui y sont allés.
class AdresseDeListe {
  const AdresseDeListe({
    required this.restaurantId,
    this.photoUrl,
    this.vignetteUrl,
    this.cheminPhoto,
    this.souvenirPhoto,
    this.jaime = 0,
    this.ressentis = const [],
    this.proches = 0,
    this.visages = const [],
    this.idsVisages = const [],
    this.ressentisProches = const [],
    this.datesRessentisProches = const [],
  });

  final String restaurantId;

  /// Sa photo principale, sur le moment le plus aimé ; `null` : aucune que
  /// je puisse voir.
  final String? photoUrl;

  /// Sa miniature (là où elle est petite : sa ligne, une couverture de
  /// carte) ; `null` : une photo d'avant les miniatures.
  final String? vignetteUrl;
  final String? cheminPhoto;

  /// La publication de cette photo : la toucher l'ouvre.
  final String? souvenirPhoto;

  /// Les j'aime de ce moment.
  final int jaime;

  /// Ceux de l'auteur de la liste (emoji), du plus récent au plus ancien ;
  /// vide : il n'y est pas allé, ou n'a rien noté.
  final List<String> ressentis;

  /// Mes abonnements qui y sont allés, et la tête de trois d'entre eux.
  final int proches;
  final List<VisageCarte> visages;

  /// Le compte de chacun de ces [visages], dans le même ordre (toucher une
  /// tête ouvre son profil) ; vide : la base ne le dit pas encore.
  final List<String> idsVisages;
  final List<String> ressentisProches;
  final List<DateTime?> datesRessentisProches;
}

/// Une de mes photos, à choisir pour la couverture d'une liste : celle
/// d'une de mes publications, ou une prise dans le téléphone (son chemin
/// commence alors par [prefixeCouverture]).
typedef PhotoDeListe = ({String chemin, String url});

/// Trois photos au plus sur une couverture : une grande, deux petites.
const photosMaxCouverture = 3;

/// Dans `listes.couverture`, une photo du bucket `couvertures` (prise
/// dans le téléphone, 2026-12-15) ; les autres chemins sont ceux des
/// photos des publications.
const prefixeCouverture = 'couvertures/';

/// Les listes de restaurants : les miennes, celles des autres, celles que
/// j'ai enregistrées. La RLS décide de ce qui se voit
/// (`20261117010000_listes.sql`).
abstract interface class ListeService {
  /// Les listes d'un profil que je peux voir, de la plus récente à la plus
  /// ancienne (toutes les miennes sur mon profil).
  Future<List<ListeRestaurants>> listesDe(String auteurId);

  /// Les listes des autres que j'ai épinglées (et que je vois encore).
  Future<List<ListeRestaurants>> listesEnregistrees();

  /// Les listes publiques des personnes que je suis (faites maison, avec
  /// au moins une adresse), les plus récemment changées d'abord.
  Future<List<ListeRestaurants>> listesDeMesAbonnements();

  /// Crée une liste à moi, avec ses restaurants dans cet ordre.
  Future<ListeRestaurants> creer({
    required String nom,
    String? description,
    required bool publique,
    required List<RestaurantDeListe> restaurants,
  });

  /// Enregistre ce que [liste] est devenue : nom, description, privée ou
  /// publique, et ses restaurants dans leur nouvel ordre ; pour une liste
  /// par règle, aussi ceux retirés.
  Future<void> modifier(ListeRestaurants liste);

  Future<void> supprimer(String listeId);

  /// Ma liste par ville ou par cuisine, la première fois que je la touche :
  /// ses restaurants dans cet ordre, ceux retirés.
  Future<ListeRestaurants> creerParRegle(
    RegleListe regle, {
    required List<RestaurantDeListe> restaurants,
    List<RestaurantDeListe> retraits = const [],
    bool publique = true,
  });

  /// Supprime ma liste par règle (on la retrouve), ou la rétablit.
  Future<void> supprimerParRegle(String listeId, {required bool supprimee});

  /// Les règles des listes privées ou supprimées de [auteurId] : ce qu'il
  /// ne faut pas recalculer à sa place.
  Future<Set<RegleListe>> listesMasquees(String auteurId);

  /// Un restaurant trouvé par la recherche (l'annuaire), pour une liste :
  /// on peut y mettre un restaurant où l'on n'est jamais allé (« Envie à
  /// deux », 2026-12-15). Créé dans Tabl la première fois qu'il sert.
  Future<RestaurantDeListe> restaurantPour(LieuRestaurant lieu);

  /// Épingle la liste d'un autre parmi les miennes, ou la retire (en base :
  /// `listes_enregistrees`).
  Future<void> enregistrer(String listeId, {required bool enregistrer});

  /// Ce que je peux voir de ces [restaurants] dans les listes de
  /// [profilId], par identifiant de restaurant.
  Future<Map<String, AdresseDeListe>> adresses(
    String profilId,
    Iterable<String> restaurants,
  );

  /// Les adresses que j'ai enregistrées, de la plus récente à la plus
  /// ancienne.
  Future<List<RestaurantDeListe>> enregistrement();

  /// De quoi afficher des photos de moments : chemin → adresse. Celles que
  /// je n'ai pas le droit de voir n'y sont pas.
  Future<Map<String, String>> photos(Iterable<String> chemins);

  /// Les photos de toutes mes publications : celles de ces [restaurants]
  /// d'abord (les plus aimées en tête), puis les autres, les plus récentes
  /// d'abord (2026-12-15).
  Future<List<PhotoDeListe>> mesPhotos(Iterable<String> restaurants);

  /// Une photo du téléphone pour la couverture de ma liste [listeId],
  /// envoyée sans ses métadonnées ; pas encore choisie.
  Future<PhotoDeListe> deposerCouverture(String listeId, Uint8List photo);

  /// Retire du stockage ces photos prises dans le téléphone (celles qui ne
  /// sont plus sur une couverture) ; les autres chemins sont ignorés.
  Future<void> retirerCouvertures(Iterable<String> chemins);

  /// Choisit la couverture de ma liste ; vide : les plus aimées, choisies
  /// par l'app.
  Future<void> choisirCouverture(String listeId, List<String> chemins);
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

/// Qui voit une liste : « Privée » (moi seul) ou « Publique » (comme mes
/// moments « Tout le monde » : mes abonnés si mon profil est privé).
String libelleVisibiliteListe({required bool publique}) =>
    publique ? tr.listePublique : tr.listePrivee;
