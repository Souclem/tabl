// La vraie app, remplie d'une grosse fausse base tirée au sort (toujours la
// même), à essayer à la main : 160 restaurants de Liège, du très fréquenté
// (48 000 personnes dans l'app) à celui où un seul proche est allé, 80
// abonnements, leurs moments, ce que chacun a coché. Rien n'est lu ni écrit
// dans la vraie base ; publier ne fait rien.
//
//   (cd scripts/.cache_photos && python3 -m http.server 8799)
//   flutter run -t integration_test/demo_remplie.dart \
//     -d <simulateur de test> --dart-define-from-file=.env
//
// Avec --dart-define=DEBUT=true : l'app à son lancement, trois abonnements
// et une poignée d'adresses.
//
// Ce n'est pas un test. Jamais sur le simulateur où l'on se sert de l'app :
// même identifiant, elle la remplacerait.
import 'dart:math';

import 'package:app/config_mapbox.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/main.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show MapboxOptions;

import '../test/services/services_simules.dart';

const _serveur = 'http://127.0.0.1:8799';
const _debut = bool.fromEnvironment('DEBUT');

/// Les numéros de `plat_000.jpg` et `portrait_000.jpg`, du cache des photos
/// de démo (`scripts/.cache_photos`).
final _plats =
    ('0 1 7 9 13 14 15 16 17 18 21 22 23 24 26 28 29 30 31 32 33 36 37 '
            '38 39 42 43 45 46 47 48 49 50 52 53 55 57 61 62 64 65 66 68 69 70 '
            '72 73 74 75 76 77 79 81 82 83 85 86 87 88 89 90 91 92 93 94 96 97 '
            '98 100 101 102 103 104 105 107 108 111 112 114 115 116 117 118 119 '
            '120 122 123 124 125 126 127 128 129 130 133 134 135 136 137 138 '
            '140 142 144 145 148 149')
        .split(' ');
final _portraits =
    ('1 4 6 7 9 13 17 25 28 30 38 39 40 42 45 46 47 48 51 55 60 61 62 63 '
            '64 66 68 69 72 75 79 80 86 87 93 95 98 102 103 104 105 106 107 109 '
            '111 112 113 114 115 116 117 122 124 127 130 131 132 133 135 136 '
            '141 144 146 150 152 153 154 156 159 164 172 175 176 179 186 188 '
            '189 191 193 194 197 199 200 206')
        .split(' ');

String _plat(int i) =>
    '$_serveur/plat/plat_${_plats[i % _plats.length].padLeft(3, '0')}.jpg';
String _portrait(int i) =>
    '$_serveur/mini/portrait_'
    '${_portraits[i % _portraits.length].padLeft(3, '0')}.jpg';

const _moi = Utilisateur(
  id: 'moi',
  email: 'moi@exemple.com',
  pseudo: 'camille',
  photoUrl: null,
);

/// Comme un aller-retour vers Supabase : on voit les notes attendre, puis
/// monter.
Future<T> _reseau<T>(T valeur, [int ms = 350]) =>
    Future.delayed(Duration(milliseconds: ms), () => valeur);

// ------------------------------------------------------------- La fausse base

const _prenoms = [
  'Julie',
  'Tom',
  'Hugo',
  'Inès',
  'Léo',
  'Sarah',
  'Emma',
  'Maxime',
  'Nour',
  'Victor',
  'Basile',
  'Mathieu',
  'Thomas',
  'Lina',
  'Sofia',
  'Arthur',
  'Zoé',
  'Adam',
  'Chloé',
  'Noah',
  'Manon',
  'Louis',
  'Alice',
  'Jules',
  'Eva',
  'Robin',
  'Clara',
  'Simon',
  'Anna',
  'Samuel',
  'Lucie',
  'Elias',
  'Marie',
  'Antoine',
  'Romane',
  'Gabriel',
  'Nina',
  'Martin',
  'Elise',
  'Yanis',
];

