import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'config_annuaire.dart';
import 'config_mapbox.dart';
import 'config_supabase.dart';
import 'ecrans/ecran_connexion.dart';
import 'ecrans/ecran_mise_a_jour.dart';
import 'ecrans/ecran_onboarding.dart';
import 'ecrans/ecran_principal.dart';
import 'navigation/fournisseur_services.dart';
import 'navigation/langue_de_l_app.dart';
import 'navigation/mon_profil.dart';
import 'navigation/vers_la_carte.dart';

import 'l10n/textes.dart';

Future<void> main() async {
  // Obligatoire avant tout appel asynchrone précédant `runApp`.
  WidgetsFlutterBinding.ensureInitialized();

  // Une erreur ne laisse jamais le gris de Flutter dans l'app publiée, et
  // aucune ne passe sans être écrite dans la console (pas encore de suivi
  // des plantages : il demanderait un paquet).
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const TablErreurAffichage();
  }
  PlatformDispatcher.instance.onError = (erreur, pile) {
    debugPrint('Erreur non rattrapée : $erreur\n$pile');
    return true;
  };

  if (ConfigMapbox.token.isEmpty) {
    debugPrint(
      'Token Mapbox absent : lancer avec --dart-define-from-file=.env '
      '(la carte restera vide).',
    );
  }
  MapboxOptions.setAccessToken(ConfigMapbox.token);

  await TablBackend.demarrer(
    url: ConfigSupabase.url,
    clePubliable: ConfigSupabase.clePubliable,
  );
  // Le monde des restaurants que la base a choisi pour toute l'app
  // (Foursquare ou Google), suivi pendant que l'app tourne.
  final annuaire = await AnnuaireSelonLaBase.ouvrir(
    interrupteur: InterrupteurAnnuaireSupabase(TablBackend.client),
    memoire: MemoireAnnuairePreferences(),
    creer: (source) => annuaireRestaurants(
      TablBackend.client,
      source,
      cleGoogle: ConfigAnnuaire.cleGoogle,
      adresseGoogle: ConfigAnnuaire.adresseGoogle,
    ),
  );

  await TablBackend.demarrerEnvois(restaurants: annuaire);

  // Lue avant le premier écran : l'Explorer s'ouvre directement dans la
  // bonne apparence ; chaque changement est retenu sur l'appareil.
  final preferenceApparence = PreferenceApparencePreferences();
  final apparence = ValueNotifier(await preferenceApparence.lire());
  apparence.addListener(() => preferenceApparence.ecrire(apparence.value));

  // La langue aussi, dès le premier écran ; celle du compte la suit.
  final langue = await LangueChoisie.ouvrir(
    memoire: MemoireLanguePreferences(),
    compte: LangueDuCompteSupabase(TablBackend.client),
  );

  // Sans réseau, une erreur le dit (« Aucune connexion internet »).
  reseauAbsent = TablBackend.reseau.sansReseau;

  runApp(
    TablApp(
      // Le seul endroit où l'app se branche sur Supabase : les écrans ne
      // connaissent que les interfaces (voir [ServicesTabl]).
      services: ServicesSupabase(
        TablBackend.client,
        envois: TablBackend.envois,
        annuaire: annuaire,
        reseau: TablBackend.reseau,
      ),
      apparence: apparence,
      langue: langue,
      monProfil: MonProfil(),
      versLaCarte: VersLaCarte(),
    ),
  );
}

class TablApp extends StatelessWidget {
  const TablApp({
    super.key,
    required this.services,
    this.apparence,
    this.langue,
    this.accueil,
    this.monProfil,
    this.versLaCarte,
  });

  /// Ma tête touchée n'importe où : mon onglet Profil ([MonProfil]).
  final MonProfil? monProfil;

  /// Une carte demandée n'importe où : l'onglet Carte ([VersLaCarte]).
  final VersLaCarte? versLaCarte;

  /// Les services de l'app, posés au-dessus de tous les écrans
  /// ([FournisseurServices]).
  final ServicesTabl services;

  /// Clair, sombre ou comme le téléphone (voir [TablApparence]) ; `null` :
  /// comme le téléphone.
  final ValueNotifier<Apparence>? apparence;

  /// La langue choisie dans les Réglages (voir [TablLangue]) ; `null` :
  /// celle du téléphone.
  final LangueChoisie? langue;

  /// Le premier écran ; `null` : le démarrage (présentation, connexion ou
  /// accueil). La démo remplie y pose le sien : elle reste la même app
  /// (le réglage Apparence, la barre d'état…), pas une copie.
  final Widget? accueil;

