import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

VisiteProfil _visite(
  String nom, {
  String ville = 'Liège',
  DateTime? le,
  List<String> categories = const [],
  bool personnel = false,
  double? latitude,
  double? longitude,
}) => VisiteProfil(
  restaurantId: personnel ? null : 'id-$nom',
  nom: nom,
  ville: ville,
  dateVisite: le ?? DateTime(2026, 10, 1),
  categories: categories,
  lieuPersonnel: personnel,
  latitude: latitude,
  longitude: longitude,
);

void main() {
  group('statsCouverture', () {
    test('le top 3 des restaurants et des villes, du plus visité au moins '
        'visité ; à égalité, le premier venu', () {
      final s = statsCouverture([
        _visite('Bel Canto'),
        _visite('Tuttara'),
        _visite('Tuttara'),
        _visite('Friterie', ville: 'Namur'),
        _visite('Bel Canto'),
        _visite('Tuttara'),
        _visite('Le Comptoir', ville: 'Paris'),
      ]);
      expect(s.restaurants, const [
        RangCouverture('Tuttara', 3),
        RangCouverture('Bel Canto', 2),
        RangCouverture('Friterie', 1),
      ]);
      expect(s.villes, const [
        RangCouverture('Liège', 5),
        RangCouverture('Namur', 1),
        RangCouverture('Paris', 1),
      ]);
      expect(s.nombreRestaurants, 4);
      expect(s.nombreExperiences, 7);
    });

    test('un repas à la maison est une expérience, pas un restaurant', () {
      final s = statsCouverture([
        _visite('Chez vous', personnel: true, le: DateTime(2026, 1, 5)),
        _visite('Tuttara', le: DateTime(2026, 7, 5)),
      ]);
      expect(s.restaurants, const [RangCouverture('Tuttara', 1)]);
      expect(s.nombreRestaurants, 1);
      expect(s.nombreExperiences, 2);
    });

    test('la cuisine vient de la première catégorie, en français', () {
      final s = statsCouverture([
        _visite('A', categories: ['Italian Restaurant']),
        _visite('B', categories: ['Italian Restaurant', 'Pizzeria']),
        _visite('C', categories: ['Japanese Restaurant']),
        _visite('D'),
      ]);
      expect(s.cuisines.first.visites, 2);
      expect(s.cuisines.length, 2);
      expect(s.cuisines.first.nom, libelleCategorie('Italian Restaurant'));
    });

    test('les pays, d\'après la position, du plus visité au moins visité ; '
        'sans position, pas de pays', () {
      PaysVisite? paysDe(double lat, double lon) => lat > 49
          ? const PaysVisite(nom: 'Belgique', code: 'BE')
          : const PaysVisite(nom: 'France', code: 'FR');
      final s = statsCouverture([
        _visite('Le Comptoir', latitude: 48.8, longitude: 2.3),
        _visite('Tuttara', latitude: 50.6, longitude: 5.5),
        _visite('Bibo', latitude: 50.6, longitude: 5.5),
        _visite('Sans épingle'),
      ], paysDe: paysDe);
      expect(s.pays.map((p) => p.code), ['BE', 'FR']);
      expect(statsCouverture([_visite('Tuttara')]).pays, isEmpty);
    });

    test('seulement les pages qui ont quelque chose à montrer', () {
      expect(StatsCouverture.vide.pages, isEmpty);
      final s = statsCouverture([_visite('Tuttara', le: DateTime(2026, 7, 1))]);
      // Sans catégorie ni position : ni cuisine, ni pays.
      expect(s.pages, [PageCouverture.restaurants, PageCouverture.villes]);
      expect(uniteVisites(1), 'visite');
      expect(uniteVisites(3), 'visites');
      expect(libellePaysVisites(1), '1 pays visité');
      expect(libellePaysVisites(12), '12 pays visités');
    });
  });

  group('restaurantsDuProfil', () {
    final visites = [
      _visite('Bel Canto', le: DateTime(2026, 11, 10)),
      _visite('Tuttara', le: DateTime(2026, 9, 1)),
      _visite('Tuttara', le: DateTime(2026, 10, 1)),
      _visite('Àlto', ville: 'Namur', le: DateTime(2026, 6, 1)),
      _visite('Chez vous', personnel: true),
    ];

    test('un par lieu, avec ses visites et la dernière ; pas les lieux '
        'personnels', () {
      final r = restaurantsDuProfil(visites);
      expect(r.map((e) => e.nom), ['Tuttara', 'Bel Canto', 'Àlto']);
      expect(r.first.visites, 2);
      expect(r.first.derniereVisite, DateTime(2026, 10, 1));
    });

    test('les tris « Récents » et « A à Z » (sans tenir compte des '
        'accents)', () {
      expect(
        restaurantsDuProfil(
          visites,
          tri: TriRestaurantsProfil.recents,
        ).map((e) => e.nom),
        ['Bel Canto', 'Tuttara', 'Àlto'],
      );
      expect(
        restaurantsDuProfil(
          visites,
          tri: TriRestaurantsProfil.alphabetique,
        ).map((e) => e.nom),
        ['Àlto', 'Bel Canto', 'Tuttara'],
      );
    });

    test('la recherche, par nom ou par ville, sans accents', () {
      expect(
        restaurantsDuProfil(visites, recherche: 'alto').map((e) => e.nom),
        ['Àlto'],
      );
      expect(
        restaurantsDuProfil(visites, recherche: 'NAMUR').map((e) => e.nom),
        ['Àlto'],
      );
    });

    test('les guides par ville : la ville qui a le plus d\'adresses '
        'd\'abord', () {
      final g = guidesParVille(visites);
      expect(g.map((e) => e.ville), ['Liège', 'Namur']);
      expect(g.first.restaurants.map((e) => e.nom), ['Tuttara', 'Bel Canto']);
    });
  });

  test('les contours du monde disent le pays d\'une position', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final paysDe = await chargerPaysDuMonde();
    expect(
      paysDe(50.6326, 5.5797),
      const PaysVisite(nom: 'Belgique', code: 'BE'),
    );
    expect(paysDe(41.9028, 12.4964)?.code, 'IT');
    expect(paysDe(-12.0464, -77.0428)?.code, 'PE');
  });

  group('listes', () {
    const bibo = RestaurantDeListe(
      restaurantId: 'b',
      nom: 'Bibo',
      ville: 'Liège',
      latitude: 50.6,
      longitude: 5.5,
    );
    const sansEpingle = RestaurantDeListe(
      restaurantId: 's',
      nom: 'Sans épingle',
      ville: 'Namur',
    );

    test('le résumé : le nombre et les villes', () {
      const liste = ListeRestaurants(
        id: 'l',
        auteurId: 'a',
        auteurPseudo: 'léa',
        nom: 'Préférés',
        publique: true,
        restaurants: [bibo, sansEpingle],
      );
      expect(liste.resume, '2 restaurants · Liège, Namur');
    });

    test('sur la carte, seulement ceux qui ont une position', () {
      expect(lieuxDeListe([bibo, sansEpingle]).map((l) => l.nom), ['Bibo']);
    });

    test('qui la voit : moi seul, ou selon mon profil', () {
      expect(
        libelleVisibiliteListe(publique: false, profilPrive: true),
        'Moi seul',
      );
      expect(
        libelleVisibiliteListe(publique: true, profilPrive: true),
        'Mes abonnés',
      );
      expect(
        libelleVisibiliteListe(publique: true, profilPrive: false),
        'Tout le monde',
      );
    });
  });
}
