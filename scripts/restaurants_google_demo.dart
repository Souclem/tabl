// Les restaurants de Google des données de démonstration du monde Google
// (scripts/donnees_demo_google.py), rangés par le code même de l'app :
// `ApiGooglePlaces` (ville, catégories, adresse) et
// `normaliserPourRecherche`, comme un restaurant choisi dans l'app.
//
// Lancé par donnees_demo_google.py, depuis app/ (il a besoin de Flutter) :
//   GOOGLE_PLACES_CLE=… SORTIE=/chemin/restaurants.json \
//     flutter test --no-pub ../scripts/restaurants_google_demo.dart
// Sans rien payer : GOOGLE_PLACES_CLE=essai et
// GOOGLE_PLACES_URL=http://127.0.0.1:8798/v1, avec
// scripts/faux_google_places.py.
//
// Chaque zone coûte un appel à Google (« Nearby Search », les plus
// fréquentés d'abord) : ZONES en tout, ~1 500 restaurants. Seul
// l'identifiant de Google reste ensuite dans la base (`lieux_google`) ;
// le fichier de sortie est effacé par le script Python.
import 'dart:convert';
import 'dart:io';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Une grille de [lignes] × [colonnes] zones sur [sud]…[est].
typedef Grille = ({
  double sud,
  double ouest,
  double nord,
  double est,
  int lignes,
  int colonnes,
});

/// Les mêmes régions que scripts/donnees_demo.py.
const grilles = <String, Grille>{
  'liege': (sud: 50.58, ouest: 5.48, nord: 50.70, est: 5.66, lignes: 6, colonnes: 6),
  'bruxelles': (sud: 50.79, ouest: 4.28, nord: 50.91, est: 4.46, lignes: 5, colonnes: 5),
};

/// Le reste de la Belgique : le centre de quelques villes.
const villes = <(double, double)>[
  (50.4669, 4.8675), // Namur
  (51.0543, 3.7174), // Gand
  (51.2194, 4.4025), // Anvers
  (50.4108, 4.4446), // Charleroi
  (50.4542, 3.9567), // Mons
  (50.8798, 4.7005), // Louvain
  (51.2093, 3.2247), // Bruges
  (50.9307, 5.3325), // Hasselt
  (50.6326, 5.8045), // Verviers
  (50.5170, 5.2410), // Huy
  (50.2266, 5.3446), // Marche-en-Famenne
  (51.0259, 4.4777), // Malines
  (50.7155, 4.6100), // Wavre
  (50.3539, 5.4565), // Durbuy
  (50.4920, 5.8660), // Spa
];

void main() {
  test('les restaurants de Google pour la démonstration', () async {
    final cle = Platform.environment['GOOGLE_PLACES_CLE'] ?? '';
    final sortie = Platform.environment['SORTIE'] ?? '';
    if (cle.isEmpty || sortie.isEmpty) {
      fail('GOOGLE_PLACES_CLE et SORTIE sont nécessaires.');
    }
    // GOOGLE_PLACES_URL : le faux Google (scripts/faux_google_places.py),
    // pour essayer sans rien payer.
    final api = ApiGooglePlaces(
      cle,
      adresse: Platform.environment['GOOGLE_PLACES_URL'],
    );
    final zones = <(String, ZoneCarte)>[
      for (final MapEntry(key: region, value: g) in grilles.entries)
        for (var i = 0; i < g.lignes; i++)
          for (var j = 0; j < g.colonnes; j++)
            (
              region,
              ZoneCarte(
                sud: g.sud + (g.nord - g.sud) * i / g.lignes,
                nord: g.sud + (g.nord - g.sud) * (i + 1) / g.lignes,
                ouest: g.ouest + (g.est - g.ouest) * j / g.colonnes,
                est: g.ouest + (g.est - g.ouest) * (j + 1) / g.colonnes,
              ),
            ),
      for (final (lat, lng) in villes)
        (
          'belgique',
          ZoneCarte(
            sud: lat - 0.012,
            nord: lat + 0.012,
            ouest: lng - 0.018,
            est: lng + 0.018,
          ),
        ),
    ];

    final trouves = <String, Map<String, Object?>>{};
    var appels = 0;
    for (final (region, zone) in zones) {
      appels++;
      final List<LieuRestaurant> lieux;
      try {
        lieux = await api.lieuxDansZone(zone);
      } catch (e) {
        stderr.writeln('zone $appels : $e');
        continue;
      }
      for (final l in lieux) {
        final id = l.annuaire?.id;
        final (lat, lng) = (l.latitude, l.longitude);
        if (id == null || lat == null || lng == null) continue;
        if (l.categories.isEmpty || l.ville.trim().isEmpty) continue;
        trouves[id] ??= {
          'place_id': id,
          'nom': l.nom.trim(),
          'ville': l.ville.trim(),
          'adresse': l.adresse,
          'latitude': lat,
          'longitude': lng,
          'categories': l.categories,
          'nom_recherche': normaliserPourRecherche(l.nom.trim()),
          'region': region,
        };
      }
      stdout.writeln('zone $appels/${zones.length} : ${trouves.length} restaurants');
    }
    File(sortie).writeAsStringSync(jsonEncode(trouves.values.toList()));
    stdout.writeln('$appels appels à Google, ${trouves.length} restaurants.');
  }, timeout: const Timeout(Duration(minutes: 15)));
}
