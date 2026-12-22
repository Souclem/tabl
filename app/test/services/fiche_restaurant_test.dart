import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

SouvenirFeed _moment(
  String id,
  String auteur,
  DateTime date, {
  Emotion? emotion = Emotion.coupDeCoeur,
  bool moi = false,
  bool souvenir = false,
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
  estSouvenir: souvenir,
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

    test('aucun ressenti de mes proches : la mienne, dite comme telle', () {
      final r = resumerFiche([
        _moment('1', 'Emma', DateTime(2026, 6, 1), emotion: null),
        _moment('2', '', DateTime(2026, 6, 2), moi: true),
        _moment('3', '', DateTime(2025, 6, 2), moi: true),
      ], maintenant: maintenant);
      expect(r.note, (titre: 'Votre note', note: '4,0', autre: '2 visites'));
    });

    test('un seul avis de proche suffit : la mienne n\'y compte plus', () {
      final r = resumerFiche([
        _moment('1', 'Emma', DateTime(2026, 6, 1), emotion: Emotion.decu),
        _moment('2', '', DateTime(2026, 6, 2), moi: true),
      ], maintenant: maintenant);
      expect(r.note, (titre: 'Note 2026', note: '1,0', autre: '1 avis'));
    });

    test('aucun ressenti du tout : pas de note', () {
      final r = resumerFiche([
        _moment('1', '', DateTime(2026, 6, 1), emotion: null, moi: true),
      ], maintenant: maintenant);
      expect(r.note, isNull);
      expect(r.sansNotes, isTrue);
    });

    test('une seule visite n\'est pas une liste de visites', () {
      ResumeFiche r(int n) => resumerFiche([
        for (var i = 0; i < n; i++) _moment('$i', 'Emma', DateTime(2026, 6, 1)),
      ], maintenant: maintenant);
      expect(r(1).montrerVisites, isFalse);
      expect(r(2).montrerVisites, isTrue);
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
    expect(libelleToutLeRessort(1), isNull);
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
      ['Vous', 'Ami6', 'Ami5', 'Ami4', 'Ami3'],
    );
    expect(
      [for (final v in r.visites) v.quand],
      ['nov. 26', 'juin 26', 'mai 26', 'avr. 26', 'mars 26'],
    );
    expect(r.visites.last.note, '4');
  });

  test('sous une visite : le mois et l’année sur deux chiffres', () {
    expect(quandVisite(DateTime(2026, 11, 21)), 'nov. 26');
    expect(quandVisite(DateTime(2025, 9, 1)), 'sept. 25');
    expect(quandVisite(DateTime(2009, 3, 1)), 'mars 09');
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
    test('le plus fidèle est chez lui, et moi plus loin', () {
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
      expect(classement.roi, (
        pseudo: 'Emma',
        photoUrl: null,
        detail: 'depuis 2024',
        fois: 3,
      ));
      expect(
        [for (final rang in classement.rangs) rang.pseudo],
        ['Emma', 'Thomas', 'A', 'B', 'C', 'Vous'],
      );
      expect(classement.rangs.first.premier, isTrue);
      expect(classement.rangs.first.fois, 3);
      final moi = classement.rangs.last;
      expect(moi.moi, isTrue);
      expect(moi.id, isNull);
      // On ne sait pas où chacun en est dans l'app : rien n'est dit.
      expect(moi.place, isNull);
      expect(classement.maPlace, isNull);
      expect(r.maDerniere, DateTime(2026, 11, 13));
    });

    test('un souvenir ajouté après coup n\'ouvre pas les réponses', () {
      final souvenirSeul = resumerFiche([
        _moment('s', '', DateTime(2025, 3, 1), moi: true, souvenir: true),
      ], maintenant: DateTime(2026, 12, 3));
      expect(souvenirSeul.maDerniere, isNull);
      final avecMoment = resumerFiche([
        _moment('s', '', DateTime(2026, 11, 20), moi: true, souvenir: true),
        _moment('m', '', DateTime(2026, 10, 2), moi: true),
      ], maintenant: DateTime(2026, 12, 3));
      expect(avecMoment.maDerniere, DateTime(2026, 10, 2));
    });

    test('chez vous', () {
      final r = resumerFiche([
        _moment('1', '', DateTime(2025, 1, 1), moi: true),
        _moment('2', '', DateTime(2026, 2, 1), moi: true),
        _moment('3', 'Emma', DateTime(2026, 3, 1)),
      ], maintenant: maintenant);
      expect(r.classement?.roi?.pseudo, 'vous');
      expect(r.classement?.roi?.detail, 'depuis 2025');
      expect(r.classement?.rangs.first.pseudo, 'Vous');
    });

    test('un souvenir ajouté après coup ne compte pas', () {
      final r = resumerFiche([
        _moment('1', 'Emma', DateTime(2023, 3, 1), souvenir: true),
        _moment('2', 'Emma', DateTime(2023, 4, 1), souvenir: true),
        _moment('3', 'Emma', DateTime(2026, 3, 1)),
        _moment('4', 'Lou', DateTime(2026, 4, 1)),
        _moment('5', 'Lou', DateTime(2026, 5, 1)),
      ], maintenant: maintenant);
      expect(r.classement?.roi?.pseudo, 'Lou');
      expect(r.classement?.rangs.map((l) => l.fois), [2, 1]);
      // Emma y est quand même allée trois fois.
      expect(r.connaissent.firstWhere((p) => p.pseudo == 'Emma').fois, 3);
    });

    test('tous à égalité : pas de classement', () {
      final r = resumerFiche([
        _moment('1', 'Emma', DateTime(2026, 3, 1)),
        _moment('2', 'Lou', DateTime(2026, 4, 1)),
      ], maintenant: maintenant);
      expect(r.classement, isNull);
    });

    test('une place qui dit quelque chose suffit à le montrer', () {
      final r = resumerFiche(
        [_moment('1', 'Emma', DateTime(2026, 3, 1))],
        maintenant: maintenant,
        places: const [
          PlaceRestaurant(
            personneId: 'Emma',
            moi: false,
            rang: 12,
            jusqua: 90,
            total: 90,
          ),
        ],
      );
      expect(r.classement?.roi, isNull);
      expect(r.classement?.rangs.single.place, '12e');
    });

    test('moi seul, trois fois : chez vous, sans « 1er sur 1 »', () {
      final r = resumerFiche(
        [
          for (var i = 0; i < 3; i++)
            _moment('$i', '', DateTime(2026, 3, 1 + i), moi: true),
        ],
        maintenant: maintenant,
        places: const [
          PlaceRestaurant(
            personneId: 'moi',
            moi: true,
            rang: 1,
            jusqua: 1,
            total: 1,
          ),
        ],
      );
      expect(r.classement?.roi?.pseudo, 'vous');
      expect(r.classement?.rangs, isEmpty);
      expect(r.classement?.maPlace, isNull);
    });

    test('personne : pas de classement', () {
      expect(resumerFiche([], maintenant: maintenant).classement, isNull);
    });

    test('où chacun en est dans toute l\'app', () {
      final r = resumerFiche(
        [
          _moment('1', 'Emma', DateTime(2026, 3, 1)),
          _moment('2', 'Emma', DateTime(2026, 4, 1)),
          _moment('3', '', DateTime(2026, 5, 1), moi: true),
        ],
        maintenant: maintenant,
        places: const [
          PlaceRestaurant(
            personneId: 'Emma',
            moi: false,
            rang: 65,
            jusqua: 80,
            total: 48210,
          ),
          PlaceRestaurant(
            personneId: 'moi',
            moi: true,
            rang: 1204,
            jusqua: 20000,
            total: 48210,
          ),
        ],
      );
      expect(
        [for (final rang in r.classement!.rangs) rang.place],
        ['65e · Top 1 %', '1\u00A0204e'],
      );
      expect(r.classement!.maPlace, (
        rang: '1\u00A0204e',
        sur: 'sur 48\u00A0210 personnes',
        top: null,
      ));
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
      nombre: 2,
      texte: 'proches y sont allés',
      habitues: '1 habitué',
      demander: 'Demander leur avis',
    ));
    expect(r.mesFois, 1);
    expect(r.estVide, isFalse);
  });

  test('le haut du menu, tiré du sous-titre', () {
    expect(lieuFiche('Végétarien · Rue Hors-Château 76, Liège'), (
      genre: 'Végétarien · Liège',
      adresse: 'Rue Hors-Château 76, Liège',
      ville: 'Liège',
      rue: 'Rue Hors-Château 76',
    ));
    expect(lieuFiche('Liège'), (
      genre: '',
      adresse: 'Liège',
      ville: '',
      rue: 'Liège',
    ));
    expect(lieuFiche(''), (genre: '', adresse: '', ville: '', rue: ''));
  });

  group('« Découvert par »', () {
    test('libre quand personne n\'y a publié de moment', () {
      final l = ligneDecouverte(null);
      expect(
        (l.debut, l.nom, l.fin, l.libre),
        ('Découvert par ', 'vous', ' ?', true),
      );
      expect(l.personne, isNull);
    });

    test('à la personne venue la première, avec le mois', () {
      final l = ligneDecouverte(
        const Decouverte(
          annee: 2026,
          mois: 3,
          personneId: 'j',
          pseudo: 'Julie',
          photoUrl: 'julie.jpg',
        ),
      );
      expect(
        (l.debut, l.nom, l.fin),
        ('Découvert par ', 'Julie', ' · mars 2026'),
      );
      expect(l.personne, (pseudo: 'Julie', photoUrl: 'julie.jpg'));
      expect(l.libelle, 'Découvert par Julie en mars 2026');
    });

    test('à moi', () {
      final l = ligneDecouverte(
        const Decouverte(
          annee: 2026,
          mois: 11,
          personneId: 'm',
          moi: true,
          pseudo: 'clem',
        ),
      );
      expect((l.nom, l.fin), ('vous', ' · nov. 2026'));
      expect(l.libelle, 'Découvert par vous en nov. 2026');
      expect(l.personne?.pseudo, 'clem');
    });

    test('à Tabl, sans nom ni mois, quand je ne peux pas voir qui', () {
      final l = ligneDecouverte(const Decouverte(annee: 2026));
      expect(
        (l.debut, l.nom, l.fin, l.libre),
        ('Découvert sur Tabl', null, ' · 2026', false),
      );
      expect(l.personne, isNull);
    });
  });

  group('les badges, relatifs à mes abonnements', () {
    ChiffresRestaurant resto(
      String id, {
      int venus = 3,
      int revenus = 0,
      List<String> ressentis = const ['🙂', '🙂', '🙂'],
    }) => ChiffresRestaurant(
      restaurantId: id,
      venus: venus,
      revenus: revenus,
      ressentis: ressentis,
    );
    List<ChiffresRestaurant> dix() => [
      for (var i = 0; i < 10; i++) resto('autre$i'),
    ];

    test('mieux noté : le top 3, à droite quand il est seul', () {
      final b = badgesFiche('ici', [
        resto('ici', ressentis: ['🤩', '🤩', '😍']),
        ...dix(),
      ]);
      expect(b.gauche, isNull);
      expect(
        (b.droite?.haut, b.droite?.avant, b.droite?.grand),
        ('MIEUX NOTÉ', 'TOP', '1'),
      );
      expect(
        b.droite?.detail,
        'Le mieux noté des 11 restaurants où vos abonnements ont laissé '
        'au moins 3 avis.',
      );
    });

    test('mieux noté : le 2ᵉ, ou les 10 % meilleurs au-delà du top 3', () {
      final meilleurs = [
        for (var i = 0; i < 3; i++)
          resto('mieux$i', ressentis: ['🤩', '🤩', '🤩']),
      ];
      expect(
        badgesFiche('ici', [
          resto('ici', ressentis: ['🤩', '🤩', '😍']),
          meilleurs.first,
          ...dix(),
        ]).droite?.detail,
        startsWith('2e mieux noté'),
      );
      // Le 4ᵉ : le plus petit palier où il tient, de 1, 5, 10 et 25 %.
      BadgeFiche? quatrieme(int nombre) => badgesFiche('ici', [
        resto('ici', ressentis: ['🤩', '🤩', '😍']),
        ...meilleurs,
        for (var i = 0; i < nombre - 4; i++) resto('autre$i'),
      ]).droite;
      expect((quatrieme(40)?.grand, quatrieme(40)?.apres), ('10', '\u202F%'));
      expect(
        quatrieme(40)?.detail,
        startsWith('Parmi les 10 % les mieux notés des 40 restaurants'),
      );
      expect(quatrieme(80)?.grand, '5');
      expect(quatrieme(400)?.grand, '1');
      expect(quatrieme(16)?.grand, '25');
      // Au-delà de 25 % : rien.
      expect(quatrieme(15), isNull);
    });

    test('mieux noté : jamais sous 3 avis ici, ni sous 10 restaurants', () {
      expect(
        badgesFiche('ici', [
          resto('ici', ressentis: ['🤩', '🤩']),
          ...dix(),
        ]).droite,
        isNull,
      );
      expect(
        badgesFiche('ici', [
          resto('ici', ressentis: ['🤩', '🤩', '🤩']),
          for (var i = 0; i < 8; i++) resto('autre$i'),
        ]).droite,
        isNull,
      );
    });

    test('on y revient : la part de ceux qui y sont retournés, dans les '
        '10 % les plus hautes', () {
      final b = badgesFiche('ici', [
        resto('ici', venus: 6, revenus: 4, ressentis: const []),
        ...dix(),
      ]);
      expect(
        (b.droite?.haut, b.droite?.grand, b.droite?.apres, b.droite?.or),
        ('ON Y REVIENT', '4', '/6', true),
      );
      expect(
        b.droite?.detail,
        '4 des 6 abonnements venus ici y sont retournés.',
      );
      // Personne n'y est retourné : rien.
      expect(
        badgesFiche('ici', [resto('ici', venus: 6), ...dix()]).droite,
        isNull,
      );
    });

    test('les deux : mieux noté à gauche, on y revient à droite', () {
      final b = badgesFiche('ici', [
        resto('ici', venus: 4, revenus: 3, ressentis: ['🤩', '🤩', '😍']),
        ...dix(),
      ]);
      expect(
        (b.gauche?.titre, b.droite?.titre),
        ('Mieux noté', 'On y revient'),
      );
      expect(
        b.droite?.detail,
        '3 des 4 abonnements venus ici y sont retournés.',
      );
    });
  });

  test('le réseau étendu : le compte de la carte, ou les auteurs visibles', () {
    final visibles = [
      _moment('1', 'Léa', DateTime(2026, 1, 1)),
      _moment('2', 'Léa', DateTime(2026, 2, 1)),
      _moment('3', 'Noé', DateTime(2026, 3, 1)),
    ];
    expect(personnesDuReseauEtendu(5, visibles), 5);
    expect(personnesDuReseauEtendu(0, visibles), 2);
    expect(personnesDuReseauEtendu(0, const []), 0);
  });
}
