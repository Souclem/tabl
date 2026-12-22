// Vérification visuelle des listes refaites (2026-12-15) : l'onglet,
// « Épingler », un restaurant où l'on n'est jamais allé, une couverture
// prise dans le téléphone. Une image par étape, écrite par l'app.
// Services simulés : rien n'est lu ni écrit dans la vraie base.
//
//   (cd <dossier de photos p000.jpg…> && python3 -m http.server 8799)
//   flutter test integration_test/listes_visuel_test.dart \
//     -d <simulateur de test> --dart-define=DOSSIER_CAPTURES=<dossier du Mac>
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/ecrans/ecran_liste.dart';
import 'package:app/ecrans/onglet_listes.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/services/services_simules.dart';

const _serveur = 'http://127.0.0.1:8799';
const _dossierDemande = String.fromEnvironment('DOSSIER_CAPTURES');
String get _dossier =>
    _dossierDemande.isEmpty ? Directory.systemTemp.path : _dossierDemande;

String _photo(String n) => '$_serveur/$n.jpg';

RestaurantDeListe _r(
  String id,
  String nom,
  String ville,
  String cat, {
  double latitude = 50.63,
  double longitude = 5.57,
}) => RestaurantDeListe(
  restaurantId: id,
  nom: nom,
  ville: ville,
  categories: [cat],
  latitude: latitude,
  longitude: longitude,
);

final _pointChaud = _r('pc', 'point chaud - Jupille', 'Liège', 'Fast Food');
final _pita = _r('pita', 'Pita Santorini', 'Liège', 'Greek Restaurant');
final _odds = _r(
  'odds',
  'ODDS Sportsbar',
  'Herstal',
  'Burger Joint',
  latitude: 50.66,
  longitude: 5.62,
);
final _epi = _r('epi', 'L’Epi Doré', 'Liège', 'Bakery');
final _pym = _r(
  'pym',
  'PYM Kitchen',
  'Chessy',
  'Buffet',
  latitude: 48.87,
  longitude: 2.78,
);
final _casey = _r(
  'casey',
  'Casey’s Corner',
  'Chessy',
  'Fast Food',
  latitude: 48.87,
  longitude: 2.78,
);
final _peck = _r(
  'peck',
  'Peck 47',
  'Bruxelles',
  'Café',
  latitude: 50.85,
  longitude: 4.35,
);
final _ams = _r(
  'ams',
  'Foodhallen',
  'Amsterdam',
  'Food Court',
  latitude: 52.37,
  longitude: 4.87,
);

class _Service extends ListeServiceSimule {
  bool epinglee = false;
  List<RestaurantDeListe> miens = [_pointChaud, _pita];
  List<String> couverture = const [];

  ListeRestaurants get _resto2 => ListeRestaurants(
    id: 'l1',
    auteurId: 'moi',
    auteurPseudo: 'ClemLon',
    nom: 'Resto a 2',
    publique: false,
    estAMoi: true,
    couverture: couverture,
    restaurants: miens,
  );

  ListeRestaurants get _disney => ListeRestaurants(
    id: 'disney',
    auteurId: 'm_thans10',
    auteurPseudo: 'm_thans10',
    auteurPhotoUrl: _photo('p001'),
    nom: 'Disney',
    publique: true,
    enregistree: epinglee,
    restaurants: [_pym, _casey],
  );

  @override
  Future<List<ListeRestaurants>> listesDe(String auteurId) async => [
    if (auteurId == 'moi') _resto2,
  ];

  @override
  Future<List<ListeRestaurants>> listesEnregistrees() async => [
    if (epinglee) _disney,
  ];

  @override
  Future<List<ListeRestaurants>> listesDeMesAbonnements() async => [
    _disney,
    ListeRestaurants(
      id: 'brunchs',
      auteurId: 'sarah',
      auteurPseudo: 'sarah',
      auteurPhotoUrl: _photo('p015'),
      nom: 'Brunchs à Bruxelles',
      publique: true,
      restaurants: [_peck, _epi, _odds],
    ),
  ];

