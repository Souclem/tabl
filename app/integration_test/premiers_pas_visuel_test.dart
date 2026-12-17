// Les vrais écrans de l'app, remplis de fausses valeurs, pour les aperçus
// des premiers pas (maquette « Tabl · Premiers pas ») : un Fil plein, des
// personnes à suivre, un profil rempli, la carte des abonnements, la
// Constellation, la création d'un moment et ce qu'en voient les abonnés.
// Services simulés : rien n'est lu ni écrit dans la vraie base.
//
//   (cd <dossier des photos> && python3 -m http.server 8799)
//   flutter test integration_test/premiers_pas_visuel_test.dart \
//     -d <simulateur de test> --dart-define-from-file=.env \
//     --dart-define=DOSSIER_CAPTURES=<dossier du Mac>
//
// Les photos viennent de http://127.0.0.1:8799/ (plat/plat_022.jpg…,
// mini/portrait_017.jpg… : le cache de scripts/.cache_photos). À chaque
// « CAPTURE:nom », le Mac prend l'écran ; « CAPTURE:/chemin.png » est une
// image déjà écrite par l'app (le Fil en entier, plus haut que l'écran).
// Jamais sur le simulateur où l'on se sert de l'app : le test la
// réinstalle, sa session et ses brouillons partent.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/config_mapbox.dart';
import 'package:app/ecrans/ecran_import_souvenirs.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/ecrans/parcours_creation.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show MapboxOptions;

import '../test/services/services_simules.dart';

const _serveur = 'http://127.0.0.1:8799';
const _dossierDemande = String.fromEnvironment('DOSSIER_CAPTURES');
String get _dossier =>
    _dossierDemande.isEmpty ? Directory.systemTemp.path : _dossierDemande;

String _plat(int n) =>
    '$_serveur/plat/plat_${n.toString().padLeft(3, '0')}.jpg';
String _visage(int n) =>
    '$_serveur/mini/portrait_${n.toString().padLeft(3, '0')}.jpg';

/// Les personnes des exemples, et leur photo.
final _gens = {
  'Julie': _visage(17),
  'Tom': _visage(47),
  'Hugo': _visage(51),
  'Inès': _visage(75),
  'Léo': _visage(95),
  'Sarah': _visage(112),
  'Emma': _visage(154),
  'Maxime': _visage(93),
};

const _moi = Utilisateur(
  id: 'moi',
  email: 'moi@exemple.com',
  pseudo: 'camille',
  photoUrl: '$_serveur/mini/portrait_072.jpg',
);

class _FauxAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

// ---------------------------------------------------------------- Le Fil

SouvenirFeed _publication(
  String id,
  String qui,
  String ou,
  String ville,
  int photo, {
  required String legende,
  required Emotion emotion,
  required int rang,
  required Map<String, int> reactions,
  int commentaires = 0,
  (String, String)? dernier,
  List<String> presents = const [],
  Map<String, int> notes = const {},
  List<String> categories = const ['Restaurant'],
  int ilYa = 1,
  bool estAMoi = false,
  bool estSouvenir = false,
}) => SouvenirFeed(
  id: id,
  auteurId: '$qui-id',
  auteurPseudo: qui,
  auteurPhotoUrl: _gens[qui] ?? _moi.photoUrl,
  photoUrl: _plat(photo),
  legende: legende,
  restaurantNom: ou,
  ville: ville,
  categories: categories,
  restaurantId: 'r-$ou',
  moment: 'soir',
  dateVisite: DateTime.now().subtract(Duration(days: ilYa)),
  emotion: emotion,
  rangVisite: rang,
  notes: notes,
  nombreReactions: reactions.values.fold(0, (a, b) => a + b),
  reactionsParEmoji: reactions,
  nombreCommentaires: commentaires,
  estAMoi: estAMoi,
  estSouvenir: estSouvenir,
  derniersCommentaires: [
    if (dernier != null)
      Commentaire(
        id: 'c-$id',
        texte: dernier.$2,
        creeLe: DateTime.now(),
        auteurPseudo: dernier.$1,
        estLeMien: false,
      ),
  ],
  presents: [
    for (final p in presents)
      PersonnePresente(id: '$p-id', pseudo: p, photoUrl: _gens[p]),
  ],
);

final _filPlein = [
  _publication(
    'racines',
    'Julie',
    'Racines',
    'Liège',
    22,
    legende: 'Les pâtes fraîches du midi, toujours aussi bonnes.',
    emotion: Emotion.coupDeCoeur,
    rang: 2,
    reactions: const {'😋': 4, '😍': 3, '🔥': 2},
    commentaires: 3,
    dernier: ('Tom', 'On y retourne jeudi ?'),
    presents: const ['Tom'],
    notes: const {'cuisine': 5, 'service': 4, 'ambiance': 5, 'prix': 4},
    categories: const ['Italian Restaurant'],
  ),
  _publication(
    'kumo',
    'Hugo',
    'Kumo',
    'Liège',
    134,
    legende: 'Omakase au comptoir, douze temps.',
    emotion: Emotion.inoubliable,
    rang: 1,
    reactions: const {'🤤': 6, '😍': 5, '👏': 3},
    commentaires: 5,
    dernier: ('Inès', 'Je réserve pour samedi !'),
    notes: const {'cuisine': 5, 'service': 5, 'ambiance': 4, 'prix': 3},
    categories: const ['Japanese Restaurant'],
    ilYa: 2,
  ),
  _publication(
    'forno',
    'Inès',
    'Forno Rosso',
    'Liège',
    120,
    legende: 'La meilleure margherita de la ville.',
    emotion: Emotion.coupDeCoeur,
    rang: 4,
    reactions: const {'🔥': 4, '😋': 3},
    commentaires: 2,
    dernier: ('Léo', 'Validé.'),
    presents: const ['Léo', 'Sarah'],
    categories: const ['Pizza Place'],
    ilYa: 3,
  ),
  _publication(
    'comptoir',
    'Tom',
    'Le Comptoir',
    'Liège',
    28,
    legende: 'Le tartare, encore.',
    emotion: Emotion.satisfait,
    rang: 3,
    reactions: const {'😋': 3, '👏': 1},
    commentaires: 1,
    dernier: ('Julie', 'Le meilleur de Liège'),
    categories: const ['Bistro'],
    ilYa: 4,
  ),
  _publication(
    'bibo',
    'Léo',
    'Bibo',
    'Liège',
    15,
    legende: 'Le meilleur cappuccino du quartier.',
    emotion: Emotion.satisfait,
    rang: 6,
    reactions: const {'😍': 2, '😋': 1},
    categories: const ['Café'],
    ilYa: 5,
  ),
];

