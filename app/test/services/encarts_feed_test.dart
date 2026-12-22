import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

final _maintenant = DateTime(2026, 11, 24, 20);

/// Les repas de chacun ; ceux de Léa ne se lisent pas.
class _Visites extends SouvenirServiceSimule {
  final lus = <String>[];

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async {
    lus.add(auteurId);
    if (auteurId == 'id-Léa') throw Exception('réseau');
    return [_visite('Bibo', 'Liège')];
  }
}

SouvenirFeed _moment(
  String id, {
  required String auteur,
  required String resto,
  int ilYaJours = 1,
  String ville = 'Liège',
  Emotion? emotion,
  int? rangVisite,
  bool estAMoi = false,
  bool lieuPersonnel = false,
  bool estSouvenir = false,
}) => SouvenirFeed(
  id: id,
  photoUrl: null,
  legende: null,
  restaurantNom: resto,
  ville: ville,
  moment: 'soir',
  dateVisite: _maintenant.subtract(Duration(days: ilYaJours)),
  auteurPseudo: auteur,
  auteurId: 'id-$auteur',
  restaurantId: 'r-$resto',
  nombreReactions: 0,
  nombreCommentaires: 0,
  emotion: emotion,
  rangVisite: rangVisite,
  estAMoi: estAMoi,
  lieuPersonnel: lieuPersonnel,
  estSouvenir: estSouvenir,
);

VisiteProfil _visite(String resto, String ville, {int ilYaJours = 1}) =>
    VisiteProfil(
      restaurantId: 'r-$resto',
      nom: resto,
      ville: ville,
      dateVisite: _maintenant.subtract(Duration(days: ilYaJours)),
    );

DonneesEncarts _donnees(
  List<SouvenirFeed> souvenirs, {
  List<VisiteProfil>? mesVisites,
  Map<String, List<VisiteProfil>> visitesDe = const {},
}) => DonneesEncarts(
  souvenirs: souvenirs,
  maintenant: _maintenant,
  mesVisites: mesVisites,
  visitesDe: visitesDe,
);

