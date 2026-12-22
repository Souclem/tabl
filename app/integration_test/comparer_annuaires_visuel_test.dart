import 'dart:convert';
import 'dart:io';

import 'package:app/ecrans/feuille_ou_et_quand.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

// Comparer les annuaires dans l'app : les mêmes recherches dans la vraie
// feuille « Où et quand », avec l'annuaire choisi, branché comme dans l'app
// (`annuaireRestaurants`). Foursquare : une base locale (SUPABASE_LOCAL,
// PGlite chargé de l'annuaire Foursquare, son interrupteur `annuaire_actif`
// sur le même monde), jamais la vraie. Google : son API
// (GOOGLE_PLACES_CLE ; GOOGLE_PLACES_URL pour le faux serveur).
//
//   flutter test integration_test/comparer_annuaires_visuel_test.dart \
//     -d <simulateur de test> --dart-define-from-file=.env \
//     --dart-define=ANNUAIRE=foursquare --dart-define=CAS=<recherches.json>
//
// <recherches.json> : [{"cle", "nom", "latitude", "longitude"}], la ville où
// chercher. Chaque « CAPTURE:<annuaire>_<cle> » est le moment d'une capture.

const _annuaire = String.fromEnvironment('ANNUAIRE');

/// Compte les recherches finies, pour capturer une fois la réponse là.
class _Mesure implements RechercheLieuService {
  _Mesure(this._annuaire);

  final RechercheLieuService _annuaire;
  final finies = <String>[];

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    try {
      return await _annuaire.rechercher(
        texte,
        latitude: latitude,
        longitude: longitude,
      );
    } finally {
      finies.add(texte);
    }
  }

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async => const [];

  @override
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom}) =>
      _annuaire.lieuxDansZone(zone, zoom: zoom);

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() async => const [];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('les mêmes recherches, dans $_annuaire', (tester) async {
    final source = SourceAnnuaire.depuisNom(_annuaire);
    final client = SupabaseClient(
      const String.fromEnvironment(
        'SUPABASE_LOCAL',
        defaultValue: 'http://127.0.0.1:8797',
      ),
      'local',
    );
    final mesure = _Mesure(
      annuaireRestaurants(
        client,
        source,
        cleGoogle: const String.fromEnvironment('GOOGLE_PLACES_CLE'),
        adresseGoogle: const String.fromEnvironment('GOOGLE_PLACES_URL'),
      ),
    );
    final recherches =
        (jsonDecode(
                  await File(
                    const String.fromEnvironment('CAS'),
                  ).readAsString(),
                )
                as List)
            .cast<Map<String, dynamic>>();

    late BuildContext racine;
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Builder(
            builder: (context) {
              racine = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    for (final r in recherches) {
      final ville = (
        latitude: (r['latitude'] as num).toDouble(),
        longitude: (r['longitude'] as num).toDouble(),
      );
      final nom = r['nom'] as String;
      ouvrirFeuilleOuEtQuand(
        racine,
        lieu: null,
        endroits: [ville],
        prochesParEndroit: const [[]],
        repere: RepereDistance.photo,
        rechercheLieuService: mesure,
        positionService: null,
      );
      await tester.pumpAndSettle();
      final avant = mesure.finies.length;
      await tester.enterText(find.byType(TextField).first, nom);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 250));
        if (mesure.finies.skip(avant).contains(nom)) break;
      }
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      // Le clavier fermé : toute la liste se voit.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      debugPrint('CAPTURE:${_annuaire}_${r['cle']}');
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      Navigator.of(racine).pop();
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });
}