class _Fil extends SouvenirServiceSimule {
  const _Fil(this.publications);

  final List<SouvenirFeed> publications;

  @override
  Future<List<SouvenirFeed>> feed() async => publications;
}

// ---------------------------------------------------------------- Personnes

class _Suggestions extends AbonnementServiceSimule {
  const _Suggestions();

  @override
  Future<List<SuggestionAmi>> suggestions() async => [
    SuggestionAmi(
      profil: ProfilPublic(
        id: 'Julie-id',
        pseudo: 'julie.m',
        statut: StatutAbonnement.aucun,
        photoUrl: _gens['Julie'],
        meSuit: true,
      ),
    ),
    SuggestionAmi(
      profil: ProfilPublic(
        id: 'Hugo-id',
        pseudo: 'hugo',
        statut: StatutAbonnement.aucun,
        photoUrl: _gens['Hugo'],
      ),
      momentsCommuns: 2,
    ),
    SuggestionAmi(
      profil: ProfilPublic(
        id: 'Ines-id',
        pseudo: 'ines.b',
        statut: StatutAbonnement.aucun,
        photoUrl: _gens['Inès'],
      ),
      amisCommuns: 2,
      nomsAmisCommuns: const ['julie.m', 'hugo'],
    ),
    SuggestionAmi(
      profil: ProfilPublic(
        id: 'Tom-id',
        pseudo: 'tom',
        statut: StatutAbonnement.aucun,
        photoUrl: _gens['Tom'],
      ),
      amisCommuns: 1,
      nomsAmisCommuns: const ['julie.m'],
    ),
  ];

  @override
  Future<StatutAbonnement> suivre(String suiviId) async =>
      StatutAbonnement.abonne;
}

// ---------------------------------------------------------------- Profil

/// (restaurant, ville, catégorie, latitude, longitude, visites, photo)
const _mesRestaurants = [
  ('Racines', 'Liège', 'Italian Restaurant', 50.6420, 5.5735, 6, 22),
  ('Le Comptoir', 'Liège', 'Bistro', 50.6395, 5.5690, 5, 28),
  ('Kumo', 'Liège', 'Japanese Restaurant', 50.6448, 5.5762, 4, 134),
  ('Forno Rosso', 'Liège', 'Pizza Place', 50.6371, 5.5752, 4, 120),
  ('Bibo', 'Liège', 'Café', 50.6386, 5.5791, 3, 15),
  ('Bel Canto', 'Bruxelles', 'Italian Restaurant', 50.8467, 4.3525, 3, 57),
  ('Noordzee', 'Bruxelles', 'Seafood Restaurant', 50.8489, 4.3477, 2, 26),
  ('Le Petit Bouillon', 'Paris', 'French Restaurant', 48.8722, 2.3430, 2, 70),
  ('Da Enzo', 'Rome', 'Italian Restaurant', 41.8885, 12.4699, 2, 55),
  ('Bar Cañete', 'Barcelone', 'Tapas Restaurant', 41.3809, 2.1716, 1, 37),
  ('Café Américain', 'Amsterdam', 'Café', 52.3640, 4.8830, 1, 101),
  ('Àrda', 'Namur', 'Bistro', 50.4669, 4.8675, 1, 89),
];

final _mesVisites = [
  for (final (i, (nom, ville, cat, lat, lon, visites, _))
      in _mesRestaurants.indexed)
    for (var v = 0; v < visites; v++)
      VisiteProfil(
        restaurantId: 'r-$nom',
        nom: nom,
        ville: ville,
        categories: [cat],
        latitude: lat,
        longitude: lon,
        dateVisite: DateTime(2026, 11 - (i + v) % 11, 20 - v),
      ),
];

final _mesMoments = [
  for (final (i, n) in [
    22,
    134,
    28,
    120,
    55,
    15,
    57,
    70,
    37,
    26,
    101,
    89,
    0,
    61,
    133,
  ].indexed)
    _publication(
      'mien-$i',
      'camille',
      _mesRestaurants[i % _mesRestaurants.length].$1,
      _mesRestaurants[i % _mesRestaurants.length].$2,
      n,
      legende: 'Très bon.',
      emotion: Emotion.coupDeCoeur,
      rang: 1,
      reactions: const {'😍': 2},
      estAMoi: true,
      ilYa: 3 + i * 9,
    ),
];

class _MesSouvenirs extends SouvenirServiceSimule {
  const _MesSouvenirs();

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async =>
      auteurId == 'moi' ? _mesMoments : const [];

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async =>
      auteurId == 'moi' ? _mesVisites : const [];
}

var _style = StyleCouverture.parDefaut;

class _MonCompte extends AbonnementServiceSimule {
  const _MonCompte();

