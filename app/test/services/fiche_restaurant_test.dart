import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

SouvenirFeed _moment(
  String id,
  String auteur,
  DateTime date, {
  Emotion? emotion = Emotion.coupDeCoeur,
  bool moi = false,
  Map<String, int> notes = const {},
}) => SouvenirFeed(
  id: id,
  photoUrl: null,
  legende: null,
  restaurantNom: 'Bibo',
  ville: 'Liège',
  moment: 'soir',
  dateVisite: date,
  auteurPseudo: moi ? 'clem' : auteur,
  auteurId: moi ? 'moi' : auteur,
  nombreReactions: 0,
  nombreCommentaires: 0,
  emotion: emotion,
  estAMoi: moi,
  notes: notes,
);

void main() {
  final maintenant = DateTime(2026, 11, 30);

  group('la note', () {
    test('celle de l\'année, et toutes années à côté', () {
      final r = resumerFiche([
        _moment(
          '3',
          'Emma',
          DateTime(2026, 6, 1),
          emotion: Emotion.inoubliable,
        ),
        _moment('2', 'Emma', DateTime(2025, 3, 1), emotion: Emotion.bof),
        _moment('1', 'Thomas', DateTime(2026, 5, 1)),
        // Les miens ne comptent pas dans la note.
        _moment(
          '4',
          '',
          DateTime(2026, 8, 21),
          moi: true,
          emotion: Emotion.decu,
        ),
      ], maintenant: maintenant);

      // 2026 : 🤩 5 et 😍 4 ; toutes années : 5, 4 et 😕 2.
      expect(r.note, (
        titre: 'Note 2026',
        note: '4,5',
        autre: 'Toutes années 3,7 · 3 avis',
      ));
    });

    test('tous les avis de l\'année : leur nombre seul', () {
      final r = resumerFiche([
        _moment('1', 'Emma', DateTime(2026, 6, 1)),
      ], maintenant: maintenant);
      expect(r.note, (titre: 'Note 2026', note: '4,0', autre: '1 avis'));
    });

    test('aucun avis cette année : toutes années', () {
      final r = resumerFiche([
        _moment('1', 'Emma', DateTime(2024, 6, 1)),
        _moment('2', 'Lou', DateTime(2025, 6, 1), emotion: Emotion.inoubliable),
      ], maintenant: maintenant);
      expect(r.note, (titre: 'Note', note: '4,5', autre: '2 avis'));
    });

    test('aucun ressenti de mes proches : pas de note', () {
      final r = resumerFiche([
        _moment('1', 'Emma', DateTime(2026, 6, 1), emotion: null),
        _moment('2', '', DateTime(2026, 6, 2), moi: true),
      ], maintenant: maintenant);
      expect(r.note, isNull);
    });
  });

  test('les cinq catégories : moyennées, seulement celles notées', () {
    final r = resumerFiche([
      _moment(
        '1',
        'Emma',
        DateTime(2026, 6, 1),
        notes: {'cuisine': 5, 'service': 4, 'qualite_prix': 3},
      ),
      _moment(
        '2',
        'Lou',
        DateTime(2026, 7, 1),
        notes: {'cuisine': 4, 'service': 5, 'lieu': 4, 'presentation': 2},
      ),
      // Une autre année : hors de la note de 2026, hors des catégories.
      _moment('3', 'Lou', DateTime(2024, 7, 1), notes: {'ambiance': 1}),
    ], maintenant: maintenant);

    expect(r.categories, [
      (libelle: 'Cuisine', note: '4,5'),
      (libelle: 'Service', note: '4,5'),
      (libelle: 'Lieu', note: '4,0'),
      (libelle: 'Qualité-prix', note: '3,0'),
    ]);
  });

  test('ce qui ressort : chacun sa ligne, jamais regroupées', () {
    final r = resumerFiche([
      _moment(
        '1',
        'Mathieu',
        DateTime(2026, 11, 5),
        notes: {'cuisine': 5, 'plat:Côte de porc': 5, 'plat:Parking': 2},
      ),
      _moment(
        '2',
        'Sarah',
        DateTime(2025, 11, 2),
        notes: {'plat:Côtes de porc': 4, 'plat:Pas noté': 0},
      ),
      _moment(
        '3',
        '',
        DateTime(2026, 9, 1),
        moi: true,
        notes: {'plat:Côte de porc': 3},
      ),
    ], maintenant: maintenant);

    expect(r.plats, [
      (
        auteurId: 'Mathieu',
        pseudo: 'Mathieu',
        photoUrl: null,
        quand: 'nov. 2026',
        plat: 'Côte de porc',
        note: '5',
      ),
      (
        auteurId: 'Mathieu',
        pseudo: 'Mathieu',
        photoUrl: null,
        quand: 'nov. 2026',
        plat: 'Parking',
        note: '2',
      ),
      (
        auteurId: null,
        pseudo: 'Vous',
        photoUrl: null,
        quand: 'sept. 2026',
        plat: 'Côte de porc',
        note: '3',
      ),
      (
        auteurId: 'Sarah',
        pseudo: 'Sarah',
        photoUrl: null,
        quand: 'nov. 2025',
        plat: 'Côtes de porc',
        note: '4',
      ),
    ]);
    expect(libelleToutLeRessort(r.plats.length), 'Voir les 4');
  });

  test('les dernières visites : cinq, la plus récente à droite', () {
    final r = resumerFiche([
      for (var mois = 1; mois <= 6; mois++)
        _moment('m$mois', 'Ami$mois', DateTime(2026, mois, 10)),
      _moment('vieux', 'Lou', DateTime(2025, 12, 1), emotion: null),
      _moment('moi', '', DateTime(2026, 11, 21), moi: true),
    ], maintenant: maintenant);

    expect(
      [for (final v in r.visites) v.pseudo],
      ['Ami3', 'Ami4', 'Ami5', 'Ami6', 'Vous'],
    );
    expect(
      [for (final v in r.visites) v.quand],
      ['mars', 'avr.', 'mai', 'juin', 'il y a 9 j'],
    );
    expect(
      [for (final v in r.visites) v.derniere],
      [false, false, false, false, true],
    );
    expect(r.visites.first.note, '4');
  });

  test('quand une visite a eu lieu', () {
    String quand(DateTime d, {bool derniere = false}) =>
        quandVisite(d, maintenant, derniere: derniere);
    expect(quand(DateTime(2026, 11, 30), derniere: true), 'aujourd\'hui');
    expect(quand(DateTime(2026, 11, 29), derniere: true), 'hier');
    expect(quand(DateTime(2026, 11, 21), derniere: true), 'il y a 9 j');
    expect(quand(DateTime(2026, 11, 1), derniere: true), 'nov.');
    expect(quand(DateTime(2026, 11, 21)), 'nov.');
    expect(quand(DateTime(2025, 9, 1)), '2025');
  });

  test('la tendance : les trois dernières face aux précédentes', () {
    expect(tendanceVisites([4, 4, 4]), isNull);
    expect(tendanceVisites([3, 3, 4, 4, 5]), (texte: 'En forme', hausse: true));
    expect(tendanceVisites([5, 5, 4, 3, 4]), (
      texte: 'En baisse',
      hausse: false,
    ));
    expect(tendanceVisites([4, 4, 4, 5]), isNull);
  });

  group('le classement', () {
    test('« Ici, c\'est chez Emma », et moi plus loin', () {
      final r = resumerFiche([
        for (var i = 0; i < 3; i++)
          _moment('e$i', 'Emma', DateTime(2024 + i, 3, 1)),
        for (var i = 0; i < 2; i++)
          _moment('t$i', 'Thomas', DateTime(2025, 4 + i, 1)),
        for (final nom in ['A', 'B', 'C', 'D'])
          _moment(nom, nom, DateTime(2026, 1, 1)),
        _moment('moi', '', DateTime(2026, 11, 13), moi: true),
      ], maintenant: maintenant);

      final classement = r.classement!;
      expect(classement.titre, 'Ici, c\'est chez Emma');
      expect(classement.detail, '3 visites depuis 2024');
      expect(
        [for (final rang in classement.rangs) rang.pseudo],
        ['Emma', 'Thomas', 'A', 'B', 'C', 'Vous'],
      );
      final premier = classement.rangs.first;
      expect(premier.premier, isTrue);
      expect(premier.detail, 'depuis 2024');
      expect(premier.fois, 3);
      final moi = classement.rangs.last;
      expect(moi.rang, '7');
      expect(moi.moi, isTrue);
      expect(moi.id, isNull);
      expect(moi.detail, 'la dernière le 13 novembre');
    });

    test('chez vous', () {
      final r = resumerFiche([
        _moment('1', '', DateTime(2025, 1, 1), moi: true),
        _moment('2', '', DateTime(2026, 2, 1), moi: true),
        _moment('3', 'Emma', DateTime(2026, 3, 1)),
      ], maintenant: maintenant);
      expect(r.classement?.titre, 'Ici, c\'est chez vous');
      expect(r.classement?.detail, '2 visites depuis 2025');
    });

    test('personne n\'y est allé deux fois : pas de classement', () {
      final r = resumerFiche([
        _moment('1', 'Emma', DateTime(2026, 3, 1)),
        _moment('2', 'Lou', DateTime(2026, 4, 1)),
      ], maintenant: maintenant);
      expect(r.classement, isNull);
    });
  });

  test('les proches qui y sont allés', () {
    final r = resumerFiche([
      _moment('1', 'Emma', DateTime(2026, 3, 1)),
      _moment('2', 'Emma', DateTime(2026, 4, 1)),
      _moment('3', 'Lou', DateTime(2026, 4, 1)),
      _moment('4', '', DateTime(2026, 4, 1), moi: true),
    ], maintenant: maintenant);

    expect([for (final p in r.connaissent) p.pseudo], ['Emma', 'Lou']);
    expect([for (final p in r.yRetournent) p.pseudo], ['Emma']);
    expect(prochesFiche(r), (
      titre: '2 proches y sont allés',
      detail: 'dont 1 habitué',
    ));
    expect(r.mesFois, 1);
    expect(r.estVide, isFalse);
  });

  test('le haut du menu, tiré du sous-titre', () {
    expect(lieuFiche('Végétarien · Rue Hors-Château 76, Liège'), (
      genre: 'Végétarien · Liège',
      adresse: 'Rue Hors-Château 76, Liège',
      ville: 'Liège',
    ));
    expect(lieuFiche('Liège'), (genre: '', adresse: 'Liège', ville: ''));
    expect(lieuFiche(''), (genre: '', adresse: '', ville: ''));
  });
}