const _debuts = [
  'Le Comptoir',
  'La Table',
  'L\'Atelier',
  'Le Bistrot',
  'La Maison',
  'Le Jardin',
  'La Cantine',
  'La Brasserie',
  'L\'Auberge',
  'Le Café',
];
const _fins = [
  'des Récollets',
  'Lucienne',
  'du Perron',
  'Mosane',
  'des Guillemins',
  'Sauvage',
  'd\'Outremeuse',
  'Paulette',
  'du Marché',
  'Nonna',
  'des Quais',
  'Saint-Paul',
  'du Carré',
  'Miro',
  'Coronmeuse',
  'Florimond',
];
const _cuisines = [
  'Bistro',
  'Italian Restaurant',
  'Japanese Restaurant',
  'French Restaurant',
  'Belgian Restaurant',
  'Pizza Place',
  'Café',
  'Wine Bar',
  'Thai Restaurant',
  'Lebanese Restaurant',
  'Vegan and Vegetarian Restaurant',
  'Ramen Restaurant',
  'Mexican Restaurant',
  'Korean Restaurant',
  'Seafood Restaurant',
];
const _quartiers = [
  'Le Carré',
  'Outremeuse',
  'Guillemins',
  'Saint-Léonard',
  'Cathédrale',
  'Longdoz',
];
const _rues = [
  'Rue Sœurs-de-Hasque',
  'Rue du Pot d\'Or',
  'En Neuvice',
  'Rue Saint-Gilles',
  'Boulevard de la Sauvenière',
  'Rue Puits-en-Sock',
  'Quai de la Batte',
];
const _platsNotes = [
  'Côte de porc',
  'Dessert au sarrasin',
  'Ris de veau',
  'Asperges',
  'Boulets',
  'Tartare',
  'Tiramisu',
  'Ramen tonkotsu',
  'Vins nature',
  'Pizza bianca',
  'Burrata',
  'Parking',
  'Frites',
  'Café gourmand',
  'Mezze',
  'Croquettes',
];
const _legendes = [
  'Le midi, en terrasse, parfait.',
  'On y retourne dès que possible.',
  'Un peu bruyant mais très bon.',
  'La meilleure assiette du mois.',
  'Service adorable.',
  '',
];

class _Personne {
  _Personne(this.n)
    : pseudo = n < _prenoms.length
          ? _prenoms[n]
          : '${_prenoms[n % _prenoms.length]}.${'abcdefgh'[n ~/ 40]}';

  final int n;
  final String pseudo;
  String get id => 'p$n';
  String get photo => _portrait(n);
}

class _Resto {
  _Resto({
    required this.n,
    required this.nom,
    required this.categorie,
    required this.quartier,
    required this.adresse,
    required this.lat,
    required this.lon,
  });

  final int n;
  final String nom;
  final String categorie;
  final String quartier;
  final String adresse;
  final double lat;
  final double lon;
  String get id => 'r$n';

  /// Les moments de mes abonnements et les miens, du plus récent au plus
  /// ancien.
  final List<SouvenirFeed> moments = [];

  /// Combien de personnes de toute l'app y sont allées n fois (moi et mes
  /// abonnements compris).
  final Map<int, int> foule = {};
  ComptesInfos infos = const ComptesInfos();
  ReponseInfos? maReponse;
  bool envie = false;
  int etendus = 0;
}

final _gens = [for (var i = 0; i < (_debut ? 3 : 80); i++) _Personne(i)];
final _restos = _remplir();

/// Du plus fréquenté au moins fréquenté : (combien de restaurants, de
/// visites de mon réseau, de personnes dans l'app).
const _tailles = _debut ? _taillesDebut : _taillesPleines;

/// Le lancement : 4 visites, 2, 1, moi seul (0 visite et personne), le
/// réseau étendu.
const _taillesDebut = [(1, 4, 6), (1, 2, 2), (2, 1, 1), (2, 0, 0), (2, 0, 3)];

const _taillesPleines = [
  (2, 140, 48000),
  (6, 60, 12000),
  (22, 25, 2500),
  (40, 10, 400),
  (40, 4, 60),
  (30, 1, 3),
  // Moi seul, une fois.
  (6, 0, 0),
  // Aucun de mes abonnements : le réseau étendu.
  (20, 0, 30),
];

