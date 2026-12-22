import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth/session_trousseau.dart';
import 'client_avec_delai.dart';
import 'memoire_reseau.dart';
import 'notifications/notifications_systeme.dart';
import 'restaurants/annuaire_restaurants.dart';
import 'souvenirs/depot_publication_supabase.dart';
import 'souvenirs/envoi_publications.dart';
import 'souvenirs/reprise_publications.dart';
import 'stockage/liens_signes.dart';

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
      // Aucun lien n'ouvre de session : la connexion se fait dans l'app
      // (mot de passe, code reçu par e-mail, Apple, Google). Sans ça, un
      // lien `tabl://…` portant des jetons connectait l'app au compte de
      // celui qui l'avait fabriqué (audit du 2026-12-18).
      authOptions: FlutterAuthClientOptions(
        detectSessionInUri: false,
        // La session dans le trousseau du téléphone, pas dans les
        // préférences (`SessionDansLeTrousseau`).
        localStorage: SessionDansLeTrousseau(
          cle: 'sb-${Uri.parse(url).host.split('.').first}-auth-token',
        ),
      ),
      // Une requête sans réponse échoue au lieu d'attendre sans fin.
      httpClient: ClientAvecDelai(etat: reseau),
    );
    _client = ClientDonnees(
      url,
      clePubliable,
      principal: Supabase.instance.client,
      reseau: reseau,
      // Sans réseau, les dernières lectures gardées répondent à sa place.
      httpClient: ClientAvecDelai(memoire: memoireReseau, etat: reseau),
    );
    // Déconnexion (ou session perdue) : rien ne reste pour le compte
    // suivant.
    client.auth.onAuthStateChange.listen((etat) {
      if (etat.event == AuthChangeEvent.signedOut) {
        unawaited(memoireReseau.toutEffacer());
        unawaited(oublierLiensSignes());
      }
    });
    _demarre = true;
  }

  /// Le réseau répond-il ? Suivi par chaque requête vers la base.
  static final reseau = EtatReseau();

  /// Les dernières lectures de la base, gardées sur le téléphone pour
  /// l'app sans réseau.
  static final memoireReseau = MemoireReseau(
    dossier: () async {
      try {
        final cache = await getApplicationCacheDirectory();
        return Directory('${cache.path}/tabl_lectures');
      } catch (_) {
        return null;
      }
    },
  );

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
    ReprisePublications(envois, reseau: reseau).demarrer();
  }

  static EnvoiPublications? _envois;

  /// La file d'envoi, une instance unique pour toute l'app : la cloche et la
  /// reprise doivent partager ses verrous.
  static EnvoiPublications get envois => _envois!;

  static bool _demarre = false;

  /// `true` une fois [demarrer] appelé — jamais pendant les tests, où
  /// Supabase n'est pas initialisé.
  static bool get estDemarre => _demarre;

  static SupabaseClient? _client;

  /// Le client Supabase de l'app, une fois [demarrer] appelé (voir
  /// [ClientDonnees]).
  static SupabaseClient get client => _client!;

  /// La session en cours, ou `null` si personne n'est connecté.
  static Session? get session => client.auth.currentSession;
}

/// Le client de l'app : les données, les photos et les fonctions Edge, avec
/// la session du client [principal] (celui de `Supabase.initialize`, qui
/// la garde sur le téléphone et la renouvelle), son [auth] compris.
///
/// Pourquoi un second client : sans réseau, une session vieille de plus
/// d'une heure ne peut pas renouveler son jeton, et le client de Supabase
/// abandonne alors chaque requête avant de l'envoyer — même la mémoire
/// des lectures ([ClientAvecDelai]) n'était jamais consultée, l'app
/// rouverte hors ligne restait vide. Ici, la requête part avec l'ancien
/// jeton : elle échoue sur le réseau, et la mémoire y répond. Avec le
/// réseau, rien ne change : le jeton est renouvelé avant de partir.
class ClientDonnees extends SupabaseClient {
  ClientDonnees(
    super.supabaseUrl,
    super.supabaseKey, {
    required this.principal,
    required EtatReseau reseau,
    super.httpClient,
  }) : super(
         accessToken: () =>
             jetonDesDonnees(principal.auth, sansReseau: reseau.sansReseau),
         authOptions: const AuthClientOptions(autoRefreshToken: false),
       );

  final SupabaseClient principal;

  @override
  GoTrueClient get auth => principal.auth;
}

/// Le jeton qui accompagne une requête : celui de la session, renouvelé
/// s'il a expiré. Sans réseau pour le renouveler ([sansReseau], ou le
/// renouvellement qui échoue), l'ancien, tout de suite : le client de
/// Supabase réessaie dix secondes avant d'abandonner, et chaque écran
/// attendait d'autant. Sans session, `null` (la clé publique).
Future<String?> jetonDesDonnees(
  GoTrueClient auth, {
  ValueListenable<bool>? sansReseau,
}) async {
  final session = auth.currentSession;
  if (session == null || !session.isExpired) return session?.accessToken;
  if (sansReseau?.value ?? false) return session.accessToken;
  final renouvele = auth.getSession().then((s) => s?.accessToken);
  final absent = Completer<String?>();
  void ecouter() {
    if ((sansReseau?.value ?? false) && !absent.isCompleted) {
      absent.complete(auth.currentSession?.accessToken);
    }
  }

  sansReseau?.addListener(ecouter);
  try {
    return await Future.any([renouvele, absent.future]);
  } on AuthRetryableFetchException {
    return auth.currentSession?.accessToken;
  } finally {
    sansReseau?.removeListener(ecouter);
    renouvele.ignore();
  }
}