  @override
  Future<CompteursProfil> compteurs(String profilId) async =>
      (moments: _mesVisites.length, abonnes: 86, abonnements: 112);

  @override
  Future<StyleCouverture> styleCouverture(String profilId) async => _style;
}

// ---------------------------------------------------------------- Carte

LieuCarte _lieu(
  String nom,
  double lat,
  double lon, {
  required int amis,
  required List<String> visages,
  String ville = 'Liège',
  String categorie = 'Restaurant',
  List<String> ressentis = const ['😍'],
  bool moi = false,
  int mesVisites = 0,
}) => LieuCarte(
  restaurantId: 'r-$nom',
  nom: nom,
  ville: ville,
  latitude: lat,
  longitude: lon,
  categories: [categorie],
  amis: amis,
  visites: amis + 1,
  coupsDeCoeur: amis,
  amiPseudo: visages.isEmpty ? null : visages.first,
  derniereVisite: DateTime.now().subtract(const Duration(days: 3)),
  ressentis: ressentis,
  visages: [for (final v in visages) (pseudo: v, photoUrl: _gens[v])],
  visiteParMoi: moi,
  mesVisites: mesVisites,
  maPremiereVisite: moi ? DateTime(2024, 3) : null,
  maDerniereVisite: moi ? DateTime(2026, 9) : null,
);

final _lieuxAbonnements = [
  _lieu(
    'Racines',
    50.6420,
    5.5735,
    amis: 3,
    visages: ['Julie', 'Tom', 'Hugo'],
    categorie: 'Italian Restaurant',
    ressentis: ['😍', '😋', '😍'],
  ),
  _lieu(
    'Kumo',
    50.6448,
    5.5762,
    amis: 2,
    visages: ['Hugo', 'Inès'],
    categorie: 'Japanese Restaurant',
    ressentis: ['🤩', '😍'],
  ),
  _lieu(
    'Forno Rosso',
    50.6371,
    5.5752,
    amis: 4,
    visages: ['Inès', 'Léo', 'Sarah'],
    categorie: 'Pizza Place',
  ),
  _lieu(
    'Le Comptoir',
    50.6395,
    5.5690,
    amis: 2,
    visages: ['Tom', 'Julie'],
    categorie: 'Bistro',
  ),
  _lieu(
    'Bibo',
    50.6386,
    5.5791,
    amis: 1,
    visages: ['Léo'],
    categorie: 'Café',
    ressentis: ['🙂'],
  ),
  _lieu(
    'Tuttara',
    50.6431,
    5.5665,
    amis: 1,
    visages: ['Emma'],
    categorie: 'Italian Restaurant',
  ),
  _lieu(
    'Café Lequet',
    50.6456,
    5.5744,
    amis: 2,
    visages: ['Maxime', 'Tom'],
    categorie: 'Bistro',
  ),
  _lieu(
    'Le Carré',
    50.6409,
    5.5703,
    amis: 1,
    visages: ['Sarah'],
    categorie: 'French Restaurant',
  ),
  _lieu(
    'Àlto',
    50.6352,
    5.5712,
    amis: 1,
    visages: ['Julie'],
    categorie: 'Wine Bar',
  ),
];

final _mesLieux = [
  for (final (nom, ville, cat, lat, lon, visites, _) in _mesRestaurants)
    _lieu(
      nom,
      lat,
      lon,
      amis: 0,
      visages: const [],
      ville: ville,
      categorie: cat,
      moi: true,
      mesVisites: visites,
    ),
  _lieu(
    'Le Coupe Gorge',
    50.6412,
    5.5770,
    amis: 0,
    visages: const [],
    moi: true,
    mesVisites: 2,
  ),
  _lieu(
    'Café Lomi',
    50.6440,
    5.5700,
    amis: 0,
    visages: const [],
    moi: true,
    mesVisites: 3,
  ),
  _lieu(
    'Lobito de Mar',
    50.6362,
    5.5780,
    amis: 0,
    visages: const [],
    moi: true,
    mesVisites: 1,
  ),
  _lieu(
    'Mokka',
    50.6400,
    5.5650,
    amis: 0,
    visages: const [],
    moi: true,
    mesVisites: 2,
  ),
  _lieu(
    'Osteria Bella',
    45.4642,
    9.1900,
    amis: 0,
    visages: const [],
    ville: 'Milan',
    moi: true,
    mesVisites: 1,
  ),
  _lieu(
    'Noma',
    55.6833,
    12.6100,
    amis: 0,
    visages: const [],
    ville: 'Copenhague',
    moi: true,
    mesVisites: 1,
  ),
];

/// La liste de l'Explorer, aux données de sa maquette (variante 40a).
final _lieuxMaquette = [
  LieuCarte(
    restaurantId: 'r-tetard',
    nom: 'Le Têtard',
    ville: 'Liège',
    quartier: 'Le Carré',
    latitude: 50.6409,
    longitude: 5.5712,
    categories: const ['Bistro'],
    amis: 12,
    visites: 15,
    derniereVisite: DateTime.now(),
    ressentis: const ['🤩', '🤩', '😍', '🤩', '😍'],
    datesRessentis: [for (var i = 0; i < 5; i++) DateTime.now()],
    visages: [
      for (final p in const ['Julie', 'Tom', 'Hugo', 'Inès'])
        (pseudo: p, photoUrl: _gens[p]),
    ],
  ),
  ..._lieuxAbonnements,
  LieuCarte(
    restaurantId: 'r-etendu',
    nom: 'La Très Longue Table des Récollets',
    ville: 'Liège',
    latitude: 50.6415,
    longitude: 5.5725,
    etendus: 3,
  ),
];

