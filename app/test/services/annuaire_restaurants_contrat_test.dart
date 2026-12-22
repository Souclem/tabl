import 'dart:io';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'services_simules.dart';

/// Le contrat d'[AnnuaireRestaurants], vérifié sur chaque implémentation
/// avec les mêmes tests : ce qu'un annuaire doit faire, quel qu'il soit.
/// Une nouvelle source s'ajoute à [_annuaires] et passe les mêmes tests.

/// Une base simulée qui se souvient de ce qu'on y crée : le même lieu,
/// enregistré deux fois, redonne le même restaurant.
class _Base extends RestaurantsTablSimule {
  _Base(this.lieux);

  final List<LieuRestaurant> lieux;
  final _parLien = <String, String>{};
  final crees = <LienAnnuaire>[];

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => lieux;

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() async => const [
    LieuRestaurant.personnel(nom: 'Chez mes parents', restaurantId: 'p1'),
  ];

  @override
  Future<String?> idSansAnnuaire(LieuRestaurant lieu) async {
    if (lieu.restaurantId case final id?) return id;
    if (lieu.fsqPlaceId != null || lieu.annuaire != null) return null;
    return 'commun-${lieu.nom}';
  }

  @override
  Future<String?> idPar(LienAnnuaire lien) async =>
      _parLien['${lien.colonne}=${lien.valeur}'];

  @override
  Future<String> creer(LieuRestaurant lieu, LienAnnuaire lien) async {
    crees.add(lien);
    return _parLien['${lien.colonne}=${lien.valeur}'] = 'r${crees.length}';
  }
}

class _LieuxGoogle implements LieuxGoogle {
  final _connus = <String, String>{};

  @override
  Future<({String id, bool nouveau})> lien(String placeId) async {
    final connu = _connus[placeId];
    if (connu != null) return (id: connu, nouveau: false);
    return (id: _connus[placeId] = 'lg-$placeId', nouveau: true);
  }
}

class _ApiVide implements ApiLieux {
  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => const [];

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async => const [];

  @override
  Future<List<LieuRestaurant>> lieuxDansZone(ZoneCarte zone) async => const [];
}

const _foursquare = LieuRestaurant(
  nom: 'Bibo',
  ville: 'Liège',
  fsqPlaceId: 'fsq-bibo',
  latitude: 50.64,
  longitude: 5.57,
);
const _google = LieuRestaurant(
  nom: 'Bibo',
  ville: 'Liège',
  latitude: 50.64,
  longitude: 5.57,
  annuaire: (source: 'google', id: 'ChIJbibo'),
);

/// Chaque implémentation : comment la construire sur une base, un lieu de
/// son annuaire, un lieu d'un autre.
final _annuaires =
    <
      ({
        SourceAnnuaire source,
        AnnuaireRestaurants Function(_Base) creer,
        LieuRestaurant sien,
        LieuRestaurant etranger,
      })
    >[
      (
        source: SourceAnnuaire.foursquare,
        creer: AnnuaireFoursquare.new,
        sien: _foursquare,
        etranger: _google,
      ),
      (
        source: SourceAnnuaire.google,
        creer: (base) =>
            AnnuaireGoogle(tabl: base, api: _ApiVide(), lieux: _LieuxGoogle()),
        sien: _google,
        etranger: _foursquare,
      ),
    ];

void main() {
  test('chaque source a son implémentation dans ce contrat', () {
    expect(
      _annuaires.map((a) => a.source).toSet(),
      SourceAnnuaire.values.toSet(),
    );
  });

  for (final a in _annuaires) {
    group('${a.source.name} :', () {
      test('dit sa source', () {
        expect(a.creer(_Base(const [])).source, a.source);
      });

      test('un lieu déjà dans Tabl : son restaurant, rien de créé', () async {
        final base = _Base(const []);
        expect(
          await a
              .creer(base)
              .idPour(
                const LieuRestaurant(nom: 'X', ville: 'Y', restaurantId: 'r9'),
              ),
          'r9',
        );
        expect(base.crees, isEmpty);
      });

      test('saisi à la main ou personnel : la base commune', () async {
        final annuaire = a.creer(_Base(const []));
        expect(
          await annuaire.idPour(LieuRestaurant.manuel(nom: 'Léon', ville: 'X')),
          'commun-Léon',
        );
        expect(
          await annuaire.idPour(const LieuRestaurant.personnel(nom: 'Maman')),
          'commun-Maman',
        );
      });

      test(
        'un lieu de son annuaire : créé une fois, retrouvé ensuite',
        () async {
          final base = _Base(const []);
          final annuaire = a.creer(base);
          final premier = await annuaire.idPour(a.sien);
          final second = await annuaire.idPour(a.sien);
          expect(second, premier);
          expect(base.crees, hasLength(1));
        },
      );

      test('un lieu d’un autre annuaire : refusé, rien de créé', () async {
        final base = _Base(const []);
        await expectLater(
          a.creer(base).idPour(a.etranger),
          throwsArgumentError,
        );
        expect(base.crees, isEmpty);
      });

      test('mes lieux personnels : ceux de la base', () async {
        expect(
          (await a.creer(_Base(const [])).mesLieuxPersonnels()).single.nom,
          'Chez mes parents',
        );
      });

      test('chercher : jamais un lieu d’un autre annuaire', () async {
        final annuaire = a.creer(
          _Base([
            const LieuRestaurant(
              nom: 'Bibo',
              ville: 'Liège',
              restaurantId: 'r1',
            ),
            if (a.source == SourceAnnuaire.foursquare) _foursquare,
          ]),
        );
        final lieux = await annuaire.rechercher('bibo');
        expect(lieux, isNotEmpty);
        for (final l in lieux) {
          expect(l.annuaire?.source ?? a.source.name, a.source.name);
          if (a.source != SourceAnnuaire.foursquare) {
            expect(l.fsqPlaceId, isNull);
          }
        }
      });
    });
  }

  group('le choix de l’annuaire', () {
    final client = SupabaseClient('https://exemple.invalid', 'x');

    test('une implémentation par source', () {
      expect(
        annuaireRestaurants(client, SourceAnnuaire.foursquare),
        isA<AnnuaireFoursquare>(),
      );
      expect(
        annuaireRestaurants(client, SourceAnnuaire.google, cleGoogle: 'c'),
        isA<AnnuaireGoogle>(),
      );
      for (final s in SourceAnnuaire.values) {
        expect(annuaireRestaurants(client, s).source, s);
      }
    });

    test('les noms des mondes sont ceux de l’interrupteur de la base', () {
      final migration = File(
        '../supabase/migrations/20261208010000_mondes_separes.sql',
      ).readAsStringSync();
      final connues = RegExp(
        r"annuaire_actif_source_connue\s+check \(source in \(([^)]*)\)\)",
      ).firstMatch(migration);
      expect(connues, isNotNull);
      expect(
        RegExp(r"'(\w+)'").allMatches(connues!.group(1)!).map((m) => m[1]),
        unorderedEquals(SourceAnnuaire.values.map((s) => s.name)),
      );
      // Ce que lit l'app : la table de l'interrupteur, sa colonne.
      expect(migration, contains('create table public.annuaire_actif'));
      expect(migration, contains('source text not null'));
    });
  });
}