List<_Resto> _remplir() {
  final h = Random(39);
  final aujourdhui = DateTime.now();
  final noms = [
    for (final d in _debuts)
      for (final f in _fins)
        if ('$d $f' != 'Le Comptoir des Récollets') '$d $f',
    for (final d in ['Chez', 'Casa', 'Bar'])
      for (final f in ['Lucienne', 'Paulette', 'Nonna', 'Miro', 'Florimond'])
        '$d $f',
  ]..shuffle(h);
  final restos = <_Resto>[];
  for (final (combien, visites, foule) in _tailles) {
    for (var k = 0; k < combien; k++) {
      final n = restos.length;
      final r = _Resto(
        n: n,
        nom: n == 0 ? 'Le Comptoir des Récollets' : noms[n],
        categorie: _cuisines[h.nextInt(_cuisines.length)],
        quartier: _quartiers[h.nextInt(_quartiers.length)],
        adresse: '${_rues[h.nextInt(_rues.length)]} ${1 + h.nextInt(120)}',
        // Serrés au centre, plus rares autour.
        lat: 50.6405 + (h.nextDouble() - h.nextDouble()) * 0.018,
        lon: 5.5725 + (h.nextDouble() - h.nextDouble()) * 0.024,
      );
      r.envie = h.nextInt(9) == 0;
      if (visites == 0 && foule > 0) r.etendus = 1 + h.nextInt(6);
      _visiter(r, visites, h, aujourdhui);
      _remplirLaFoule(r, foule, h);
      _cocher(r, foule, h);
      restos.add(r);
    }
  }
  return restos;
}

/// Les visites de mon réseau, quelques habitués en font la plupart ; les
/// miennes, une fois sur trois.
void _visiter(_Resto r, int visites, Random h, DateTime aujourdhui) {
  if (r.etendus > 0) return;
  final bande = [..._gens]..shuffle(h);
  final niveau = h.nextDouble();
  SouvenirFeed moment(int i, _Personne? qui) {
    final jours = (h.nextDouble() * h.nextDouble() * 900).round();
    final note = (2.4 + niveau * 2.2 + h.nextDouble() * 1.4).floor().clamp(
      1,
      5,
    );
    // Qui était là : sans tirer au sort, pour garder la même démo. De
    // temps en temps moi (l'onglet des tags de mon profil), ou un autre
    // abonnement (celui de son profil).
    final autre = _gens[(r.n * 7 + i) % _gens.length];
    final presents = [
      if (qui != null && (r.n * 31 + i) % 5 == 0)
        PersonnePresente(
          id: _moi.id,
          pseudo: _moi.pseudo,
          photoUrl: _portrait(72),
          estMoi: true,
        ),
      if ((r.n * 17 + i) % 4 == 0 && autre != qui)
        PersonnePresente(
          id: autre.id,
          pseudo: autre.pseudo,
          photoUrl: autre.photo,
        ),
    ];
    return SouvenirFeed(
      id: '${r.id}-$i',
      presents: presents,
      auteurId: qui?.id ?? _moi.id,
      auteurPseudo: qui?.pseudo ?? _moi.pseudo,
      auteurPhotoUrl: qui?.photo ?? _portrait(72),
      estAMoi: qui == null,
      photoUrl: h.nextInt(6) == 0 ? null : _plat(h.nextInt(900)),
      legende: _legendes[h.nextInt(_legendes.length)],
      restaurantId: r.id,
      restaurantNom: r.nom,
      ville: 'Liège',
      categories: [r.categorie],
      moment: h.nextBool() ? 'midi' : 'soir',
      dateVisite: aujourdhui.subtract(Duration(days: jours)),
      emotion: Emotion.proposees[note - 1],
      nombreReactions: h.nextInt(12),
      nombreCommentaires: 0,
      notes: {
        for (final c in [
          'cuisine',
          'ambiance',
          'service',
          'lieu',
          'qualite_prix',
        ])
          if (h.nextInt(3) > 0) c: (note + h.nextInt(3) - 1).clamp(1, 5),
        if (h.nextInt(3) == 0)
          'plat:${_platsNotes[h.nextInt(_platsNotes.length)]}':
              (note + h.nextInt(3) - 1).clamp(1, 5),
      },
    );
  }

  for (var i = 0; i < visites; i++) {
    final rang =
        (h.nextDouble() * h.nextDouble() * min(visites, 55)).floor() %
        bande.length;
    r.moments.add(moment(i, bande[rang]));
  }
  if (h.nextInt(3) == 0 || r.n == 0 || visites == 0) {
    final fois = 1 + h.nextInt(max(1, visites ~/ 12 + 1));
    for (var i = 0; i < fois; i++) {
      r.moments.add(moment(1000 + i, null));
    }
  }
  r.moments.sort((a, b) => b.dateVisite.compareTo(a.dateVisite));
}