  @override
  Future<void> enregistrer(String listeId, {required bool enregistrer}) async =>
      epinglee = enregistrer;

  @override
  Future<List<RestaurantDeListe>> enregistrement() async => [_epi, _peck];

  @override
  Future<Map<String, AdresseDeListe>> adresses(
    String profilId,
    Iterable<String> restaurants,
  ) async => {
    'pc': AdresseDeListe(restaurantId: 'pc', photoUrl: _photo('p061')),
    'pita': AdresseDeListe(restaurantId: 'pita', photoUrl: _photo('p046')),
    'odds': AdresseDeListe(restaurantId: 'odds', photoUrl: _photo('p024')),
    'pym': AdresseDeListe(restaurantId: 'pym', photoUrl: _photo('p000')),
    'casey': AdresseDeListe(restaurantId: 'casey', photoUrl: _photo('p018')),
  };

  @override
  Future<void> modifier(ListeRestaurants liste) async =>
      miens = liste.restaurants;

  @override
  Future<List<PhotoDeListe>> mesPhotos(Iterable<String> restaurants) async => [
    for (final n in ['p061', 'p046', 'p022', 'p028', 'p037', 'p045', 'p057'])
      (chemin: n, url: _photo(n)),
  ];

  @override
  Future<PhotoDeListe> deposerCouverture(
    String listeId,
    Uint8List photo,
  ) async => (
    chemin: '${prefixeCouverture}moi/$listeId/telephone.jpg',
    url: _photo('p055'),
  );

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async => {
    for (final c in chemins)
      c: c.startsWith(prefixeCouverture) ? _photo('p055') : _photo(c),
  };

  @override
  Future<void> choisirCouverture(String listeId, List<String> chemins) async =>
      couverture = chemins;
}

/// L'annuaire : des restaurants où je ne suis jamais allé.
class _Annuaire extends RechercheLieuServiceSimule {
  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => const [
    LieuRestaurant(
      nom: 'Burger King Liège Guillemins',
      ville: 'Liège',
      categories: ['Fast Food Restaurant'],
    ),
    LieuRestaurant(
      nom: 'Burger Lab',
      ville: 'Liège',
      categories: ['Burger Joint'],
    ),
  ];
}

final _cle = GlobalKey();
var _etape = 0;

