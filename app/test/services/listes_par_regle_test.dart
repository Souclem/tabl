// Les listes par ville et par cuisine modifiables : la règle les remplit,
// leur auteur range, ajoute, retire (pour de bon), rend privée, supprime.
import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

RestaurantDeListe _r(String id, {String ville = 'Liège'}) =>
    RestaurantDeListe(restaurantId: id, nom: id, ville: ville);

const RegleListe _liege = (genre: GenreRegle.ville, valeur: 'Liège');

ListeRestaurants _ligne({
  RegleListe regle = _liege,
  List<RestaurantDeListe> restaurants = const [],
  List<RestaurantDeListe> retraits = const [],
  bool publique = true,
  bool supprimee = false,
}) => ListeRestaurants(
  id: 'l-${regle.valeur}',
  auteurId: 'moi',
  auteurPseudo: 'moi',
  nom: regle.valeur,
  publique: publique,
  estAMoi: true,
  restaurants: restaurants,
  regle: regle,
  retraits: retraits,
  supprimee: supprimee,
);

List<String> _ids(List<RestaurantDeListe> rs) => [
  for (final r in rs) r.restaurantId,
];

void main() {
  group('restaurantsParRegle', () {
    test('jamais touchée : la règle telle quelle', () {
      expect(_ids(restaurantsParRegle([_r('a'), _r('b')], null)), ['a', 'b']);
    });

    test('rangée : son ordre et ses ajouts, puis les nouveaux de la règle', () {
      final ligne = _ligne(restaurants: [_r('b'), _r('ajout'), _r('a')]);
      expect(
        _ids(restaurantsParRegle([_r('a'), _r('b'), _r('nouveau')], ligne)),
        ['b', 'ajout', 'a', 'nouveau'],
      );
    });

    test('un restaurant retiré ne revient pas, même après une visite', () {
      final ligne = _ligne(restaurants: [_r('a')], retraits: [_r('b')]);
      expect(_ids(restaurantsParRegle([_r('a'), _r('b')], ligne)), ['a']);
    });
  });

  group('listesParRegle', () {
    List<({String valeur, List<RestaurantDeListe> restaurants})> villes() => [
      (valeur: 'Liège', restaurants: [_r('a'), _r('b')]),
      (valeur: 'Namur', restaurants: [_r('c', ville: 'Namur')]),
    ];

    test(
      'les villes de la règle, dans leur ordre, avec ce qu’on y a changé',
      () {
        final listes = listesParRegle(
          GenreRegle.ville,
          villes(),
          enregistrees: [
            _ligne(restaurants: [_r('b')], retraits: [_r('a')]),
          ],
        );
        expect([for (final l in listes) l.regle.valeur], ['Liège', 'Namur']);
        expect(_ids(listes.first.restaurants), ['b']);
        expect(listes.first.enregistree, isNotNull);
        expect(listes.last.enregistree, isNull);
      },
    );

    test('supprimée ou masquée : plus montrée ; vide : non plus', () {
      expect(
        listesParRegle(
          GenreRegle.ville,
          villes(),
          enregistrees: [_ligne(supprimee: true)],
          masquees: {(genre: GenreRegle.ville, valeur: 'Namur')},
        ),
        isEmpty,
      );
      expect(
        listesParRegle(
          GenreRegle.ville,
          villes(),
          enregistrees: [
            _ligne(retraits: [_r('a'), _r('b')]),
          ],
        ).map((l) => l.regle.valeur),
        ['Namur'],
      );
    });

    test('une liste qui n’a plus que des ajouts à la main se montre aussi', () {
      const gand = (genre: GenreRegle.ville, valeur: 'Gand');
      final listes = listesParRegle(
        GenreRegle.ville,
        villes(),
        enregistrees: [
          _ligne(
            regle: gand,
            restaurants: [_r('x', ville: 'Gand')],
          ),
        ],
      );
      expect(listes.last.regle, gand);
      expect(_ids(listes.last.restaurants), ['x']);
    });

    test('une cuisine ne se mêle pas aux villes', () {
      const italien = (genre: GenreRegle.cuisine, valeur: 'italien');
      expect(
        listesParRegle(
          GenreRegle.ville,
          villes(),
          enregistrees: [_ligne(regle: italien, supprimee: true)],
        ).length,
        2,
      );
    });
  });

  test('le nom d’une liste par règle : sa ville ou sa cuisine, lisibles', () {
    expect(
      nomListeParRegle((genre: GenreRegle.ville, valeur: 'Liège')),
      'Liège',
    );
    expect(
      nomListeParRegle((genre: GenreRegle.cuisine, valeur: 'italien')),
      TypeCuisine.italien.libelle,
    );
  });

  group('ListesDuProfil', () {
    test('sépare mes listes faites maison de mes listes par règle, et garde '
        'les supprimées à rétablir', () async {
      final donnees = ListesDuProfil(
        service: _Service([
          _ligne(supprimee: true),
          ListeRestaurants(
            id: 'maison',
            auteurId: 'moi',
            auteurPseudo: 'moi',
            nom: 'Dimanche',
            publique: true,
            restaurants: const [],
            estAMoi: true,
          ),
        ]),
        profilId: 'moi',
        estMonProfil: true,
      );
      addTearDown(donnees.dispose);
      await donnees.charger();
      expect([for (final l in donnees.listes!) l.id], ['maison']);
      expect([for (final l in donnees.supprimees) l.id], ['l-Liège']);
    });

    test('chez un autre : ses listes masquées ne se recalculent pas', () async {
      final service = _Service(const [])
        ..masquees = {(genre: GenreRegle.ville, valeur: 'Liège')};
      final donnees = ListesDuProfil(
        service: service,
        profilId: 'emma',
        estMonProfil: false,
      );
      addTearDown(donnees.dispose);
      await donnees.charger();
      await donnees.visitesLues([
        VisiteProfil(
          restaurantId: 'a',
          nom: 'a',
          ville: 'Liège',
          dateVisite: DateTime(2026),
        ),
        VisiteProfil(
          restaurantId: 'c',
          nom: 'c',
          ville: 'Namur',
          dateVisite: DateTime(2026),
        ),
      ]);
      expect([for (final l in donnees.parVille) l.regle.valeur], ['Namur']);
      expect(donnees.supprimees, isEmpty);
    });
  });

  group('la recherche des villes par leur pays', () {
    const liege = (genre: GenreRegle.ville, valeur: 'Liège');

    test('« Belgique », « belg » : la ville belge ; « Grèce » : non', () {
      expect(
        villeRepondALaRecherche('Belgique', liege, pays: 'Belgique'),
        isTrue,
      );
      expect(villeRepondALaRecherche('belg', liege, pays: 'Belgique'), isTrue);
      expect(
        villeRepondALaRecherche('Grèce', liege, pays: 'Belgique'),
        isFalse,
      );
      // Son nom suffit toujours ; sans pays connu, seulement lui.
      expect(villeRepondALaRecherche('liege', liege), isTrue);
      expect(villeRepondALaRecherche('Belgique', liege), isFalse);
    });

    test('ListesDuProfil : chaque ville prend le pays d’un de ses '
        'restaurants', () async {
      final donnees = ListesDuProfil(
        service: _Service(const []),
        profilId: 'moi',
        estMonProfil: true,
      );
      addTearDown(donnees.dispose);
      await donnees.charger();
      await donnees.visitesLues([
        VisiteProfil(
          restaurantId: 'a',
          nom: 'a',
          ville: 'Liège',
          latitude: 50.64,
          longitude: 5.57,
          dateVisite: DateTime(2026),
        ),
        VisiteProfil(
          restaurantId: 'b',
          nom: 'b',
          ville: 'Kamari',
          latitude: 36.38,
          longitude: 25.48,
          dateVisite: DateTime(2026),
        ),
      ]);
      donnees.paysConnus(
        (latitude, longitude) =>
            PaysVisite(nom: latitude > 45 ? 'Belgique' : 'Grèce'),
      );
      expect(donnees.paysDeLaVille('Liège'), 'Belgique');
      expect(donnees.paysDeLaVille('Kamari'), 'Grèce');
    });
  });
}

class _Service extends ListeServiceSimule {
  _Service(this._listes);

  final List<ListeRestaurants> _listes;
  Set<RegleListe> masquees = const {};

  @override
  Future<List<ListeRestaurants>> listesDe(String auteurId) async => _listes;

  @override
  Future<Set<RegleListe>> listesMasquees(String auteurId) async => masquees;
}
