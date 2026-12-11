import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

LieuCarte _lieu({
  int amis = 0,
  int visites = 0,
  bool moi = false,
  bool envie = false,
  String? ami,
}) => LieuCarte(
  restaurantId: 'r1',
  nom: 'Como en Casa',
  ville: 'Liège',
  adresse: 'Rue Hors-Château 76',
  latitude: 50.6471,
  longitude: 5.5802,
  categories: const ['Vegan and Vegetarian Restaurant'],
  amis: amis,
  visites: visites,
  visiteParMoi: moi,
  estEnvie: envie,
  amiPseudo: ami,
);

void main() {
  test('résumé des visites : des noms, jamais un chiffre seul', () {
    expect(
      _lieu(amis: 1, visites: 1, ami: 'Emma').resumeVisites,
      'Emma y est allé',
    );
    expect(
      _lieu(amis: 3, visites: 5, ami: 'Emma').resumeVisites,
      'Emma et 2 autres y sont allés',
    );
    expect(_lieu(visites: 1, moi: true).resumeVisites, 'Vous y êtes allé');
    expect(
      _lieu(amis: 1, visites: 2, moi: true, ami: 'Emma').resumeVisites,
      'Emma et vous y êtes allés',
    );
    expect(_lieu(envie: true).resumeVisites, 'Dans vos envies');
  });

  test('du réseau = visité ou mis en envie ; sinon simple point', () {
    expect(_lieu(visites: 1, moi: true).duReseau, isTrue);
    expect(_lieu(envie: true).duReseau, isTrue);
    expect(_lieu().duReseau, isFalse);
  });

  test('ami en avant et « +N »', () {
    final ami = _lieu(amis: 3, visites: 4, ami: 'Thomas').amiEnAvant;
    expect(ami?.pseudo, 'Thomas');
    expect(ami?.autres, 2);
    expect(_lieu(visites: 1, moi: true).amiEnAvant, isNull);
  });

  test('clé : l\'identifiant Tabl, ou celui de l\'annuaire', () {
    expect(_lieu().cle, 'r1');
    const annuaire = LieuCarte(
      fsqPlaceId: 'abc',
      nom: 'X',
      ville: 'Liège',
      latitude: 0,
      longitude: 0,
    );
    expect(annuaire.cle, 'fsq:abc');
  });

  test('copie : entrée dans Tabl, envie changée', () {
    const annuaire = LieuCarte(
      fsqPlaceId: 'abc',
      nom: 'X',
      ville: 'Liège',
      latitude: 0,
      longitude: 0,
    );
    final copie = annuaire.copierAvec(restaurantId: 'r9', estEnvie: true);
    expect(copie.cle, 'r9');
    expect(copie.duReseau, isTrue);
  });

  test(
    'GeoJSON : longitude puis latitude, et ce qu\'il faut pour le marqueur',
    () {
      final json =
          jsonDecode(geojsonLieux([_lieu(amis: 3, visites: 4, ami: 'Emma')]))
              as Map<String, dynamic>;
      final point = (json['features'] as List).single as Map<String, dynamic>;
      expect(point['geometry'], {
        'type': 'Point',
        'coordinates': [5.5802, 50.6471],
      });
      // La couleur de mon cercle ; sans ressenti, pas de note.
      expect(point['properties'], {'cle': 'r1', 'teinte': 'cercle'});
    },
  );

  test('GeoJSON : la couleur de la tuile, l’anneau « j’y suis allé », et '
      'la note pour la pastille', () {
    const lieu = LieuCarte(
      restaurantId: 'r1',
      nom: 'Bibo',
      ville: 'Liège',
      latitude: 50.6471,
      longitude: 5.5802,
      amis: 2,
      amisQuiReviennent: 1,
      ressentis: ['😍', '😍'],
    );
    Map<String, dynamic> proprietes(LieuCarte l) =>
        ((jsonDecode(geojsonLieux([l])) as Map<String, dynamic>)['features']
                    as List)
                .single['properties']
            as Map<String, dynamic>;
    // 😍 vaut 4, comme la note d'un moment : bien, sans plus.
    expect(proprietes(lieu), {
      'cle': 'r1',
      'teinte': 'cercle',
      'etiquette': '★ 4,0',
    });
    // 🤩 vaut 5 : très bien noté ; et j'y suis allé, un anneau en plus.
    expect(
      proprietes(
        const LieuCarte(
          restaurantId: 'r1',
          nom: 'Bibo',
          ville: 'Liège',
          latitude: 50.6471,
          longitude: 5.5802,
          amis: 2,
          ressentis: ['🤩', '😍'],
          visiteParMoi: true,
        ),
      ),
      {
        'cle': 'r1',
        'teinte': 'tresBienNote',
        'etiquette': '★ 4,5',
        'moi': true,
      },
    );
  });

  test('GeoJSON : le lieu dont la feuille est ouverte est marqué', () {
    final json =
        jsonDecode(geojsonLieux([_lieu(amis: 1)], cleChoisie: 'r1'))
            as Map<String, dynamic>;
    final point = (json['features'] as List).single as Map<String, dynamic>;
    expect((point['properties'] as Map)['choisi'], isTrue);
  });
  group('GeoJSON du choix d\'un restaurant', () {
    Map<String, dynamic> lire(String json) =>
        jsonDecode(json) as Map<String, dynamic>;
    List<Map<String, dynamic>> points(String json) =>
        (lire(json)['features'] as List).cast<Map<String, dynamic>>();

    test('un lieu sans position (chez quelqu\'un) n\'est jamais dessiné', () {
      const bibo = LieuRestaurant(
        restaurantId: 'r1',
        nom: 'Bibo',
        ville: 'Liège',
        latitude: 50.6471,
        longitude: 5.5802,
      );
      const chezLea = LieuRestaurant.chezQuelquun(
        hoteId: 'lea',
        hotePseudo: 'lea',
      );
      final dessines = points(geojsonChoixLieux([bibo, chezLea]));
      expect(dessines, hasLength(1));
      expect(dessines.single['geometry'], {
        'type': 'Point',
        'coordinates': [5.5802, 50.6471],
      });
      // La teinte de la charte, et le nom (pas une note).
      expect(dessines.single['properties'], {
        'cle': 'r1',
        'teinte': 'choix',
        'nom': 'Bibo',
      });
    });

    test('les endroits des photos : des repères à part, sans clé', () {
      final dessines = points(
        geojsonChoixLieux(
          const [],
          reperes: const [(latitude: 50.64, longitude: 5.57)],
        ),
      );
      expect(dessines.single['properties'], {'repere': true});
      expect((dessines.single['geometry'] as Map)['coordinates'], [
        5.57,
        50.64,
      ]);
    });

    test('un groupe de la base : une bulle chiffrée, sans nom', () {
      final dessines = points(
        geojsonChoixLieux(
          const [],
          groupes: const [(latitude: 50.645, longitude: 5.573, nombre: 14)],
        ),
      );
      expect(dessines.single['properties'], {'nombre': 14, 'teinte': 'choix'});
      expect((dessines.single['geometry'] as Map)['coordinates'], [
        5.573,
        50.645,
      ]);
    });

    test('le restaurant choisi est marqué', () {
      const bibo = LieuRestaurant(
        restaurantId: 'r1',
        nom: 'Bibo',
        ville: 'Liège',
        latitude: 50.6471,
        longitude: 5.5802,
      );
      final dessines = points(geojsonChoixLieux([bibo], cleChoisie: 'r1'));
      expect((dessines.single['properties'] as Map)['choisi'], isTrue);
    });
  });
}