void main() {
  group('statistiques', () {
    test('top du mois : les trois restaurants aux plus de personnes', () {
      final encart = topDuMois(
        _donnees([
          _moment('1', auteur: 'Léa', resto: 'Kumo'),
          _moment('2', auteur: 'Tom', resto: 'Bibo'),
          _moment('3', auteur: 'Hugo', resto: 'Kumo', ilYaJours: 12),
          _moment('4', auteur: 'Léa', resto: 'Forno', ilYaJours: 20),
          _moment('5', auteur: 'Léa', resto: 'Kumo', ilYaJours: 25),
          _moment('6', auteur: 'Inès', resto: 'Racines', ilYaJours: 40),
        ]),
      )!;
      final podium = encart.forme! as EncartPodium;
      expect(podium.etiquette, 'Top 3 du Fil');
      expect(podium.coin, 'Novembre');
      expect(
        [for (final m in podium.marches) m.souvenir.restaurantNom],
        ['Kumo', 'Bibo', 'Forno'],
      );
      expect(podium.marches.first.detail, '2 personnes');
      expect(podium.marches.last.detail, '1 personne');
    });

    test('top du mois : un moment publié sans restaurant ne compte pas', () {
      SouvenirFeed sansLieu(String id, String auteur) => SouvenirFeed(
        id: id,
        photoUrl: null,
        legende: null,
        restaurantNom: '',
        ville: '',
        moment: 'soir',
        dateVisite: _maintenant.subtract(const Duration(days: 1)),
        auteurPseudo: auteur,
        auteurId: 'id-$auteur',
        nombreReactions: 0,
        nombreCommentaires: 0,
      );
      final encart = topDuMois(
        _donnees([
          sansLieu('a', 'Léa'),
          sansLieu('b', 'Tom'),
          sansLieu('c', 'Hugo'),
          _moment('1', auteur: 'Léa', resto: 'Kumo'),
          _moment('2', auteur: 'Tom', resto: 'Kumo'),
          _moment('3', auteur: 'Hugo', resto: 'Bibo'),
          _moment('4', auteur: 'Inès', resto: 'Forno'),
        ]),
      )!;
      final podium = encart.forme! as EncartPodium;
      expect(
        [for (final m in podium.marches) m.souvenir.restaurantNom],
        ['Kumo', 'Bibo', 'Forno'],
      );
    });

    test('top du mois : rien sans trois restaurants, ni sans un premier à '
        'deux personnes', () {
      expect(
        topDuMois(
          _donnees([
            _moment('1', auteur: 'Léa', resto: 'Kumo'),
            _moment('2', auteur: 'Tom', resto: 'Kumo'),
            _moment('3', auteur: 'Hugo', resto: 'Bibo'),
          ]),
        ),
        isNull,
      );
      expect(
        topDuMois(
          _donnees([
            _moment('1', auteur: 'Léa', resto: 'Kumo'),
            _moment('2', auteur: 'Léa', resto: 'Kumo', ilYaJours: 3),
            _moment('3', auteur: 'Tom', resto: 'Bibo'),
            _moment('4', auteur: 'Hugo', resto: 'Forno'),
          ]),
        ),
        isNull,
      );
    });

    test('nouvelle ville : une ville où ses repas ne l’avaient jamais '
        'menée', () {
      final gand = _moment(
        '1',
        auteur: 'Victor',
        resto: 'Bistrot Nord',
        ville: 'Gand',
        emotion: Emotion.coupDeCoeur,
      );
      final encart = nouvelleVille(
        _donnees(
          [gand],
          visitesDe: {
            'id-Victor': [
              _visite('Bistrot Nord', 'Gand'),
              _visite('Kumo', 'Liège', ilYaJours: 30),
              _visite('Septime', 'Paris', ilYaJours: 90),
              _visite('Bibo', 'Liège', ilYaJours: 120),
            ],
          },
        ),
      )!;
      final ville = encart.forme! as EncartVille;
      expect(ville.etiquette, 'Nouvelle ville · Victor');
      expect(ville.ville, 'Gand');
      expect(ville.coin, 'N°3');
      expect(ville.legende, '3ᵉ ville sur la carte de Victor');
      expect(ville.detailLieu, 'Sa première adresse à Gand · 😍');
      expect(ville.souvenir, gand);
    });

    test('nouvelle ville : rien s’il y était déjà allé, ni pour une '
        'première ville', () {
      final gand = _moment('1', auteur: 'Victor', resto: 'Nord', ville: 'Gand');
      expect(
        nouvelleVille(
          _donnees(
            [gand],
            visitesDe: {
              'id-Victor': [
                _visite('Nord', 'Gand'),
                _visite('Kumo', 'Liège', ilYaJours: 30),
                _visite('Ancien', 'gand ', ilYaJours: 300),
              ],
            },
          ),
        ),
        isNull,
      );
      expect(
        nouvelleVille(
          _donnees(
            [gand],
            visitesDe: {
              'id-Victor': [_visite('Nord', 'Gand')],
            },
          ),
        ),
        isNull,
      );
      // Ses repas pas lus : rien.
      expect(nouvelleVille(_donnees([gand])), isNull);
    });

    test('nouvelle ville : on ne lit les repas que des personnes que le '
        'Feed ne montre pas déjà dans cette ville', () {
      expect(
        candidatsNouvelleVille([
          _moment('1', auteur: 'Victor', resto: 'Nord', ville: 'Gand'),
          _moment('2', auteur: 'Léa', resto: 'Kumo'),
          _moment('3', auteur: 'Léa', resto: 'Bibo', ilYaJours: 20),
          _moment('4', auteur: 'Moi', resto: 'Forno', estAMoi: true),
          _moment('5', auteur: 'Tom', resto: 'Vieux', ilYaJours: 9),
        ], _maintenant),
        ['id-Victor'],
      );
    });

    test('à tester : adoré par deux personnes au moins, jamais par moi', () {
      final encart = aTester(
        _donnees(
          [
            _moment(
              '1',
              auteur: 'Léa',
              resto: 'Racines',
              emotion: Emotion.coupDeCoeur,
            ),
            _moment(
              '2',
              auteur: 'Tom',
              resto: 'Racines',
              emotion: Emotion.inoubliable,
            ),
            _moment(
              '3',
              auteur: 'Léa',
              resto: 'Kumo',
              emotion: Emotion.coupDeCoeur,
            ),
            _moment(
              '4',
              auteur: 'Hugo',
              resto: 'Kumo',
              emotion: Emotion.coupDeCoeur,
            ),
            _moment(
              '5',
              auteur: 'Léa',
              resto: 'Bibo',
              emotion: Emotion.coupDeCoeur,
            ),
            _moment(
              '6',
              auteur: 'Hugo',
              resto: 'Bibo',
              emotion: Emotion.satisfait,
            ),
            _moment(
              '7',
              auteur: 'Léa',
              resto: 'Forno',
              emotion: Emotion.coupDeCoeur,
            ),
            _moment(
              '8',
              auteur: 'Tom',
              resto: 'Forno',
              emotion: Emotion.coupDeCoeur,
            ),
          ],
          mesVisites: [_visite('Forno', 'Liège', ilYaJours: 200)],
        ),
      )!;
      final liste = encart.forme! as EncartListe;
      expect(liste.titre, 'Adoré par ceux que vous suivez.');
      expect(liste.titreAccent, 'Jamais par vous.');
      expect(
        [for (final l in liste.lignes) l.souvenir.restaurantNom],
        ['Racines', 'Kumo'],
      );
      expect(liste.lignes.first.detail, '2 avis');
      expect(liste.lignes.first.emoji, '🤩');
      expect(liste.lignes.last.emoji, '😍');
      // Mes repas pas lus : rien.
      expect(aTester(_donnees(const [])), isNull);
    });

    test('retour à la table : une 2ᵉ fois cette semaine', () {
      final encart = retourALaTable(
        _donnees([
          _moment('1', auteur: 'Léa', resto: 'Bibo'),
          _moment(
            '2',
            auteur: 'Julie',
            resto: 'Kumo',
            rangVisite: 2,
            emotion: Emotion.coupDeCoeur,
          ),
        ]),
      )!;
      final chiffre = encart.forme! as EncartChiffre;
      expect(chiffre.etiquette, 'Julie y retourne');
      expect(chiffre.chiffre, '2');
      expect(chiffre.exposant, 'e');
      expect(chiffre.mots, 'fois chez\nKumo');
      expect(chiffre.texte, 'Hier · 😍 J\'adore');
      expect(chiffre.action, ActionEncart.restaurant);
    });

    test('découvertes de la semaine : la personne aux plus d’adresses '
        'découvertes', () {
      final encart = decouvertesDeLaSemaine(
        _donnees([
          _moment('1', auteur: 'Léa', resto: 'Bibo'),
          _moment('2', auteur: 'Léa', resto: 'Forno'),
          _moment('3', auteur: 'Léa', resto: 'Forno'),
          _moment('4', auteur: 'Léa', resto: 'Kumo', rangVisite: 3),
          _moment('5', auteur: 'Hugo', resto: 'Bibo'),
        ]),
      )!;
      final chiffre = encart.forme! as EncartChiffre;
      expect(chiffre.etiquette, 'Léa · cette semaine');
      expect(chiffre.chiffre, '2');
      expect(chiffre.mots, 'adresses\ndécouvertes');
      expect(chiffre.texte, 'Bibo et Forno.');
      expect(chiffre.action, ActionEncart.profil);
    });

    test('rien à dire : ni soi, ni lieu personnel, ni souvenir, ni vieux '
        'repas', () {
      expect(
        decouvertesDeLaSemaine(
          _donnees([
            _moment('1', auteur: 'Moi', resto: 'Bibo', estAMoi: true),
            _moment('2', auteur: 'Moi', resto: 'Forno', estAMoi: true),
            _moment('3', auteur: 'Léa', resto: 'Chez', lieuPersonnel: true),
            _moment('4', auteur: 'Léa', resto: 'Vieux', ilYaJours: 9),
            _moment('5', auteur: 'Léa', resto: 'Passé', estSouvenir: true),
            _moment('6', auteur: 'Léa', resto: 'Bibo'),
          ]),
        ),
        isNull,
      );
    });
  });

  group('ce qu’on lit en plus du Feed', () {
    test('mes repas une fois, ceux des candidats ensemble ; une erreur ne '
        'rend rien', () async {
      final service = _Visites();
      final feed = [
        _moment('1', auteur: 'Victor', resto: 'Nord', ville: 'Gand'),
        _moment('2', auteur: 'Léa', resto: 'Kumo', ville: 'Namur'),
      ];
      final lues = await lireVisitesEncarts(
        service,
        moi: 'moi',
        souvenirs: feed,
        maintenant: _maintenant,
      );
      expect(service.lus, unorderedEquals(['moi', 'id-Victor', 'id-Léa']));
      expect(lues.mesVisites, hasLength(1));
      expect(lues.visitesDe.keys, ['id-Victor']);

      service.lus.clear();
      await lireVisitesEncarts(
        service,
        moi: 'moi',
        souvenirs: feed,
        maintenant: _maintenant,
        deja: lues,
      );
      expect(service.lus, ['id-Léa']);
    });
  });

  group('places', () {
    test('après la 4e publication, puis toutes les 5', () {
      expect(placesEncarts(20, 4), [4, 9, 14, 19]);
      expect(placesEncarts(12, 4), [4, 9]);
    });

    test('un Feed court : le premier encart après la dernière', () {
      expect(placesEncarts(2, 3), [2]);
    });
  });

  group('encarts du Feed', () {
    test('suggestions, statistique, astuce du jour, autre statistique', () {
      final encarts = encartsDuFeed(
        souvenirs: [
          _moment('1', auteur: 'Léa', resto: 'Bibo'),
          _moment('2', auteur: 'Léa', resto: 'Forno'),
          _moment('3', auteur: 'Hugo', resto: 'Bibo'),
          _moment('4', auteur: 'Tom', resto: 'Kumo', rangVisite: 2),
        ],
        maintenant: _maintenant,
        fermes: const {},
        avecSuggestions: true,
      );
      expect(
        [for (final e in encarts) e.genre],
        [
          GenreEncart.suggestions,
          GenreEncart.statistique,
          GenreEncart.astuce,
          GenreEncart.statistique,
        ],
      );
    });

    test('à glisser de côté : le sien d’abord, puis les autres à tour de '
        'rôle ; les suggestions seules', () {
      const sugg = EncartFeed(id: 's', genre: GenreEncart.suggestions);
      const a = EncartFeed(id: 'a', genre: GenreEncart.statistique);
      const b = EncartFeed(id: 'b', genre: GenreEncart.astuce);
      const c = EncartFeed(id: 'c', genre: GenreEncart.statistique);
      final encarts = [sugg, a, b, c];
      List<String> ids(int k) => [
        for (final e in encartsAGlisser(encarts, k)) e.id,
      ];
      expect(ids(0), ['s']);
      expect(ids(1), ['a', 'b', 'c']);
      expect(ids(2), ['b', 'c', 'a']);
      expect(ids(3), ['c', 'a', 'b']);
      expect(encartsAGlisser([a], 0).single.id, 'a');
    });

    test('une astuce fermée ou éteinte ne revient pas', () {
      final actives = astucesFeed.where((a) => a.active).toList();
      for (var jour = 0; jour < 10; jour++) {
        final astuce = encartsDuFeed(
          souvenirs: const [],
          maintenant: _maintenant.add(Duration(days: jour)),
          fermes: {actives.first.id},
        ).single;
        expect(astuce.id, isNot(actives.first.id));
        expect(astuce.active, isTrue);
      }
    });

    test('l’astuce change d’un jour à l’autre', () {
      String astuceDu(int jour) => encartsDuFeed(
        souvenirs: const [],
        maintenant: _maintenant.add(Duration(days: jour)),
        fermes: const {},
      ).single.id;
      expect(astuceDu(0), isNot(astuceDu(1)));
    });

    test('les statistiques changent d’ordre d’un jour à l’autre', () {
      List<String> statsDu(int jour) => [
        for (final e in encartsDuFeed(
          souvenirs: [
            _moment('1', auteur: 'Léa', resto: 'Bibo'),
            _moment('2', auteur: 'Léa', resto: 'Forno'),
            _moment('3', auteur: 'Tom', resto: 'Kumo', rangVisite: 2),
          ],
          maintenant: _maintenant.add(Duration(days: jour)),
          fermes: const {},
        ))
          if (e.genre == GenreEncart.statistique) e.id.split('_')[1],
      ];
      final ordres = {for (var j = 0; j < 5; j++) statsDu(j).join()};
      expect(ordres, hasLength(2));
    });

    test('TikTok reste éteint tant que l’import n’existe pas', () {
      expect(
        astucesFeed.singleWhere((a) => a.id == 'astuce_tiktok').active,
        isFalse,
      );
    });
  });
}
