import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

LieuCarte _lieu(
  String nom, {
  int amis = 1,
  int revenants = 0,
  int coupsDeCoeur = 0,
  List<String> ressentis = const [],
  List<String> visages = const ['Emma'],
  DateTime? derniere,
  String ville = 'Liège',
  double latitude = 50.64,
  double longitude = 5.57,
}) => LieuCarte(
  restaurantId: nom,
  nom: nom,
  ville: ville,
  latitude: latitude,
  longitude: longitude,
  amis: amis,
  visites: amis + revenants,
  coupsDeCoeur: coupsDeCoeur,
  amisQuiReviennent: revenants,
  ressentis: ressentis,
  derniereVisite: derniere,
  visages: [for (final v in visages) (pseudo: v, photoUrl: null)],
);

void main() {
  final maintenant = DateTime(2026, 10, 27, 12);

  test('la note sur 5 vient des ressentis, calculée par l\'app', () {
    // La note de chaque moment : 😞 1, 😕 2, 🙂 3, 😍 4, 🤩 5.
    expect(noteSurCinq(['😍', '🙂']), 3.5);
    expect(noteSurCinq(['🤩']), 5);
    expect(noteSurCinq(['😞']), 1);
    expect(noteSurCinq(['😕']), 2);
    expect(noteSurCinq(['😞', '😕', '😍']), closeTo(7 / 3, 1e-9));
    expect(noteSurCinq([]), isNull);
    expect(noteSurCinq(['?']), isNull);
    expect(noteLisible(4.25), '4,3');
  });

  test('« il y a » : jours, semaines, mois, années', () {
    expect(ilYA(DateTime(2026, 10, 27), maintenant), 'aujourd\'hui');
    expect(ilYA(DateTime(2026, 10, 26), maintenant), 'hier');
    expect(ilYA(DateTime(2026, 10, 24), maintenant), 'il y a 3 jours');
    expect(ilYA(DateTime(2026, 10, 6), maintenant), 'il y a 3 semaines');
    expect(ilYA(DateTime(2026, 6, 27), maintenant), 'il y a 4 mois');
    expect(ilYA(DateTime(2024, 10, 1), maintenant), 'il y a 2 ans');
  });

  test('la note d\'un lieu : celle de l\'année, sinon toutes années', () {
    LieuCarte note(List<String> ressentis, List<DateTime?> dates) => LieuCarte(
      nom: 'A',
      ville: 'Liège',
      latitude: 50.6,
      longitude: 5.5,
      ressentis: ressentis,
      datesRessentis: dates,
    );
    ({double note, String titre})? lire(LieuCarte l) =>
        noteLieu(l, maintenant: maintenant);

    expect(
      lire(
        note(
          ['🤩', '😍', '😞'],
          [DateTime(2026, 9, 1), DateTime(2026, 1, 1), DateTime(2025, 12, 31)],
        ),
      ),
      (note: 4.5, titre: 'Note 2026'),
    );
    // Rien cette année, ou une base qui ne dit pas les dates.
    expect(
      lire(note(['😍', '🙂'], [DateTime(2025, 3, 1), DateTime(2024, 3, 1)])),
      (note: 3.5, titre: 'Note'),
    );
    expect(lire(note(['😍', '🙂'], const [])), (note: 3.5, titre: 'Note'));
    expect(lire(note(const [], const [])), isNull);
  });

  test('qui y est allé : combien de proches, sinon pourquoi elle est là', () {
    expect(quiYEstAlle(_lieu('A')), '1 proche');
    expect(quiYEstAlle(_lieu('A', amis: 12)), '12 proches');
    LieuCarte aMoi({bool moi = false}) => LieuCarte(
      nom: 'A',
      ville: 'Liège',
      latitude: 50.6,
      longitude: 5.5,
      visiteParMoi: moi,
      estEnvie: !moi,
    );
    expect(quiYEstAlle(aMoi(moi: true)), 'Vous y êtes allé');
    expect(quiYEstAlle(aMoi()), 'Dans vos envies');
  });

  test('sous le nom : la cuisine, le quartier et la distance', () {
    const l = LieuCarte(
      nom: 'A',
      ville: 'Liège',
      quartier: 'Le Carré',
      latitude: 50.6,
      longitude: 5.5,
      categories: ['Italian Restaurant'],
      amis: 1,
    );
    expect(sousLeNom(l, metres: 150), 'Italien · Le Carré · 150 m');
    expect(sousLeNom(l), 'Italien · Le Carré');
    // Plus court sur une tuile ; trop loin, la distance se tait.
    expect(sousLeNomDUneTuile(l, metres: 150), 'Italien · 150 m');
    expect(sousLeNomDUneTuile(l, metres: 90000), 'Italien');
    expect(sousLeNom(_lieu('Bibo')), 'Liège');
  });

  test('les tris', () {
    final lieux = [
      _lieu('Ancien', derniere: DateTime(2026, 1, 1), amis: 5),
      _lieu('Récent', derniere: DateTime(2026, 10, 1), ressentis: ['😐']),
      _lieu('Fidèle', revenants: 2, ressentis: ['😍', '😍']),
      _lieu('Loin', latitude: 48.86, longitude: 2.35),
    ];
    String premier(TriCercle tri) => trierLieux(
      lieux,
      tri,
      position: (latitude: 48.85, longitude: 2.34),
    ).first.nom;

    expect(premier(TriCercle.recents), 'Récent');
    expect(premier(TriCercle.ilsYRetournent), 'Fidèle');
    expect(premier(TriCercle.mieuxNotes), 'Fidèle');
    expect(premier(TriCercle.plusProches), 'Loin');
    expect(premier(TriCercle.plusConnus), 'Ancien');
  });

  test('les villes du cercle, et celle qu\'on regarde', () {
    final villes = villesDuCercle([
      _lieu('A'),
      _lieu('B', ville: 'liège'),
      _lieu('C', ville: 'Paris', latitude: 48.86, longitude: 2.35),
      _lieu('D', ville: ''),
    ]);

    expect(
      [for (final v in villes) (v.nom, v.compte)],
      [('Liège', 2), ('Paris', 1)],
    );
    expect(villeRegardee(villes, 50.63, 5.58)?.nom, 'Liège');
    expect(villeRegardee(villes, 45.0, 10.0), isNull);
  });

  test('la période : jusqu\'où remonter', () {
    expect(PeriodeCarte.troisMois.depuis(maintenant), DateTime(2026, 7, 27));
    expect(PeriodeCarte.unAn.depuis(maintenant), DateTime(2025, 10, 27));
    expect(PeriodeCarte.tout.depuis(maintenant), isNull);
  });

  group('les adresses de l\'Explorer', () {
    test('leur couleur : abonnements, très bien notés, réseau étendu ; '
        'l’anneau « j’y suis allé » se combine avec chacune', () {
      expect(teinteLieu(_lieu('A')), TeinteLieu.cercle);
      expect(anneauMoi(_lieu('A')), isFalse);
      LieuCarte lieu({
        int amis = 3,
        int etendus = 0,
        List<String> ressentis = const [],
        bool moi = false,
      }) => LieuCarte(
        nom: 'A',
        ville: 'Liège',
        latitude: 50.6,
        longitude: 5.5,
        amis: amis,
        etendus: etendus,
        ressentis: ressentis,
        visiteParMoi: moi,
      );

      // Très bien noté par mes abonnements (4,5 et plus : 🤩 vaut 5,
      // 😍 4)…
      final adore = lieu(ressentis: ['🤩', '😍']);
      expect(teinteLieu(adore), TeinteLieu.tresBienNote);
      expect(teinteLieu(lieu(ressentis: ['😍'])), TeinteLieu.cercle);
      // … et où je suis allé : les deux se voient.
      final adoreEtMoi = lieu(ressentis: ['🤩'], moi: true);
      expect(teinteLieu(adoreEtMoi), TeinteLieu.tresBienNote);
      expect(anneauMoi(adoreEtMoi), isTrue);
      expect(anneauMoi(lieu(moi: true)), isTrue);
      // Le seul réseau étendu, avec ou sans moi.
      final etendu = lieu(amis: 0, etendus: 2);
      expect(teinteLieu(etendu), TeinteLieu.etendu);
      expect(anneauMoi(lieu(amis: 0, etendus: 2, moi: true)), isTrue);
      // Moi seul (mes adresses) : ma couleur, sans anneau en plus.
      final seul = lieu(amis: 0, moi: true);
      expect(teinteLieu(seul), TeinteLieu.vous);
      expect(anneauMoi(seul), isFalse);
    });

    test('dans la recherche : qui y va, la cuisine, la ville', () {
      expect(
        resumeRecherche(_lieu('A', amis: 4, revenants: 2)),
        '2 proches y retournent · Liège',
      );
      expect(resumeRecherche(_lieu('A', amis: 1)), '1 proche · Liège');
      expect(cuisineOuLieu(_lieu('A')), 'Liège');
      expect(distanceSurTuile(null), isNull);
      expect(distanceSurTuile(80000), isNull);
      expect(distanceSurTuile(50), isNotNull);
    });
  });

  group('après une recherche, la zone où se rendre', () {
    // Une rue de Liège, environ 1 km de côté, où personne n'est allé.
    const rue = ZoneCarte(sud: 50.632, nord: 50.648, ouest: 5.562, est: 5.578);

    test('telle quelle quand on y trouve déjà une adresse', () {
      final zone = zoneAvecDesLieux(rue, [_lieu('Bibo')]);
      expect(zone, same(rue));
    });

    test('vide : élargie autour du même point jusqu\'aux 3 adresses les '
        'plus proches, pas au-delà', () {
      final lieux = [
        _lieu('À 2 km', latitude: 50.658, longitude: 5.57),
        _lieu('À 3 km', latitude: 50.613, longitude: 5.57),
        _lieu('À 4 km', latitude: 50.64, longitude: 5.627),
        _lieu('À 9 km', latitude: 50.72, longitude: 5.57),
      ];
      final zone = zoneAvecDesLieux(rue, lieux);
      expect(
        [
          for (final l in lieux)
            if (zone.contient(l.latitude, l.longitude)) l.nom,
        ],
        ['À 2 km', 'À 3 km', 'À 4 km'],
      );
      // Toujours centrée sur la rue cherchée.
      expect((zone.sud + zone.nord) / 2, closeTo(50.64, 1e-9));
      expect((zone.ouest + zone.est) / 2, closeTo(5.57, 1e-9));
    });

    test('telle quelle quand rien n\'est assez proche (la ville d\'à '
        'côté ne compte pas)', () {
      final namur = _lieu('Namur', latitude: 50.46, longitude: 4.87);
      expect(zoneAvecDesLieux(rue, [namur]), same(rue));
      expect(zoneAvecDesLieux(rue, const []), same(rue));
    });
  });

  group('le réseau étendu', () {
    LieuCarte etendue({List<String> visages = const [], int personnes = 3}) =>
        LieuCarte(
          restaurantId: 'e',
          nom: 'Le Thème',
          ville: 'Liège',
          latitude: 50.64,
          longitude: 5.57,
          etendus: personnes,
          ressentis: visages.isEmpty ? const [] : const ['😍'],
          visages: [for (final v in visages) (pseudo: v, photoUrl: null)],
        );

    test('des comptes privés : un nombre, sans visage ni note', () {
      final l = etendue();
      expect(l.duReseauEtendu, isTrue);
      expect(quiYEstAlle(l), '3 personnes');
      expect(quiYEstAlle(etendue(personnes: 1)), '1 personne');
      expect(noteLieu(l), isNull);
    });

    test('un compte public : sa tête et sa note, les autres en nombre', () {
      final l = etendue(visages: ['Léa']);
      expect(quiYEstAlle(l), '3 personnes');
      expect(noteLieu(l)?.note, 4);
    });

    test('sa teinte, plus discrète, et « Réseau étendu » sous son nom', () {
      final l = etendue();
      expect(teinteLieu(l), TeinteLieu.etendu);
      expect(sousLeNom(l, metres: 150), 'Réseau étendu · Liège · 150 m');
      expect(sousLeNomDUneTuile(l, metres: 150), 'Réseau étendu · 150 m');
      expect(resumeRecherche(l), 'Réseau étendu · Liège');
      expect(sousLeNomDUneTuile(_lieu('Bibo')), 'Liège');
    });

    test('sur la carte : un point à part', () {
      final json = geojsonLieux([etendue(), _lieu('Bibo')]);
      expect(json, contains('"teinte":"etendu"'));
      expect(json, contains('"teinte":"cercle"'));
    });
  });

  test('une zone : contenue, élargie sans sortir de la Terre', () {
    const liege = ZoneCarte(sud: 50.6, ouest: 5.5, nord: 50.7, est: 5.7);
    final large = liege.elargie(0.5);
    expect(large.contientZone(liege), isTrue);
    expect(liege.contientZone(large), isFalse);
    expect(large.sud, closeTo(50.55, 1e-9));
    expect(large.est, closeTo(5.8, 1e-9));
    final monde = ZoneCarte.monde.elargie(1);
    expect(
      (monde.sud, monde.nord, monde.ouest, monde.est),
      (-90, 90, -180, 180),
    );
  });

  group('zoneDesLieux (une liste sur la carte)', () {
    test('tous ses restaurants, de Liège à Santorin', () {
      final zone = zoneDesLieux([
        _lieu('Bibo'),
        _lieu('Kamari', latitude: 36.38, longitude: 25.48),
      ])!;
      expect(zone.contient(50.64, 5.57), isTrue);
      expect(zone.contient(36.38, 25.48), isTrue);
    });

    test('un seul restaurant : un quartier autour, pas le zoom maximal', () {
      final zone = zoneDesLieux([_lieu('Bibo')])!;
      expect(zone.nord - zone.sud, greaterThan(0.01));
      expect(zone.est - zone.ouest, greaterThan(0.01));
      expect(zone.contient(50.64, 5.57), isTrue);
    });

    test('aucun restaurant situé : rien à cadrer', () {
      expect(zoneDesLieux(const []), isNull);
    });
  });

  group('zoomPourVoir (la vue de départ d’une carte)', () {
    test('une ville : de près ; de Liège à Santorin : de loin', () {
      const liege = ZoneCarte(sud: 50.60, ouest: 5.50, nord: 50.68, est: 5.65);
      const europe = ZoneCarte(sud: 36.3, ouest: 5.5, nord: 50.7, est: 25.5);
      final ville = zoomPourVoir(liege, largeur: 350, hauteur: 400);
      final loin = zoomPourVoir(europe, largeur: 350, hauteur: 400);
      expect(ville, inInclusiveRange(10.5, 12.5));
      expect(loin, inInclusiveRange(2.5, 4.5));
    });

    test('un seul restaurant : jamais plus près que zoomMax', () {
      const point = ZoneCarte(
        sud: 50.64,
        ouest: 5.57,
        nord: 50.6401,
        est: 5.5701,
      );
      expect(zoomPourVoir(point, largeur: 350, hauteur: 400), 14);
    });
  });
}