/// Toute l'app : beaucoup n'y vont qu'une fois, très peu souvent.
void _remplirLaFoule(_Resto r, int personnes, Random h) {
  var reste = personnes;
  for (var fois = 1; reste > 0 && fois < 40; fois++) {
    final ici = fois == 39
        ? reste
        : max(1, (reste * (fois == 1 ? .62 : .5)).round());
    r.foule[fois] = min(ici, reste);
    reste -= ici;
  }
  for (final fois in _fois(r).values) {
    r.foule.update(fois, (n) => n + 1, ifAbsent: () => 1);
  }
}

/// Mes abonnements et moi : combien de fois chacun.
Map<String, int> _fois(_Resto r) {
  final fois = <String, int>{};
  for (final m in r.moments) {
    fois.update(m.auteurId!, (n) => n + 1, ifAbsent: () => 1);
  }
  return fois;
}

/// Un sur douze répond. Ce qui est vrai est coché par un tiers à peu près ;
/// ce qui est faux, par quelques-uns qui se trompent (3 %).
void _cocher(_Resto r, int personnes, Random h) {
  final repondent = personnes ~/ 12;
  if (repondent == 0) return;
  // Assez d'un tirage par case : au-delà de 400, on reporte la proportion.
  final tires = min(repondent, 400);
  final cases = <InfoRestaurant, CompteInfo>{};
  for (final info in InfoRestaurant.values) {
    final vrai = h.nextInt(3) == 0;
    var oui = 0, sur = 0;
    for (var i = 0; i < tires; i++) {
      if (h.nextInt(10) < 3) continue;
      sur++;
      if (h.nextDouble() < (vrai ? .2 + h.nextDouble() * .3 : .03)) oui++;
    }
    final facteur = repondent / tires;
    // Comme la base : rien en dessous de trois personnes.
    if (oui * facteur >= 3) {
      cases[info] = CompteInfo(
        oui: (oui * facteur).round(),
        sur: (sur * facteur).round(),
      );
    }
  }
  final milieu = 1 + h.nextInt(4);
  final prix = <int, int>{};
  for (var i = 0; i < repondent; i++) {
    final p = h.nextInt(4) > 0 ? milieu : 1 + h.nextInt(4);
    prix.update(p, (n) => n + 1, ifAbsent: () => 1);
  }
  r.infos = ComptesInfos(cases: cases, prix: repondent < 3 ? const {} : prix);
}

_Resto? _resto(String id) => _restos.where((r) => r.id == id).firstOrNull;

// ------------------------------------------------------------- Les services

class _Souvenirs extends SouvenirServiceSimule {
  const _Souvenirs();

  List<SouvenirFeed> get _tous =>
      [for (final r in _restos) ...r.moments]
        ..sort((a, b) => b.dateVisite.compareTo(a.dateVisite));

  // Comme la vraie app : les 50 derniers moments seulement.
  List<SouvenirFeed> _derniers(Iterable<SouvenirFeed> m) =>
      m.take(nombreMaxSouvenirsCharges).toList();

