import 'package:supabase_flutter/supabase_flutter.dart';

import 'client_avec_delai.dart';
import 'notifications/notifications_systeme.dart';
import 'restaurants/annuaire_restaurants.dart';
import 'souvenirs/depot_publication_supabase.dart';
import 'souvenirs/envoi_publications.dart';
import 'souvenirs/reprise_publications.dart';

/// Point d'entrée du backend.
///
/// À appeler une fois au démarrage, avant `runApp`. Le SDK Supabase
/// restaure au passage la session enregistrée sur le téléphone : un
/// utilisateur déjà connecté n'a pas à ressaisir son mot de passe.
class TablBackend {
  const TablBackend._();

  static Future<void> demarrer({
    required String url,
    required String clePubliable,
  }) async {
    await Supabase.initialize(
      url: url,
      publishableKey: clePubliable,
      // Une requête sans réponse échoue au lieu d'attendre sans fin.
      httpClient: ClientAvecDelai(),
    );
    _demarre = true;
  }

  /// Ouvre la file d'envoi des publications et la relance, maintenant puis à
  /// chaque retour de l'app au premier plan. À appeler après [demarrer] ;
  /// [restaurants] : l'annuaire choisi, qui enregistre le restaurant d'une
  /// publication.
  static Future<void> demarrerEnvois({
    required RegistreRestaurants restaurants,
  }) async {
    final envois = await EnvoiPublications.ouvrir(
      DepotPublicationSupabase(client, restaurants: restaurants),
      rappels: RappelsSystemeIos(),
    );
    _envois = envois;
    ReprisePublications(envois).demarrer();
  }

  static EnvoiPublications? _envois;

  /// La file d'envoi, une instance unique pour toute l'app : la cloche et la
  /// reprise doivent partager ses verrous.
  static EnvoiPublications get envois => _envois!;

  static bool _demarre = false;

  /// `true` une fois [demarrer] appelé — jamais pendant les tests, où
  /// Supabase n'est pas initialisé.
  static bool get estDemarre => _demarre;

  /// Le client Supabase, une fois [demarrer] appelé.
  static SupabaseClient get client => Supabase.instance.client;

  /// La session en cours, ou `null` si personne n'est connecté.
  static Session? get session => client.auth.currentSession;
}
