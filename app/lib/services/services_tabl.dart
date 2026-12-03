import 'package:supabase_flutter/supabase_flutter.dart';

import 'aide/retour_service.dart';
import 'aide/retour_service_supabase.dart';
import 'auth/auth_service.dart';
import 'auth/auth_service_supabase.dart';
import 'avis/avis.dart';
import 'carte/carte_service.dart';
import 'carte/carte_service_supabase.dart';
import 'instants/instant_service.dart';
import 'instants/instant_service_supabase.dart';
import 'notifications/notification_service.dart';
import 'notifications/notification_service_supabase.dart';
import 'notifications/notifications_systeme.dart';
import 'onboarding/premiers_pas.dart';
import 'photos/camera.dart';
import 'photos/camera_service_appareil.dart';
import 'position/position_service.dart';
import 'position/position_service_geolocator.dart';
import 'restaurants/fiche_restaurant_service.dart';
import 'restaurants/fiche_restaurant_service_supabase.dart';
import 'restaurants/liste_restaurants.dart';
import 'restaurants/liste_service_supabase.dart';
import 'restaurants/recherche_lieu_service.dart';
import 'restaurants/recherche_lieu_service_supabase.dart';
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
  ListeService get listes;
  FicheRestaurantService get ficheRestaurant;

  /// Les notifications du téléphone ; `null` : aucune (un test).
  NotificationsSysteme? get notificationsSysteme;

  RechercheLieuService get rechercheLieu;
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
}

/// Les services branchés sur Supabase, chacun créé à sa première
/// demande. À construire après `TablBackend.demarrer` et
/// `TablBackend.demarrerEnvois`.
class ServicesSupabase implements ServicesTabl {
  ServicesSupabase(this._client, {required this.envois});

  final SupabaseClient _client;

  @override
  final EnvoiPublications envois;

  @override
  late final AuthService auth = AuthServiceSupabase(_client);
  @override
  late final SouvenirService souvenirs = SouvenirServiceSupabase(_client);
  @override
  late final AbonnementService abonnements = AbonnementServiceSupabase(_client);
  @override
  late final TableService tables = TableServiceSupabase(_client);
  @override
  late final CarteService carte = CarteServiceSupabase(_client);
  @override
  late final AvisService avis = AvisServiceSupabase(_client);
  @override
  late final InstantService instants = InstantServiceSupabase(_client);
  @override
  late final NotificationService notifications = NotificationServiceSupabase(
    _client,
  );
  @override
  late final ListeService listes = ListeServiceSupabase(_client);
  @override
  late final FicheRestaurantService ficheRestaurant =
      FicheRestaurantServiceSupabase(_client);
  @override
  late final NotificationsSysteme? notificationsSysteme =
      NotificationsSystemeSupabase(_client);
  @override
  late final RechercheLieuService rechercheLieu = RechercheLieuServiceSupabase(
    _client,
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