  @override
  Future<List<SouvenirFeed>> feed() => _reseau(_derniers(_tous));

  @override
  Future<SouvenirFeed?> souvenir(String souvenirId) async =>
      _tous.where((m) => m.id == souvenirId).firstOrNull;

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) =>
      _reseau(_derniers(_tous.where((m) => m.auteurId == auteurId)));

  @override
  Future<List<SouvenirFeed>> momentsOuTague(String profilId) => _reseau(
    _derniers(
      _tous.where(
        (m) =>
            m.auteurId != profilId && m.presents.any((p) => p.id == profilId),
      ),
    ),
  );

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) => _reseau([
    for (final r in _restos)
      for (final m in r.moments)
        if (m.auteurId == auteurId)
          VisiteProfil(
            restaurantId: r.id,
            nom: r.nom,
            ville: 'Liège',
            categories: [r.categorie],
            dateVisite: m.dateVisite,
            latitude: r.lat,
            longitude: r.lon,
          ),
  ]);

  @override
  Future<List<SouvenirFeed>> souvenirsDuRestaurant(String restaurantId) =>
      _reseau(_derniers(_resto(restaurantId)?.moments ?? const []));

  @override
  Future<List<SouvenirFeed>> visitesDuRestaurant(String restaurantId) =>
      _reseau(_resto(restaurantId)?.moments ?? const []);

  @override
  Future<void> basculerEnvie(
    String restaurantId, {
    required bool envie,
  }) async => _resto(restaurantId)?.envie = envie;
}

class _Abonnements extends AbonnementServiceSimule {
  const _Abonnements();

  ProfilPublic _public(_Personne p) => ProfilPublic(
    id: p.id,
    pseudo: p.pseudo,
    statut: StatutAbonnement.abonne,
    photoUrl: p.photo,
    meSuit: p.n.isEven,
  );

  @override
  Future<ProfilVisite> profil(String id) async {
    final p = _gens.where((p) => p.id == id).firstOrNull;
    return ProfilVisite(
      id: id,
      pseudo: p?.pseudo ?? _moi.pseudo,
      estPrive: false,
      statut: StatutAbonnement.abonne,
      photoUrl: p?.photo ?? _portrait(72),
    );
  }

  @override
  Future<CompteursProfil> compteurs(String profilId) async => (
    moments: [
      for (final r in _restos)
        for (final m in r.moments)
          if (m.auteurId == profilId) m,
    ].length,
    abonnes: 128,
    abonnements: _gens.length,
  );

  @override
  Future<List<ProfilPublic>> mesRelations() async => [
    for (final p in _gens) _public(p),
  ];

  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async => (
    abonnes: [
      for (final p in _gens)
        if (p.n.isEven) _public(p),
    ],
    abonnements: [for (final p in _gens) _public(p)],
  );

  @override
  Future<List<ProfilPublic>> rechercher(String requete) async => [
    for (final p in _gens)
      if (p.pseudo.toLowerCase().contains(requete.toLowerCase())) _public(p),
  ];
}

LieuCarte _lieu(_Resto r) {
  final deProches = [
    for (final m in r.moments)
      if (!m.estAMoi) m,
  ];
  final miens = [
    for (final m in r.moments)
      if (m.estAMoi) m,
  ];
  final fois = {..._fois(r)}..remove(_moi.id);
  final fideles = fois.keys.toList()
    ..sort((a, b) => fois[b]!.compareTo(fois[a]!));
  final qui = {for (final p in _gens) p.id: p};
  return LieuCarte(
    restaurantId: r.id,
    nom: r.nom,
    ville: 'Liège',
    quartier: r.quartier,
    adresse: r.adresse,
    latitude: r.lat,
    longitude: r.lon,
    categories: [r.categorie],
    amis: fois.length,
    visites: r.moments.length,
    coupsDeCoeur: deProches
        .where((m) => m.emotion == Emotion.coupDeCoeur)
        .length,
    visiteParMoi: miens.isNotEmpty,
    estEnvie: r.envie,
    amiPseudo: fideles.isEmpty ? null : qui[fideles.first]!.pseudo,
    amisQuiReviennent: fois.values.where((n) => n > 1).length,
    derniereVisite: deProches.firstOrNull?.dateVisite,
    ressentis: [for (final m in deProches) m.emotion!.emoji],
    datesRessentis: [for (final m in deProches) m.dateVisite],
    visages: [
      for (final id in fideles.take(4))
        (pseudo: qui[id]!.pseudo, photoUrl: qui[id]!.photo),
    ],
    mesVisites: miens.length,
    maPremiereVisite: miens.lastOrNull?.dateVisite,
    maDerniereVisite: miens.firstOrNull?.dateVisite,
    etendus: r.etendus,
  );
}

