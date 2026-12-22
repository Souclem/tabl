import 'package:supabase_flutter/supabase_flutter.dart';

import '../config_mapbox.dart';

import 'aide/retour_service.dart';
import 'memoire_reseau.dart';
import 'aide/retour_service_supabase.dart';
import 'auth/auth_service.dart';
import 'auth/auth_service_supabase.dart';
import 'avis/avis.dart';
import 'carte/carte_service.dart';
import 'carte/carte_service_supabase.dart';
import 'carte/recherche_endroit.dart';
import 'instants/instant_service.dart';
import 'instants/instant_service_supabase.dart';
import 'aide/demande_de_note.dart';
import 'notifications/choix_notifications.dart';
import 'notifications/notification_service.dart';
import 'notifications/notification_service_supabase.dart';
import 'notifications/notifications_systeme.dart';
import 'onboarding/premiers_pas.dart';
import 'photos/camera.dart';
import 'photos/camera_service_appareil.dart';
import 'position/position_service.dart';
import 'position/position_service_geolocator.dart';
import 'restaurants/annuaire_foursquare.dart';
import 'restaurants/annuaire_google.dart';
import 'restaurants/annuaire_restaurants.dart';
import 'restaurants/api_google_places.dart';
import 'restaurants/api_lieux_en_memoire.dart';
import 'restaurants/identification_ia_supabase.dart';
import 'restaurants/fiche_restaurant_service.dart';
import 'restaurants/fiche_restaurant_service_supabase.dart';
import 'restaurants/liste_restaurants.dart';
import 'restaurants/liste_service_supabase.dart';
import 'restaurants/partage_service.dart';
import 'restaurants/partage_service_supabase.dart';
import 'restaurants/recherche_lieu_service.dart';
import 'restaurants/lieux_google_supabase.dart';
import 'restaurants/restaurants_tabl_supabase.dart';
import 'restaurants/reperage_publication.dart';
import 'social/abonnement_service.dart';
import 'social/abonnement_service_supabase.dart';
import 'souvenirs/envoi_publications.dart';
import 'souvenirs/souvenir_service.dart';
import 'souvenirs/souvenir_service_supabase.dart';
import 'tables/table_service.dart';
import 'tables/table_service_supabase.dart';
import 'version_app.dart';
import 'version_app_supabase.dart';

/// Tous les services de l'app, rangés au même endroit.
///
/// L'app branche [ServicesSupabase], une seule fois, dans `main` ; un
/// test en donne des simulés. Les écrans les lisent ici au lieu de se
/// les passer de main en main, et aucun écran ne construit lui-même un
/// service Supabase.
abstract interface class ServicesTabl {
  AuthService get auth;
  SouvenirService get souvenirs;
  AbonnementService get abonnements;
  TableService get tables;
  CarteService get carte;
  AvisService get avis;
  InstantService get instants;
  NotificationService get notifications;

  /// Les notifications coupées dans les Réglages (au compte).
  ChoixNotifications get choixNotifications;

  /// Proposer de noter l'app, après quelques moments publiés.
  DemandeDeNote get demandeDeNote;
  ListeService get listes;

  FicheRestaurantService get ficheRestaurant;

  /// Les publications partagées depuis TikTok, Instagram… vers Tabl.
  PartageService get partage;

  /// Les notifications du téléphone ; `null` : aucune (un test).
  NotificationsSysteme? get notificationsSysteme;

  RechercheLieuService get rechercheLieu;

  /// Villes, quartiers, adresses : le géocodage de la carte.
  RechercheEndroitService get rechercheEndroit;
  PositionService get position;
  RetourService get retour;

  /// La version minimale que la base exige de l'app installée.
  VersionAppService get version;

  /// La file d'envoi des publications : une seule pour toute l'app, la
  /// cloche et la reprise partagent ses verrous.
  EnvoiPublications get envois;

  /// Les premiers pas du compte connecté : les bulles déjà vues sur ce
  /// téléphone, et celles qui viennent.
  PremiersPas get premiersPas;

  /// Une caméra neuve, pour un parcours de création.
  CameraService nouvelleCamera();