class _CarteMaquette extends _Carte {
  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) async => mode == ModeExplorer.cercle ? _lieuxMaquette : const [];

  @override
  Future<String> idRestaurant(LieuCarte lieu) async => lieu.restaurantId!;

  @override
  Future<void> basculerEnvie(
    String restaurantId, {
    required bool envie,
  }) async {}
}

class _Carte implements CarteService {
  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) async => switch (mode) {
    ModeExplorer.cercle => _lieuxAbonnements,
    ModeExplorer.envies => const [],
    _ => _mesLieux,
  };

  @override
  Future<List<LieuCarte>> lieuxReseauEtendu(
    ZoneCarte zone, {
    List<String>? categories,
    int limite = nombreMaxLieuxCarte,
  }) async => const [];

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async => {};

  @override
  Future<LieuCarte?> lieuDuRestaurant(String restaurantId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _PositionLiege implements PositionService {
  @override
  Future<Coordonnees?> positionActuelle() async =>
      (latitude: 50.6400, longitude: 5.5730);
}

// ---------------------------------------------------------------- Création

/// La caméra du simulateur ne voit rien : son viseur montre un plat.
class _CameraAuRestaurant extends FausseCamera {
  _CameraAuRestaurant({required super.octetsPhoto, required super.maintenant});

  @override
  Widget apercu() =>
      SizedBox.expand(child: Image.network(_plat(0), fit: BoxFit.cover));
}

const _comptoir = LieuRestaurant(
  fsqPlaceId: 'fsq-comptoir',
  nom: 'Le Comptoir',
  ville: 'Liège',
  latitude: 50.6395,
  longitude: 5.5690,
);

class _SouvenirsCreation implements SouvenirService {
  @override
  Future<void> retirerMonNomDuLieu(String restaurantId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _AbonnementsCreation implements AbonnementService {
  @override
  ProfilVisite? profilDejaVu(String id) => null;

  @override
  Future<bool> monProfilEstPrive() async => false;
  @override
  Future<Set<String>> mesAbonnesIds() async => {};
  @override
  Future<List<ProfilPublic>> mesRelations() async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _RechercheLieu implements RechercheLieuService {
  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async => [_comptoir];
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Envois implements EnvoiPublications {
  _Envois(this.brouillons);
  @override
  final BrouillonsLocaux brouillons;
  @override
  Future<ResultatEnvoi> envoyer(
    String brouillonId, {
    void Function(int envoyees, int total)? surProgression,
  }) async {
    await Future<void>.delayed(const Duration(seconds: 30));
    return const ResultatEnvoi(StatutEnvoi.publie);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

// ---------------------------------------------------------------- Visites

final _mesRepasDAvant = [
  for (final (i, n) in [22, 134, 28, 120, 55, 15, 57, 70, 37].indexed)
    _publication(
      'avant-$i',
      'camille',
      _mesRestaurants[i % _mesRestaurants.length].$1,
      _mesRestaurants[i % _mesRestaurants.length].$2,
      n,
      legende: '',
      emotion: Emotion.coupDeCoeur,
      rang: 1,
      reactions: const {},
      estAMoi: true,
      estSouvenir: true,
      ilYa: 60 + i * 40,
    ),
];

/// Un compte neuf : rien, puis ses repas d'avant ([rempli]).
class _CompteNeuf extends SouvenirServiceSimule {
  _CompteNeuf();

  bool rempli = false;

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async =>
      rempli ? _mesRepasDAvant : const [];

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async =>
      rempli ? _mesVisites : const [];

  @override
  Future<Set<String>> empreintesImportees() async => const {};
}

class _SansAbonnements extends AbonnementServiceSimule {
  const _SansAbonnements();

  @override
  Future<CompteursProfil> compteurs(String profilId) async =>
      (moments: 0, abonnes: 0, abonnements: 0);
}

/// Rien chez ses abonnements ; les siennes, une fois [compte] rempli.
class _CarteNeuve extends _Carte {
  _CarteNeuve(this.compte);

  final _CompteNeuf compte;

  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) async => switch (mode) {
    ModeExplorer.mesAdresses ||
    ModeExplorer.maCarte when compte.rempli => _mesLieux,
    _ => const [],
  };
}

/// Le titre de la bulle ouverte, pour le journal.
String _bulle(WidgetTester tester) {
  final bulles = tester.widgetList<TablBulleGuide>(find.byType(TablBulleGuide));
  return bulles.isEmpty
      ? 'AUCUNE BULLE'
      : '${bulles.first.etiquette} | ${bulles.first.titre}';
}

Future<void> _visite(
  WidgetTester tester,
  String nom, {
  bool simulateur = false,
}) async {
  await _attendre(tester, 1);
  debugPrint('PAS $nom : ${_bulle(tester)}');
  await _capture(tester, nom, simulateur: simulateur);
}

Future<void> _continuer(WidgetTester tester) async {
  for (final libelle in ['Suivant', 'Compris']) {
    final bouton = find.text(libelle);
    if (bouton.evaluate().isEmpty) continue;
    await tester.tap(bouton.first);
    return _attendre(tester, 1);
  }
  debugPrint('PAS DE BOUTON pour continuer');
}

// ---------------------------------------------------------------- Outils

Widget _app(
  ServicesSimules services, {
  Key? cle,
  ThemeMode theme = ThemeMode.light,
}) => RepaintBoundary(
  key: _ecran,
  child: FournisseurServices(
    key: cle,
    services: services,
    child: MaterialApp(
      theme: TablTheme.charte(),
      darkTheme: TablTheme.nuit(),
      themeMode: theme,
      debugShowCheckedModeBanner: false,
      home: EcranPrincipal(
        utilisateur: _moi,
        ouvrirParcours: (_, _) async => null,
      ),
    ),
  ),
);

/// Laisse le temps aux photos, aux polices et aux animations.
Future<void> _attendre(WidgetTester tester, double secondes) async {
  final fin = DateTime.now().add(
    Duration(milliseconds: (secondes * 1000).round()),
  );
  while (DateTime.now().isBefore(fin)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// L'écran entier, que l'app écrit elle-même : la demande de position
/// d'iOS, ouverte par-dessus au lancement, n'y figure pas.
final _ecran = GlobalKey();

/// Une image de l'écran. [simulateur] : le Mac prend l'écran (la carte
/// Mapbox n'est pas dessinée par Flutter) ; on lui laisse 2,5 s.
Future<void> _capture(
  WidgetTester tester,
  String nom, {
  bool simulateur = false,
}) async {
  await _attendre(tester, 1.2);
  if (simulateur) {
    debugPrint('CAPTURE:$nom');
    await _attendre(tester, 2.5);
  } else {
    await _image(tester, _ecran, nom, pixelRatio: 3);
  }
}

/// L'app écrit elle-même l'image de [cle] (même plus haute que l'écran).
Future<void> _image(
  WidgetTester tester,
  GlobalKey cle,
  String nom, {
  double pixelRatio = 2,
}) async {
  final limite =
      cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final chemin = await tester.runAsync(() async {
    final image = await limite.toImage(pixelRatio: pixelRatio);
    final octets = await image.toByteData(format: ui.ImageByteFormat.png);
    final fichier = File('$_dossier/$nom.png');
    await fichier.writeAsBytes(octets!.buffer.asUint8List());
    return fichier.path;
  });
  debugPrint('CAPTURE:$chemin');
}

Future<void> _glisser(
  WidgetTester tester,
  Offset de,
  Offset deplacement,
) async {
  final g = await tester.startGesture(de);
  const n = 30;
  for (var i = 0; i < n; i++) {
    await g.moveBy(deplacement / n.toDouble());
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
}

Future<void> _pincer(
  WidgetTester tester,
  Offset centre, {
  required bool rapprocher,
}) async {
  const pas = 40;
  final ecart = rapprocher ? 140.0 : 30.0;
  final a = await tester.startGesture(centre - Offset(ecart, 0), pointer: 11);
  final b = await tester.startGesture(centre + Offset(ecart, 0), pointer: 12);
  final d = (rapprocher ? -110.0 : 110.0) / pas;
  for (var i = 0; i < pas; i++) {
    await a.moveBy(Offset(-d, 0));
    await b.moveBy(Offset(d, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await a.up();
  await b.up();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<Uint8List> _octets(String url) async {
  final client = HttpClient();
  final reponse = await (await client.getUrl(Uri.parse(url))).close();
  final octets = await reponse.fold<List<int>>([], (a, b) => a..addAll(b));
  client.close();
  return Uint8List.fromList(octets);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Comme main.dart : sans jeton, la carte n'a pas de fond.
  MapboxOptions.setAccessToken(ConfigMapbox.token);

  testWidgets('le Fil plein, ses gestes, et le Fil en entier', (tester) async {
    final services = ServicesSimules(
      auth: _FauxAuthService(),
      souvenirs: _Fil(_filPlein),
    );
    await tester.pumpWidget(_app(services));
    await _attendre(tester, 4);
    await _capture(tester, 'fil_1_haut');

    await tester.tap(find.byType(TablSceauRessenti).first);
    await _capture(tester, 'fil_2_notes');
    await tester.tap(find.byType(TablSceauRessenti).first);
    await _attendre(tester, 0.8);

    await tester.tap(find.byType(TablReactionsPublication).first);
    await _capture(tester, 'fil_3_choix');
    await tester.tap(find.bySemanticsLabel('Réagir avec 😍'));
    await _capture(tester, 'fil_4_reaction');

    await tester.tap(find.byTooltip('Enregistrer').first);
    await _attendre(tester, 0.3);
    await _capture(tester, 'fil_5_signet');
    await _attendre(tester, 3);

    // Le Fil en entier, d'un seul tenant, pour le faire défiler.
    await tester.binding.setSurfaceSize(const Size(402, 3000));
    await tester.pumpWidget(
      _app(
        ServicesSimules(auth: _FauxAuthService(), souvenirs: _Fil(_filPlein)),
        cle: const ValueKey('long'),
      ),
    );
    await _attendre(tester, 5);
    await _image(tester, _ecran, 'fil_long');
    await tester.binding.setSurfaceSize(null);
    await tester.pumpWidget(const SizedBox());
    await _attendre(tester, 1);
  });

  testWidgets('des personnes à suivre, puis leurs repas', (tester) async {
    await tester.pumpWidget(
      _app(
        ServicesSimules(
          auth: _FauxAuthService(),
          abonnements: const _Suggestions(),
        ),
      ),
    );
    await _attendre(tester, 4);
    await _capture(tester, 'pers_1_suggestions');

    final suivre = find.text('Suivre');
    if (suivre.evaluate().isNotEmpty) {
      await tester.tap(suivre.first);
      await _attendre(tester, 1);
      await _capture(tester, 'pers_2_suivi');
      final encore = find.text('Suivre');
      if (encore.evaluate().isNotEmpty) {
        await tester.tap(encore.first);
        await _capture(tester, 'pers_3_suivi');
      }
    } else {
      debugPrint('PAS DE BOUTON « Suivre »');
    }
  });

  testWidgets('mon profil rempli', (tester) async {
    for (final (nom, style) in [
      ('ivoire', StyleCouverture.parDefaut),
      ('noire', StyleCouverture.ardoiseNoire),
      ('bleu', StyleCouverture.afficheBleuNuit),
    ]) {
      _style = style;
      await tester.pumpWidget(
        _app(
          ServicesSimules(
            auth: _FauxAuthService(),
            souvenirs: const _MesSouvenirs(),
            abonnements: const _MonCompte(),
            tables: TableServiceSimule(),
            listes: const ListeServiceSimule(),
          ),
          cle: ValueKey(nom),
        ),
      );
      await _attendre(tester, 2);
      await tester.tap(find.bySemanticsLabel('Profil').last);
      await _attendre(tester, 7);
      await _capture(tester, 'pro_${nom}_1');
      if (nom != 'ivoire') continue;

      // Les pages de la couverture.
      final pages = find.byType(PageView);
      if (pages.evaluate().isNotEmpty) {
        for (var p = 2; p <= 4; p++) {
          await _glisser(
            tester,
            tester.getCenter(pages.first),
            const Offset(-260, 0),
          );
          await _attendre(tester, 1);
          await _capture(tester, 'pro_ivoire_$p');
        }
      }
      // L'album.
      await _glisser(tester, const Offset(200, 600), const Offset(0, -420));
      await _attendre(tester, 6);
      await _capture(tester, 'pro_ivoire_album');
    }
  });

  testWidgets('la barre de navigation', (tester) async {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      final n = theme == ThemeMode.light ? 'jour' : 'nuit';
      await tester.pumpWidget(
        _app(
          ServicesSimules(
            auth: _FauxAuthService(),
            souvenirs: _Fil(_filPlein),
            carte: _CarteMaquette(),
            position: _PositionLiege(),
          ),
          cle: ValueKey('barre-$n'),
          theme: theme,
        ),
      );
      await _attendre(tester, 4);
      await _capture(tester, 'barre_${n}_1_fil', simulateur: true);
      final plus = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Publier un moment')),
      );
      await _attendre(tester, 0.6);
      await _capture(tester, 'barre_${n}_2_appui', simulateur: true);
      await plus.cancel();
      await _glisser(tester, const Offset(200, 600), const Offset(0, -260));
      await _attendre(tester, 1.5);
      await _capture(tester, 'barre_${n}_3_tassee', simulateur: true);
      for (final (i, onglet) in ['Tables', 'Explorer', 'Profil'].indexed) {
        await tester.tap(find.bySemanticsLabel(onglet).last);
        await _attendre(tester, i == 1 ? 8 : 3);
        await _capture(tester, 'barre_${n}_${4 + i}', simulateur: true);
      }
    }
  });

  testWidgets('la liste et ses trois crans', (tester) async {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      final n = theme == ThemeMode.light ? 'jour' : 'nuit';
      await tester.pumpWidget(
        _app(
          ServicesSimules(
            auth: _FauxAuthService(),
            souvenirs: _Fil(_filPlein),
            carte: _CarteMaquette(),
            position: _PositionLiege(),
          ),
          cle: ValueKey('crans-$n'),
          theme: theme,
        ),
      );
      await _attendre(tester, 2);
      await tester.tap(find.bySemanticsLabel('Explorer').last);
      await _attendre(tester, 9);
      await _capture(tester, 'cran_${n}_1_repliee', simulateur: true);
      await tester.tap(find.bySemanticsLabel('Agrandir la liste'));
      await _attendre(tester, 1.5);
      await _capture(tester, 'cran_${n}_2_entrouverte', simulateur: true);
      await tester.tap(find.bySemanticsLabel('Garder pour plus tard').first);
      await _attendre(tester, 1);
      await _capture(tester, 'cran_${n}_3_gardee', simulateur: true);
      await tester.tap(find.bySemanticsLabel('Agrandir la liste'));
      await _attendre(tester, 1.5);
      await _capture(tester, 'cran_${n}_4_ouverte', simulateur: true);
      // Vers le bas, à mi-chemin, puis repliée.
      await tester.tap(find.bySemanticsLabel('Rabaisser la liste'));
      await _attendre(tester, 1.5);
      await tester.fling(
        find.bySemanticsLabel('Agrandir la liste'),
        const Offset(0, 160),
        1200,
      );
      await _attendre(tester, 0.2);
      await _capture(tester, 'cran_${n}_5_rabaissee', simulateur: true);
    }
  });

  testWidgets('une tuile passe en avant', (tester) async {
    await tester.pumpWidget(
      _app(
        ServicesSimules(
          auth: _FauxAuthService(),
          souvenirs: _Fil(_filPlein),
          carte: _CarteMaquette(),
          position: _PositionLiege(),
        ),
        cle: const ValueKey('passage'),
        theme: ThemeMode.light,
      ),
    );
    await _attendre(tester, 2);
    await tester.tap(find.bySemanticsLabel('Explorer').last);
    await _attendre(tester, 9);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.bySemanticsLabel('Agrandir la liste'));
      await _attendre(tester, 1.5);
    }
    // Au ralenti, image par image.
    timeDilation = 10;
    await tester.tap(find.byType(TablTuileLieu).at(3));
    for (var i = 0; i < 7; i++) {
      await _attendre(tester, i < 4 ? 0.35 : 1);
      await _image(tester, _ecran, 'passage_$i', pixelRatio: 1.5);
    }
    timeDilation = 1;
    await _attendre(tester, 2);
    await _image(tester, _ecran, 'passage_fin', pixelRatio: 1.5);
  });

  testWidgets('la carte des abonnements, puis la Constellation', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ServicesSimules(
          auth: _FauxAuthService(),
          souvenirs: _Fil(_filPlein),
          carte: _Carte(),
          position: _PositionLiege(),
        ),
      ),
    );
    await _attendre(tester, 2);
    await tester.tap(find.bySemanticsLabel('Explorer').last);
    await _attendre(tester, 9);
    await _capture(tester, 'exp_1_carte', simulateur: true);

    // La liste se lève ; l'adresse suivante, d'un glissement de côté.
    await tester.tap(find.bySemanticsLabel('Agrandir la liste'));
    await _attendre(tester, 1.5);
    final taille = tester.view.physicalSize / tester.view.devicePixelRatio;
    await _glisser(
      tester,
      Offset(taille.width * .8, taille.height - 230),
      Offset(-taille.width * .6, 0),
    );
    await _attendre(tester, 2);
    await _capture(tester, 'exp_2_suivante', simulateur: true);

    // La liste, vers le haut.
    await _glisser(
      tester,
      Offset(taille.width / 2, taille.height - 300),
      const Offset(0, -380),
    );
    await _attendre(tester, 2);
    await _capture(tester, 'exp_3_liste', simulateur: true);
    await _glisser(tester, Offset(taille.width / 2, 300), const Offset(0, 420));
    await _attendre(tester, 2);

    await tester.tap(find.bySemanticsLabel('Constellation').last);
    await _attendre(tester, 5);
    await _capture(tester, 'ciel_1_entree', simulateur: true);
    final centre = tester.getCenter(find.byType(TablCielConstellation));
    await _pincer(tester, centre, rapprocher: false);
    await _attendre(tester, 4);
    await _capture(tester, 'ciel_2_pres', simulateur: true);
    // De loin : les villes, puis les pays.
    for (var i = 0; i < 5; i++) {
      await _pincer(tester, centre, rapprocher: true);
      await _attendre(tester, 1.5);
    }
    await _attendre(tester, 8);
    await _capture(tester, 'ciel_3_loin', simulateur: true);
  });

  testWidgets('créer un moment', (tester) async {
    final racine = Directory.systemTemp.createTempSync('premiers_pas');
    final maintenant = DateTime.now();
    final brouillons = BrouillonsLocaux(racine, maintenant: () => maintenant);
    final photo = await tester.runAsync(() => _octets(_plat(0)));
    final camera = _CameraAuRestaurant(
      octetsPhoto: photo!,
      maintenant: () => maintenant,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: _ecran,
        child: MaterialApp(
          theme: TablTheme.charte(),
          debugShowCheckedModeBanner: false,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => ParcoursCreation.ouvrir(
                    context,
                    souvenirService: _SouvenirsCreation(),
                    abonnementService: _AbonnementsCreation(),
                    camera: camera,
                    envois: _Envois(brouillons),
                    rechercheLieuService: _RechercheLieu(),
                    positionService: _PositionLiege(),
                    maintenant: () => maintenant,
                  ),
                  child: const Text('Ouvrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await _attendre(tester, 4);
    await _capture(tester, 'cam_1_viseur');
    await tester.tap(find.byType(DeclencheurCamera));
    await _attendre(tester, 2);
    await _capture(tester, 'cam_2_photo');
    await tester.tap(find.text('😍'));
    await _attendre(tester, 1);
    await _capture(tester, 'cam_3_ressenti');
  });

  testWidgets('les visites : un compte neuf, de A à Z', (tester) async {
    final compte = _CompteNeuf();
    final services = ServicesSimules(
      auth: _FauxAuthService(),
      souvenirs: compte,
      abonnements: const _SansAbonnements(),
      tables: TableServiceSimule(),
      carte: _CarteNeuve(compte),
      position: _PositionLiege(),
      rechercheLieu: _RechercheLieu(),
      premiersPas: PremiersPas(MemoirePremiersPasSimulee()),
    );
    await tester.pumpWidget(_app(services, cle: const ValueKey('visites')));
    await _attendre(tester, 3);
    await _visite(tester, 'vis_01_fil_apercu');
    await _continuer(tester);
    await _visite(tester, 'vis_02_fil_barre');
    await _continuer(tester);
    await _visite(tester, 'vis_03_relais_profil');
    await tester.tap(find.bySemanticsLabel('Profil').last, warnIfMissed: false);
    await _attendre(tester, 3);
    await _visite(tester, 'vis_04_objectif');
    await _continuer(tester);
    await _visite(tester, 'vis_05_importer');
    await tester.tap(
      find.text('+ Ajouter ma première adresse'),
      warnIfMissed: false,
    );
    await _attendre(tester, 2);
    await _visite(tester, 'vis_06_import');
    await _continuer(tester);
    await _capture(tester, 'vis_06b_import_sans_bulle');
    compte.rempli = true;
    Navigator.of(tester.element(find.byType(EcranImportSouvenirs))).pop(3);
    await _attendre(tester, 1);
    await _capture(tester, 'vis_07_palier');
    await _attendre(tester, 3);
    await _visite(tester, 'vis_07b_couverture');
    await _continuer(tester);
    await _visite(tester, 'vis_08_ciel');
    await tester.tap(find.byTooltip('Ma carte').last, warnIfMissed: false);
    await _attendre(tester, 8);
    await _visite(tester, 'vis_09_constellation', simulateur: true);
    await _continuer(tester);
    await tester.tap(find.byType(TablBoutonConstellation).last);
    await _attendre(tester, 5);
    await _visite(tester, 'vis_10_retour', simulateur: true);
    await tester.tap(find.bySemanticsLabel('Profil').last, warnIfMissed: false);
    await _attendre(tester, 2);
    await _visite(tester, 'vis_11_personnes');
    await tester.tap(
      find.textContaining('abonnements').first,
      warnIfMissed: false,
    );
    await _attendre(tester, 2);
    await _capture(tester, 'vis_12_liste');
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await _attendre(tester, 2);
    await _visite(tester, 'vis_13_relais_explorer');
    await tester.tap(
      find.bySemanticsLabel('Explorer').last,
      warnIfMissed: false,
    );
    await _attendre(tester, 4);
    await _visite(tester, 'vis_14_vues', simulateur: true);
    await _continuer(tester);
    await _visite(tester, 'vis_15_repas', simulateur: true);
    await tester.tap(find.text('Compris'));
    await _attendre(tester, 0.6);
    await _image(tester, _ecran, 'vis_16_fin');
    debugPrint('PAS fin : ${_bulle(tester)}');
  });

  testWidgets('les visites : un Fil déjà plein', (tester) async {
    final premiersPas = PremiersPas(
      MemoirePremiersPasSimulee({
        'moi': {'fil-barre', 'fil-apercu', 'ecran:fil'},
      }),
    );
    await tester.pumpWidget(
      _app(
        ServicesSimules(
          auth: _FauxAuthService(),
          souvenirs: _Fil(_filPlein),
          premiersPas: premiersPas,
        ),
        cle: const ValueKey('visites-plein'),
      ),
    );
    await _attendre(tester, 4);
    await _visite(tester, 'vis_20_ressenti');
    await tester.tap(find.byType(TablSceauRessenti).first, warnIfMissed: false);
    await _attendre(tester, 1);
    await _visite(tester, 'vis_21_reagir');
    await _continuer(tester);
    await _visite(tester, 'vis_22_signet');
    await _continuer(tester);
    debugPrint('PAS fin : ${_bulle(tester)}');
  });

  testWidgets('les visites : un Explorer plein', (tester) async {
    await tester.pumpWidget(
      _app(
        ServicesSimules(
          auth: _FauxAuthService(),
          souvenirs: _Fil(_filPlein),
          carte: _Carte(),
          position: _PositionLiege(),
          premiersPas: PremiersPas(
            MemoirePremiersPasSimulee({
              'moi': {
                'ecran:fil',
                'ecran:profil',
                'fil-barre',
                'fil-apercu',
                'fil-ressenti',
                'fil-reagir',
                'fil-signet',
              },
            }),
          ),
        ),
        cle: const ValueKey('visites-explorer'),
      ),
    );
    await _attendre(tester, 3);
    await tester.tap(find.bySemanticsLabel('Explorer').last);
    await _attendre(tester, 8);
    for (final nom in ['vues', 'adresse', 'filtres', 'suite']) {
      await _visite(tester, 'vis_30_$nom', simulateur: true);
      await _continuer(tester);
    }
    debugPrint('PAS fin : ${_bulle(tester)}');
  });

  testWidgets('les visites : la caméra', (tester) async {
    final racine = Directory.systemTemp.createTempSync('premiers_pas');
    final maintenant = DateTime.now();
    final brouillons = BrouillonsLocaux(racine, maintenant: () => maintenant);
    final photo = await tester.runAsync(() => _octets(_plat(0)));
    final camera = _CameraAuRestaurant(
      octetsPhoto: photo!,
      maintenant: () => maintenant,
    );
    final premiersPas = PremiersPas(MemoirePremiersPasSimulee());
    await premiersPas.demarrer('moi');
    await tester.pumpWidget(
      RepaintBoundary(
        key: _ecran,
        child: FournisseurServices(
          services: ServicesSimules(premiersPas: premiersPas),
          child: MaterialApp(
            theme: TablTheme.charte(),
            debugShowCheckedModeBanner: false,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => ParcoursCreation.ouvrir(
                      context,
                      souvenirService: _SouvenirsCreation(),
                      abonnementService: _AbonnementsCreation(),
                      camera: camera,
                      envois: _Envois(brouillons),
                      rechercheLieuService: _RechercheLieu(),
                      positionService: _PositionLiege(),
                      maintenant: () => maintenant,
                    ),
                    child: const Text('Ouvrir'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await _attendre(tester, 4);
    for (final nom in ['photo', 'emojis', 'lieu']) {
      await _visite(tester, 'vis_40_$nom');
      await _continuer(tester);
    }
    debugPrint('PAS fin : ${_bulle(tester)}');
    await tester.tap(find.byType(DeclencheurCamera));
    await _attendre(tester, 2);
    for (final nom in ['rail', 'audience', 'publier']) {
      await _visite(tester, 'vis_41_$nom');
      await _continuer(tester);
    }
    debugPrint('PAS fin : ${_bulle(tester)}');
  });

  testWidgets('mon moment, chez mes abonnés', (tester) async {
    for (final (nom, reactions, commentaires) in [
      ('0', const <String, int>{}, 0),
      ('1', const {'😋': 1}, 0),
      ('2', const {'😋': 2, '😍': 1}, 1),
      ('3', const {'😋': 3, '😍': 2, '🔥': 1}, 2),
    ]) {
      await tester.pumpWidget(
        _app(
          ServicesSimules(
            auth: _FauxAuthService(),
            souvenirs: _Fil([
              _publication(
                'moi-comptoir',
                'camille',
                'Le Comptoir',
                'Liège',
                0,
                legende: 'Le tartare, comme toujours.',
                emotion: Emotion.coupDeCoeur,
                rang: 1,
                reactions: reactions,
                commentaires: commentaires,
                dernier: commentaires == 0
                    ? null
                    : ('julie.m', 'J’y vais vendredi !'),
                ilYa: 0,
              ),
              ..._filPlein,
            ]),
          ),
          cle: ValueKey(nom),
        ),
      );
      await _attendre(tester, 3);
      await _capture(tester, 'mom_$nom');
    }
  });
}