class _Carte extends CarteServiceSimule {
  const _Carte();

  bool _dans(ZoneCarte z, _Resto r) =>
      r.lat >= z.sud && r.lat <= z.nord && r.lon >= z.ouest && r.lon <= z.est;

  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) => _reseau(
    [
      for (final l in [
        for (final r in _restos)
          if (_dans(zone, r) &&
              (filtres.categories?.contains(r.categorie) ?? true))
            _lieu(r),
      ])
        if (switch (mode) {
          ModeExplorer.cercle => l.amis > 0,
          ModeExplorer.envies => l.estEnvie,
          _ => l.mesVisites > 0,
        })
          l,
    ].take(limite).toList(),
    250,
  );

  @override
  Future<List<LieuCarte>> lieuxReseauEtendu(
    ZoneCarte zone, {
    List<String>? categories,
    int limite = nombreMaxLieuxReseauEtendu,
  }) async => [
    for (final r in _restos)
      if (r.etendus > 0 && _dans(zone, r)) _lieu(r),
  ];

  @override
  Future<LieuCarte?> lieuDuRestaurant(String restaurantId) async =>
      switch (_resto(restaurantId)) {
        final r? => _lieu(r),
        null => null,
      };

  @override
  Future<String> idRestaurant(LieuCarte lieu) async => lieu.restaurantId!;

  @override
  Future<void> basculerEnvie(
    String restaurantId, {
    required bool envie,
  }) async => _resto(restaurantId)?.envie = envie;
}

/// Les mêmes règles que la base (`infos_du_restaurant`,
/// `classement_restaurant`), sur la foule tirée au sort.
class _Fiche extends FicheRestaurantServiceSimule {
  const _Fiche();

  @override
  Future<ComptesInfos> infos(String restaurantId) =>
      _reseau(_resto(restaurantId)?.infos ?? const ComptesInfos(), 450);

  @override
  Future<ReponseInfos?> maReponse(String restaurantId) =>
      _reseau(_resto(restaurantId)?.maReponse);

  @override
  Future<void> repondre(String restaurantId, ReponseInfos reponse) async {
    final r = _resto(restaurantId)!;
    final envoyee = reponse.aEnvoyer;
    final prix = envoyee.prix;
    if (r.maReponse == null) {
      r.infos = ComptesInfos(
        cases: {
          for (final info in {...r.infos.cases.keys, ...envoyee.montrees})
            info: CompteInfo(
              oui:
                  (r.infos.cases[info]?.oui ?? 0) +
                  (envoyee.vues.contains(info) ? 1 : 0),
              sur:
                  (r.infos.cases[info]?.sur ?? 0) +
                  (envoyee.montrees.contains(info) ? 1 : 0),
            ),
        },
        prix: prix == null
            ? r.infos.prix
            : {...r.infos.prix, prix: (r.infos.prix[prix] ?? 0) + 1},
      );
    }
    r.maReponse = ReponseInfos(
      prix: envoyee.prix,
      montrees: envoyee.montrees,
      vues: envoyee.vues,
      reponduLe: DateTime.now(),
    );
    await _reseau(null);
  }