  /// Le réseau répond-il ? « Aucune connexion internet » quand il manque.
  EtatReseau get reseau;
}

/// Le seul endroit où l'on crée un annuaire des restaurants : une
/// implémentation d'[AnnuaireRestaurants] par [SourceAnnuaire]. Appelé par
/// `AnnuaireSelonLaBase` pour le monde de l'interrupteur de la base.
AnnuaireRestaurants annuaireRestaurants(
  SupabaseClient client,
  SourceAnnuaire source, {
  String cleGoogle = '',
  String adresseGoogle = '',
}) {
  final tabl = RestaurantsTablSupabase(client);
  return switch (source) {
    SourceAnnuaire.foursquare => AnnuaireFoursquare(tabl),
    SourceAnnuaire.google => AnnuaireGoogle(
      tabl: tabl,
      // Ce qui vient d'être demandé n'est pas redemandé : chaque appel se
      // paie.
      api: ApiLieuxEnMemoire(
        ApiGooglePlaces(cleGoogle, adresse: adresseGoogle),
      ),
      lieux: LieuxGoogleSupabase(client),
    ),
  };
}

/// Les services branchés sur Supabase, chacun créé à sa première
/// demande. À construire après `TablBackend.demarrer` et
/// `TablBackend.demarrerEnvois`, avec le même [annuaire].
class ServicesSupabase implements ServicesTabl {
  ServicesSupabase(
    this._client, {
    required this.envois,
    required this.annuaire,
    required this.reseau,
  });

  @override
  final EtatReseau reseau;

  final SupabaseClient _client;

  /// L'annuaire des restaurants du monde en cours (`AnnuaireSelonLaBase`) :
  /// il cherche pour les écrans et enregistre pour les services.
  final AnnuaireRestaurants annuaire;

  @override
  final EnvoiPublications envois;

  @override
  late final AuthService auth = AuthServiceSupabase(_client);
  @override
  late final SouvenirService souvenirs = SouvenirServiceSupabase(
    _client,
    restaurants: annuaire,
  );
  @override
  late final AbonnementService abonnements = AbonnementServiceSupabase(_client);
  @override
  late final TableService tables = TableServiceSupabase(
    _client,
    restaurants: annuaire,
  );
  @override
  late final CarteService carte = CarteServiceSupabase(
    _client,
    restaurants: annuaire,
  );
  @override
  late final AvisService avis = AvisServiceSupabase(_client);
  @override
  late final InstantService instants = InstantServiceSupabase(_client);
  @override
  late final NotificationService notifications = NotificationServiceSupabase(
    _client,
  );
  @override
  late final ListeService listes = ListeServiceSupabase(
    _client,
    restaurants: annuaire,
  );
  @override
  late final FicheRestaurantService ficheRestaurant =
      FicheRestaurantServiceSupabase(_client);
  @override
  late final PartageService partage = PartageServiceSupabase(
    _client,
    restaurants: annuaire,
    reperage: ReperageRestaurant(
      lieux: rechercheLieu,
      endroits: rechercheEndroit,
      ia: IdentificationIASupabase(_client),
    ),
  );
  @override
  late final DemandeDeNote demandeDeNote = DemandeDeNote.duTelephone();
  @override
  late final ChoixNotifications choixNotifications = ChoixNotificationsSupabase(
    _client,
  );
  @override
  late final NotificationsSysteme? notificationsSysteme =
      NotificationsSystemeSupabase(_client);

  @override
  RechercheLieuService get rechercheLieu => annuaire;
  @override
  late final RechercheEndroitService rechercheEndroit = RechercheEndroitMapbox(
    ConfigMapbox.token,
  );
  @override
  late final PositionService position = PositionServiceGeolocator();
  @override
  late final RetourService retour = RetourServiceSupabase(_client);
  @override
  late final VersionAppService version = VersionAppServiceSupabase(_client);
  @override
  late final PremiersPas premiersPas = PremiersPas(
    MemoirePremiersPasPreferences(),
  );

  @override
  CameraService nouvelleCamera() => CameraServiceAppareil();
}
