import 'dart:convert';
import 'dart:io';

import 'package:app/config_mapbox.dart';
import 'package:app/ecrans/feuille_ou_et_quand.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../test/services/services_simules.dart';

// L'annuaire Google de bout en bout, sans clé : la vraie feuille « Où et
// quand », le vrai annuaire Google et son vrai client HTTP, face au faux
// Google du Mac (`python3 scripts/faux_google_places.py`, port 8798). Seule
// la base de Tabl est simulée. Chaque « CAPTURE:nom » est le moment d'une
// capture.

const _faux = 'http://127.0.0.1:8798';

Future<void> _pause(WidgetTester t, String nom) async {
  await t.pumpAndSettle();
  debugPrint('CAPTURE:$nom');
  await Future<void>.delayed(const Duration(seconds: 2));
}

/// Pompe jusqu'à ce que [quoi] soit là (le réseau prend du vrai temps).
Future<void> _attendre(WidgetTester t, Finder quoi, {int secondes = 15}) async {
  for (var i = 0; i < secondes * 4; i++) {
    await t.pump(const Duration(milliseconds: 250));
    if (quoi.evaluate().isNotEmpty) return;
  }
  fail('Jamais apparu : $quoi');
}

Future<List<Map<String, dynamic>>> _journal() async {
  final client = HttpClient();
  try {
    final r = await (await client.getUrl(Uri.parse('$_faux/journal'))).close();
    final texte = await r.transform(utf8.decoder).join();
    return (jsonDecode(texte) as List).cast<Map<String, dynamic>>();
  } finally {
    client.close();
  }
}

Future<void> _oublierJournal() async {
  final client = HttpClient();
  try {
    await (await client.deleteUrl(Uri.parse('$_faux/journal'))).close();
  } finally {
    client.close();
  }
}

/// La base de Tabl : « Bibo » y est déjà (venu de Google, à la même
/// place que chez lui), et un lieu saisi à la main.
class _Base extends RestaurantsTablSimule {
  static const _lieux = [
    LieuRestaurant(
      nom: 'Bibo',
      ville: 'Liège',
      restaurantId: 'r-bibo',
      latitude: 50.6445,
      longitude: 5.5745,
    ),
    LieuRestaurant(
      nom: 'Chez Léon',
      ville: 'Liège',
      restaurantId: 'r-leon',
      latitude: 50.6430,
      longitude: 5.5720,
    ),
  ];

  final crees = <(String, LienAnnuaire)>[];

  List<LieuRestaurant> _qui(String texte) => [
    for (final l in _lieux)
      if (l.nom.toLowerCase().contains(texte.trim().toLowerCase())) l,
  ];

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => _qui(texte);

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async => _lieux;

  @override
  Future<LieuxDeZone> lieuxDansZone(
    ZoneCarte zone, {
    required int zoom,
  }) async => (lieux: _lieux, groupes: const <GroupeLieux>[]);

  @override
  Future<String> creer(LieuRestaurant lieu, LienAnnuaire lien) async {
    crees.add((lieu.nom, lien));
    return 'cree-${lieu.nom}';
  }
}

class _LieuxGoogle implements LieuxGoogle {
  @override
  Future<({String id, bool nouveau})> lien(String placeId) async =>
      (id: 'lg-$placeId', nouveau: true);
}

AnnuaireGoogle _annuaire(_Base base, {String cle = 'essai'}) => AnnuaireGoogle(
  tabl: base,
  api: ApiGooglePlaces(cle, adresse: '$_faux/v1'),
  lieux: _LieuxGoogle(),
);

/// Un bouton qui ouvre la feuille ; ce qu'elle rend arrive dans [rendu].
Future<void> _ouvrir(
  WidgetTester tester,
  RechercheLieuService annuaire,
  void Function(LieuRestaurant?) rendu,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: TablTheme.charte(),
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async => rendu(
                await ouvrirFeuilleOuEtQuand(
                  context,
                  lieu: null,
                  endroits: const [(latitude: 50.6445, longitude: 5.5745)],
                  prochesParEndroit: const [[]],
                  repere: RepereDistance.photo,
                  rechercheLieuService: annuaire,
                  positionService: null,
                ),
              ),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Ouvrir'));
  await tester.pumpAndSettle();
}