  @override
  Widget build(BuildContext context) {
    final etatOnboarding = EtatOnboardingPreferences();
    final reglage = apparence;

    MaterialApp application(Apparence choix, Locale langue) => MaterialApp(
      title: 'Tabl',
      debugShowCheckedModeBanner: false,
      // La langue choisie, ou celle du téléphone si Tabl la parle
      // (lib/l10n, voir [SelonLaLangue]), jusque dans ce que Flutter écrit
      // lui-même (Copier, Coller, les sélecteurs, ce que lit VoiceOver).
      locale: langue,
      supportedLocales: Traductions.supportedLocales,
      localizationsDelegates: Traductions.localizationsDelegates,
      // Le jour, la charte (`TablCharte`) ; la nuit, la même teinte sur
      // fond de nuit. Le réglage Apparence choisit (voir `TablTheme.mode`).
      theme: TablTheme.charte(),
      darkTheme: TablTheme.nuit(),
      themeMode: TablTheme.mode(choix),
      builder: (context, ecran) {
        // L'heure et la batterie suivent la charte, sauf sur un écran qui
        // dit le contraire (une couverture, la caméra, la nuit). Sans
        // cette valeur par défaut, un écran garderait celle du précédent
        // (blanc sur papier en revenant d'un profil). Par-dessus tout,
        // l'écran de mise à jour quand la version est trop ancienne.
        final corps = AnnotatedRegion<SystemUiOverlayStyle>(
          value: TablCouleurs.of(context).barreEtat,
          child: GardeVersion(child: ecran ?? const SizedBox()),
        );
        if (reglage == null) return corps;
        // Le thème qui change depuis l'interrupteur des Réglages se
        // répand en cercle sur tout l'écran.
        return TablApparence(
          reglage: reglage,
          child: TablBasculeApparence(child: corps),
        );
      },
      home: accueil ?? EcranDemarrage(etatOnboarding: etatOnboarding),
    );

    return FournisseurServices(
      services: services,
      monProfil: monProfil,
      versLaCarte: versLaCarte,
      // Changer de langue : un voile et « Bon appétit » dans la nouvelle,
      // le temps que l'app reparte dessous.
      child: TablVoileLangue(
        child: SelonLaLangue(
          reglage: langue,
          builder: (langue) => reglage == null
              ? application(Apparence.automatique, langue)
              // Le thème suit le réglage Apparence : un changement ne rebâtit
              // que le MaterialApp (le navigateur et ses écrans gardent leur
              // état), et les couleurs fondent d'un thème à l'autre.
              : ValueListenableBuilder<Apparence>(
                  valueListenable: reglage,
                  builder: (context, choix, _) => application(choix, langue),
                ),
        ),
      ),
    );
  }
}

/// Choisit l'écran initial : le parcours de présentation s'il n'a jamais
/// été vu (FR-001, FR-008), sinon directement l'accueil connecté si une
/// session valide a été restaurée au démarrage, sinon l'écran de
/// connexion.
class EcranDemarrage extends StatefulWidget {
  const EcranDemarrage({super.key, required this.etatOnboarding});

  final EtatOnboarding etatOnboarding;

  @override
  State<EcranDemarrage> createState() => _EcranDemarrageState();
}

class _EcranDemarrageState extends State<EcranDemarrage> {
  // Calculé une seule fois, à la création de l'état : si ce widget était
  // reconstruit pour une autre raison (l'app n'a aujourd'hui rien qui le
  // déclenche, mais rien ne l'empêche demain), un nouvel appel à
  // `_etat()` dans `build` relancerait la vérification de session — et
  // au passage un éventuel `signOut` — à chaque reconstruction.
  late final Future<(bool, Utilisateur?)> _futurEtat = _etat();

  /// (parcours déjà vu, utilisateur déjà connecté ou non).
  Future<(bool, Utilisateur?)> _etat() async {
    final auth = FournisseurServices.of(context).auth;
    final dejaVu = await widget.etatOnboarding.aDejaVuOnboarding();
    if (!dejaVu) return (false, null);
    final utilisateur = await auth.utilisateurConnecte();
    return (true, utilisateur);
  }

  @override
  Widget build(BuildContext context) {
    final etatOnboarding = widget.etatOnboarding;

    return FutureBuilder<(bool, Utilisateur?)>(
      future: _futurEtat,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: SizedBox.shrink());
        }

        // Une erreur inattendue au démarrage ne doit jamais se traduire
        // par un écran bloqué en silence : on retombe sur la connexion.
        if (snapshot.hasError) return const EcranConnexion();

        final (dejaVu, utilisateur) = snapshot.data!;
        if (!dejaVu) {
          return EcranOnboarding(etatOnboarding: etatOnboarding);
        }
        if (utilisateur != null) {
          return EcranPrincipal(utilisateur: utilisateur);
        }
        return const EcranConnexion();
      },
    );
  }
}
