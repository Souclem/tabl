import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

/// La base : Foursquare y est copié, ses fonctions le mêlent déjà aux
/// restaurants de Tabl.
class _Tabl extends RestaurantsTablSimule {
  _Tabl({this.lieux = const [], this.existants = const {}});

  final List<LieuRestaurant> lieux;

  /// Les restaurants déjà reliés à Foursquare : `fsq_place_id` → id.
  final Map<String, String> existants;
  final crees = <(String, LienAnnuaire)>[];
  final cherches = <LienAnnuaire>[];

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => lieux;

  @override
  Future<String?> idSansAnnuaire(LieuRestaurant lieu) async =>
      lieu.restaurantId ??
      (lieu.estManuel || lieu.personnel ? 'commun-${lieu.nom}' : null);

  @override
  Future<String?> idPar(LienAnnuaire lien) async {
    cherches.add(lien);
    return existants[lien.valeur];
  }

  @override
  Future<String> creer(LieuRestaurant lieu, LienAnnuaire lien) async {
    crees.add((lieu.nom, lien));
    return 'cree-${lieu.nom}';
  }
}

LieuRestaurant _foursquare(String nom) => LieuRestaurant(
  nom: nom,
  ville: 'Liège',
  fsqPlaceId: 'fsq-$nom',
  latitude: 50.64,
  longitude: 5.57,
);

void main() {
  test('c’est l’annuaire Foursquare, et il cherche dans la base', () async {
    final annuaire = AnnuaireFoursquare(_Tabl(lieux: [_foursquare('Bibo')]));
    expect(annuaire.source, SourceAnnuaire.foursquare);
    expect((await annuaire.rechercher('bibo')).single.fsqPlaceId, 'fsq-Bibo');
  });

  test(
    'déjà dans Tabl, personnel ou saisi à la main : la base commune',
    () async {
      final tabl = _Tabl();
      final annuaire = AnnuaireFoursquare(tabl);
      expect(
        await annuaire.idPour(
          const LieuRestaurant(nom: 'Bibo', ville: 'Liège', restaurantId: 'r1'),
        ),
        'r1',
      );
      expect(
        await annuaire.idPour(LieuRestaurant.manuel(nom: 'Léon', ville: 'X')),
        'commun-Léon',
      );
      expect(tabl.cherches, isEmpty);
    },
  );

  test('un lieu de Foursquare déjà dans Tabl : le même restaurant', () async {
    final tabl = _Tabl(existants: {'fsq-Bibo': 'r-bibo'});
    expect(
      await AnnuaireFoursquare(tabl).idPour(_foursquare('Bibo')),
      'r-bibo',
    );
    expect(tabl.crees, isEmpty);
  });

  test(
    'un nouveau lieu de Foursquare : créé, relié par fsq_place_id',
    () async {
      final tabl = _Tabl();
      expect(
        await AnnuaireFoursquare(tabl).idPour(_foursquare('Bibonne')),
        'cree-Bibonne',
      );
      expect(tabl.crees, [
        ('Bibonne', (colonne: 'fsq_place_id', valeur: 'fsq-Bibonne')),
      ]);
    },
  );

  test('un lieu de Google : refusé, jamais mêlé à Foursquare', () async {
    final tabl = _Tabl();
    await expectLater(
      AnnuaireFoursquare(tabl).idPour(
        const LieuRestaurant(
          nom: 'Bibo',
          ville: 'Liège',
          annuaire: (source: 'google', id: 'ChIJ1'),
        ),
      ),
      throwsArgumentError,
    );
    expect(tabl.crees, isEmpty);
  });
}