Future<void> _capture(WidgetTester tester, String nom) async {
  // Le temps que les photos arrivent du Mac.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.pumpAndSettle();
  final boite =
      _cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boite.toImage(pixelRatio: 2);
  final octets = await image.toByteData(format: ui.ImageByteFormat.png);
  final chemin =
      '$_dossier/listes_${(++_etape).toString().padLeft(2, '0')}_$nom.png';
  await File(chemin).writeAsBytes(octets!.buffer.asUint8List());
  debugPrint('CAPTURE:$chemin');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('les listes refaites', (tester) async {
    final service = _Service();
    final donnees = ListesDuProfil(
      service: service,
      profilId: 'moi',
      estMonProfil: true,
    );
    await donnees.charger();
    await donnees.visitesLues([
      for (final r in [
        _pointChaud,
        _pita,
        _odds,
        _epi,
        _pym,
        _casey,
        _peck,
        _ams,
      ])
        VisiteProfil(
          restaurantId: r.restaurantId,
          nom: r.nom,
          ville: r.ville,
          categories: r.categories,
          latitude: r.latitude,
          longitude: r.longitude,
          dateVisite: DateTime(2026, 12),
        ),
      // D'autres villes : plus que le bloc n'en montre d'un coup.
      for (final (i, (ville, lat, lon)) in [
        ('Namur', 50.46, 4.87),
        ('Gand', 51.05, 3.72),
        ('Lyon', 45.76, 4.83),
        ('Rome', 41.90, 12.49),
      ].indexed)
        VisiteProfil(
          restaurantId: 'autre$i',
          nom: 'Autre $i',
          ville: ville,
          categories: const ['Italian Restaurant'],
          latitude: lat,
          longitude: lon,
          dateVisite: DateTime(2026, 11),
        ),
    ]);
    donnees.paysConnus(await chargerPaysDuMonde());
    await donnees.ouvrir();

    Future<void> ouvrir(BuildContext contexte, ListeRestaurants l, Color c) =>
        Navigator.of(contexte).push(
          MaterialPageRoute<void>(
            builder: (_) => EcranListe(
              liste: l,
              listeService: service,
              mesRestaurants: [_pointChaud, _pita, _odds, _epi, _peck],
              profilPrive: false,
              adresses: donnees.adressesDe(l.auteurId),
              photosChoisies: donnees.photosChoisies,
              couleur: c,
              onOuvrirRestaurant: (_, _, {moment}) async {},
              choisirPhotos: (_) async => [
                Uint8List.fromList([1, 2, 3]),
              ],
            ),
          ),
        );

    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(listes: service, rechercheLieu: _Annuaire()),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: TablTheme.charte(),
          builder: (context, enfant) =>
              RepaintBoundary(key: _cle, child: enfant),
          home: Scaffold(
            body: Builder(
              builder: (contexte) => CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 60)),
                  OngletListes(
                    donnees: donnees,
                    prenom: null,
                    profilPrive: false,
                    onCreer: () {},
                    onOuvrirRestaurant: (_, _, {moment}) async {},
                    onOuvrirListe: (l, c) async {
                      await ouvrir(contexte, l, c);
                      await donnees.charger();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await _capture(tester, 'onglet');

    // Les listes automatiques : le bloc sombre, Par ville ⇄ Par cuisine.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await _capture(tester, 'par_ville');
    await tester.tap(find.text('Par cuisine'));
    await _capture(tester, 'par_cuisine');
    await tester.tap(find.text('Par ville').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Voir les 9 villes'));
    await tester.pumpAndSettle();
    await _capture(tester, 'voir_tout_avant');
    await tester.tap(find.text('Voir les 9 villes'));
    await _capture(tester, 'voir_tout');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();

    // La recherche : seulement par la loupe.
    await tester.tap(find.byTooltip('Rechercher'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'ital');
    await _capture(tester, 'recherche_listes');
    await tester.tap(find.byTooltip('Fermer la recherche'));
    await tester.pumpAndSettle();

    // Ma liste : un restaurant où je ne suis jamais allé.
    await tester.tap(find.text('Resto a 2'));
    await _capture(tester, 'ma_liste');
    await tester.tap(find.byTooltip('Ajouter des restaurants'));
    await _capture(tester, 'ajouter');
    await tester.enterText(find.byType(TextField).last, 'Burger');
    await tester.pump(const Duration(milliseconds: 700));
    await _capture(tester, 'recherche');
    await tester.tap(find.text('Burger King Liège Guillemins'));
    await _capture(tester, 'coche');
    await tester.tap(find.text('Ajouter · 1'));
    await _capture(tester, 'ajoute');

    // Sa couverture : une photo du téléphone.
    await tester.tap(find.byTooltip('Plus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Changer les photos'));
    await _capture(tester, 'photos');
    await tester.tap(find.text('Une photo du téléphone'));
    await _capture(tester, 'photo_telephone');
    await tester.tap(find.text('Enregistrer'));
    await _capture(tester, 'couverture');

    // La liste de m_thans10 : l'épingler.
    await tester.tap(find.byTooltip('Retour'));
    await _capture(tester, 'onglet_apres_couverture');
    await tester.tap(find.text('Disney'));
    await _capture(tester, 'disney');
    await tester.tap(find.byTooltip('Épingler'));
    await _capture(tester, 'disney_epinglee');
    await tester.tap(find.byTooltip('Retour'));
    await _capture(tester, 'onglet_final');
  });
}