Finder _texte(String t) => find.text(t, findRichText: true);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  MapboxOptions.setAccessToken(ConfigMapbox.token);

  testWidgets('chercher « bibo » : Google et Tabl, sans doublon ni '
      'pharmacie ; le lieu choisi entre dans Tabl', (tester) async {
    await _oublierJournal();
    final base = _Base();
    final annuaire = _annuaire(base);
    LieuRestaurant? choisi;
    await _ouvrir(tester, annuaire, (l) => choisi = l);

    await tester.enterText(find.byType(TextField).first, 'bibo');
    await _attendre(tester, _texte('Bibonne Cantine'));
    await _pause(tester, 'google_1_bibo');

    // « Bibo » de Tabl et de Google : une seule ligne.
    expect(_texte('Bibo'), findsOneWidget);
    expect(_texte('Pharmacie Bibo'), findsNothing);
    expect(_texte('Banque du Pont'), findsNothing);
    expect(tester.takeException(), isNull);

    final appels = await _journal();
    final texte = appels.firstWhere(
      (a) => a['methode'] == '/v1/places:searchText',
    );
    expect((texte['corps'] as Map)['textQuery'], 'bibo');
    expect(texte['champs'], ApiGooglePlaces.champs);
    expect(texte['cle'], isTrue);
    expect(texte['ios'], 'be.tabl.app');

    await tester.tap(_texte('Bibonne Cantine'));
    await tester.pumpAndSettle();
    expect(choisi?.nom, 'Bibonne Cantine');
    expect(choisi?.annuaire, (source: 'google', id: 'ChIJfaux02'));
    expect(choisi?.ville, 'Liège');
    expect(choisi?.adresse, 'Rue Souverain-Pont 3');

    // Enregistré comme le ferait une publication : relié à lieux_google.
    expect(await annuaire.idPour(choisi!), 'cree-Bibonne Cantine');
    expect(base.crees.single.$2, (
      colonne: 'lieu_google_id',
      valeur: 'lg-ChIJfaux02',
    ));
  });

  testWidgets('Google refuse la clé : les restaurants de Tabl restent, '
      'sans erreur à l’écran', (tester) async {
    await _oublierJournal();
    await _ouvrir(tester, _annuaire(_Base(), cle: 'refusee'), (_) {});
    await tester.enterText(find.byType(TextField).first, 'bibo');
    await _attendre(tester, _texte('Bibo'));
    // Laisser le temps à la réponse de Google d'arriver (et d'échouer).
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await _pause(tester, 'google_2_cle_refusee');
    expect(_texte('Bibonne Cantine'), findsNothing);
    expect(tester.takeException(), isNull);
    expect(
      (await _journal()).where((a) => a['methode'] == '/v1/places:searchText'),
      isNotEmpty,
    );
  });

  testWidgets('la carte : Google autour de la zone, avec les restaurants '
      'de Tabl', (tester) async {
    await _oublierJournal();
    await _ouvrir(tester, _annuaire(_Base()), (_) {});
    await tester.tap(find.byType(TablBoutonCarteCreation));
    await tester.pump(const Duration(seconds: 1));

    Map<String, dynamic>? autour;
    for (var i = 0; i < 60 && autour == null; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      for (final a in await _journal()) {
        if (a['methode'] == '/v1/places:searchNearby') autour = a;
      }
    }
    expect(autour, isNotNull, reason: 'la carte n’a jamais appelé Google');
    final corps = autour!['corps'] as Map;
    expect(corps['rankPreference'], 'POPULARITY');
    expect(corps['includedTypes'], ApiGooglePlaces.typesOuLOnMange);
    // Pas de capture : l'app réinstallée par le test redemande la
    // position, et la demande d'iOS cache la carte.
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