  @override
  Future<List<PlaceRestaurant>> classement(String restaurantId) {
    final r = _resto(restaurantId);
    if (r == null) return _reseau(const []);
    int auMoins(int fois) => r.foule.entries
        .where((e) => e.key >= fois)
        .fold(0, (t, e) => t + e.value);
    return _reseau([
      for (final MapEntry(key: id, value: fois) in _fois(r).entries)
        PlaceRestaurant(
          personneId: id,
          moi: id == _moi.id,
          rang: auMoins(fois + 1) + 1,
          jusqua: auMoins(fois),
          total: auMoins(1),
        ),
    ], 500);
  }

  /// « Découvert par » : le plus ancien moment de mon réseau (jamais un
  /// souvenir) ; sans lui, quelqu'un de la foule, sans nom ; sinon
  /// personne.
  @override
  Future<Decouverte?> decouverte(String restaurantId) {
    final r = _resto(restaurantId);
    final premier = r?.moments
        .where((m) => !m.estSouvenir)
        .fold<SouvenirFeed?>(
          null,
          (p, m) => p == null || m.dateVisite.isBefore(p.dateVisite) ? m : p,
        );
    if (premier != null) {
      return _reseau(
        Decouverte(
          annee: premier.dateVisite.year,
          mois: premier.dateVisite.month,
          personneId: premier.auteurId,
          moi: premier.estAMoi,
          pseudo: premier.auteurPseudo,
          photoUrl: premier.auteurPhotoUrl,
        ),
        300,
      );
    }
    final foule = r?.foule.values.fold(0, (t, n) => t + n) ?? 0;
    return _reseau(foule > 0 ? Decouverte(annee: DateTime.now().year) : null);
  }

  /// Les mêmes chiffres que `restaurants_de_mes_abonnements` : les
  /// moments de mes abonnements (jamais les miens, jamais un souvenir).
  @override
  Future<List<ChiffresRestaurant>> restaurantsDeMesAbonnements() {
    return _reseau([
      for (final r in _restos)
        if ([
              for (final m in r.moments)
                if (!m.estAMoi && !m.estSouvenir) m,
            ]
            case final ms when ms.isNotEmpty)
          ChiffresRestaurant(
            restaurantId: r.id,
            venus: {for (final m in ms) m.auteurPseudo}.length,
            revenus: {
              for (final m in ms)
                if (ms.where((n) => n.auteurPseudo == m.auteurPseudo).length >=
                    2)
                  m.auteurPseudo,
            }.length,
            ressentis: [for (final m in ms) ?m.emotion?.emoji],
          ),
    ], 400);
  }
}

class _Position implements PositionService {
  const _Position();
  @override
  Future<Coordonnees?> positionActuelle() async =>
      (latitude: 50.6405, longitude: 5.5725);
}

class _Avis implements AvisService {
  const _Avis();
  @override
  Future<void> demander({
    required String restaurantId,
    required List<String> destinataireIds,
    required String message,
  }) async {}
  @override
  Future<void> repondre(
    String demandeId,
    ReponseAvis reponse, {
    String? mot,
  }) async {}
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MapboxOptions.setAccessToken(ConfigMapbox.token);
  runApp(
    // La vraie app (son réglage Apparence compris), sur des services
    // simulés et remplis.
    TablApp(
      apparence: ValueNotifier(Apparence.automatique),
      services: ServicesSimules(
        auth: const AuthServiceSimule(),
        souvenirs: const _Souvenirs(),
        abonnements: const _Abonnements(),
        tables: const TableServiceSimule(),
        carte: const _Carte(),
        avis: const _Avis(),
        ficheRestaurant: const _Fiche(),
        position: const _Position(),
        rechercheLieu: const RechercheLieuServiceSimule(),
        retour: RetourServiceSimule(),
        envois: EnvoiPublicationsSimule(),
      ),
      accueil: EcranPrincipal(
        utilisateur: _moi,
        // La création demande la caméra et les brouillons du téléphone,
        // que la démo n'a pas : elle le dit, au lieu de ne rien faire.
        ouvrirParcours: (context, _) async {
          afficherMessage(
            context,
            'Pas de nouveau moment dans la démo : essayez sur l\'app.',
          );
          return null;
        },
      ),
    ),
  );
}
