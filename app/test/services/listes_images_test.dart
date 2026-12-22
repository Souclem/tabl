import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

import 'services_simules.dart';

RestaurantDeListe _r(
  String id, {
  String ville = 'Liège',
  List<String> categories = const [],
}) => RestaurantDeListe(
  restaurantId: id,
  nom: id,
  ville: ville,
  categories: categories,
);

AdresseDeListe _a(
  String id, {
  String? photo,
  int jaime = 0,
  List<String> ressentis = const [],
  List<String> proches = const [],
}) => AdresseDeListe(
  restaurantId: id,
  photoUrl: photo,
  jaime: jaime,
  ressentis: ressentis,
  ressentisProches: proches,
  datesRessentisProches: [for (final _ in proches) DateTime(2020)],
);

ListeRestaurants _liste(
  List<RestaurantDeListe> restaurants, {
  List<String> couverture = const [],
}) => ListeRestaurants(
  id: 'l',
  auteurId: 'moi',
  auteurPseudo: 'moi',
  nom: 'Dimanche',
  publique: false,
  restaurants: restaurants,
  couverture: couverture,
  estAMoi: true,
);

void main() {
  group('la couverture', () {
    final liste = _liste([_r('a'), _r('b'), _r('c'), _r('d')]);
    final adresses = {
      'a': _a('a', photo: 'A'),
      'b': _a('b', photo: 'B', jaime: 5),
      'c': _a('c'),
      'd': _a('d', photo: 'D', jaime: 2),
    };

    test('les photos les plus aimées, une par adresse', () {
      expect(couvertureDe(liste, adresses), ['B', 'D', 'A']);
    });

    test('celles que l’auteur a choisies passent devant ; une que je ne '
        'peux pas voir est remplacée', () {
      final choisie = _liste(
        liste.restaurants,
        couverture: ['x.jpg', 'secrete.jpg'],
      );
      expect(couvertureDe(choisie, adresses, choisies: {'x.jpg': 'X'}), [
        'X',
        'B',
        'D',
      ]);
    });
  });

  group('la note d’une adresse', () {
    test('la sienne d’abord, la moyenne de ses visites', () {
      final note = noteAdresse(
        _a('a', ressentis: ['🤩', '🙂'], proches: ['😞']),
        pseudoAuteur: null,
      );
      expect(note?.note, 4);
      expect(note?.titre, 'Votre note');
    });

    test('chez Léa, « Note de léa » ; jamais notée, celle des proches', () {
      expect(
        noteAdresse(_a('a', ressentis: ['😍']), pseudoAuteur: 'léa')?.titre,
        'Note de léa',
      );
      expect(
        noteAdresse(_a('a', proches: ['😍']), pseudoAuteur: 'léa')?.titre,
        'Note',
      );
      expect(noteAdresse(_a('a'), pseudoAuteur: null), isNull);
    });
  });

  test('par note : les mieux notées, puis l’ordre de la liste', () {
    final liste = [_r('a'), _r('b'), _r('c')];
    final adresses = {
      'b': _a('b', ressentis: ['🤩']),
      'c': _a('c', ressentis: ['🙂']),
    };
    List<String> ids(TriListe tri) => [
      for (final r in trierAdresses(liste, tri, adresses)) r.restaurantId,
    ];
    expect(ids(TriListe.ordre), ['a', 'b', 'c']);
    expect(ids(TriListe.note), ['b', 'c', 'a']);
  });

  group('les pastilles', () {
    final liste = [
      _r('a', categories: ['Brasserie']),
      _r('b', ville: 'Namur', categories: ['Italian Restaurant']),
      _r('c', categories: ['Bistro']),
    ];

    test('d’une ville : ses cuisines, les plus nombreuses d’abord', () {
      final p = pastillesDeListe(liste, parCuisine: true);
      expect(p.map((e) => (e.libelle, e.nombre)), [
        ('Brasserie', 2),
        ('Italien', 1),
      ]);
      expect(liste.where(p.first.garde).map((r) => r.restaurantId), ['a', 'c']);
    });

    test('une seule ne trierait rien', () {
      expect(pastillesDeListe([liste.first], parCuisine: false), isEmpty);
    });
  });

  group('le type d’un restaurant', () {
    test('la première catégorie qui en a un', () {
      expect(typeDeCuisine(['Restaurant', 'Sushi Restaurant']), isNotNull);
      expect(typeDeCuisine(['Sushi Restaurant']), TypeCuisine.japonais);
      expect(typeDeCuisine(['Wine Bar', 'Bar']), TypeCuisine.barAVin);
      expect(typeDeCuisine(['Restaurant']), isNull);
    });

    test('chacun a son nom', () {
      for (final type in TypeCuisine.values) {
        expect(type.libelle, isNotEmpty);
      }
    });
  });

  group('l’onglet Listes', () {
    final visites = [
      for (final (id, ville, type) in [
        ('a', 'Liège', 'Brasserie'),
        ('b', 'Liège', 'Pizzeria'),
        ('c', 'Namur', 'Brasserie'),
      ])
        VisiteProfil(
          restaurantId: id,
          nom: id,
          ville: ville,
          categories: [type],
          latitude: 50.6,
          longitude: 5.5,
          dateVisite: DateTime(2026, 12),
        ),
    ];

    test('ses images ne se cherchent qu’à son ouverture', () async {
      final service = _Service();
      final donnees = ListesDuProfil(
        service: service,
        profilId: 'moi',
        estMonProfil: true,
      );
      await donnees.charger();
      await donnees.visitesLues(visites);
      expect(donnees.charge, isTrue);
      expect(donnees.villes!.map((v) => v.ville), ['Liège', 'Namur']);
      expect(donnees.cuisines.first.type, TypeCuisine.brasserie);
      expect(service.demandes, isEmpty);

      await donnees.ouvrir();
      // Mes adresses en une fois, celles d'une liste de Léa à part.
      expect(service.demandes.keys, {'moi', 'lea'});
      expect(service.demandes['moi'], {'a', 'b', 'c', 'garde'});
      // La liste de Léa, épinglée : à part des miennes.
      expect(donnees.listes, isEmpty);
      expect(donnees.couverture(donnees.epinglees.single), ['photo-lea-x']);
      donnees.dispose();
    });

    test('une panne des images laisse les listes', () async {
      final donnees = ListesDuProfil(
        service: _Service(panne: true),
        profilId: 'moi',
        estMonProfil: true,
      );
      await donnees.charger();
      await donnees.visitesLues(visites);
      await donnees.ouvrir();
      expect(donnees.epinglees, hasLength(1));
      donnees.dispose();
    });
  });
}

class _Service extends ListeServiceSimule {
  _Service({this.panne = false});

  final bool panne;
  final demandes = <String, Set<String>>{};

  @override
  Future<List<ListeRestaurants>> listesEnregistrees() async => const [
    ListeRestaurants(
      id: 'l',
      auteurId: 'lea',
      auteurPseudo: 'léa',
      nom: 'À Gand',
      publique: true,
      restaurants: [
        RestaurantDeListe(restaurantId: 'x', nom: 'x', ville: 'Gand'),
      ],
    ),
  ];

  @override
  Future<List<RestaurantDeListe>> enregistrement() async => [_r('garde')];

  @override
  Future<Map<String, AdresseDeListe>> adresses(
    String profilId,
    Iterable<String> restaurants,
  ) async {
    if (panne) throw Exception('réseau');
    demandes[profilId] = restaurants.toSet();
    return {for (final r in restaurants) r: _a(r, photo: 'photo-$profilId-$r')};
  }
}
