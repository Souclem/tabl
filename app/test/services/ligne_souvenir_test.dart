import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Une ligne `souvenirs` telle que l'API la rend, avec ses liens (depuis
/// la table ou `fil_du_reseau`, c'est la même forme).
const Map<String, dynamic> _ligne = {
  'id': 's1',
  'auteur_id': 'lea',
  'photo_url': 'lea/principale.jpg',
  'legende': 'Le meilleur ramen',
  'emotion': '🤩',
  'moment': 'diner',
  'date_visite': '2026-11-20',
  'cree_le': '2026-11-21T10:00:00+00:00',
  'impressions': ['Copieux'],
  'notes': {
    'cuisine': 4,
    'plats': [
      {'nom': 'Ramen', 'note': 5},
    ],
  },
  'visibilite': 'tout_le_monde',
  'restaurant_id': 'r1',
  'est_souvenir': false,
  'jour_connu': true,
  'restaurants': {
    'nom': 'Bibo',
    'ville': 'Liège',
    'categories': ['Japonais'],
    'prive': false,
    'genre': null,
    'hote_id': null,
    'hote': null,
  },
  'recettes': <dynamic>[],
  'souvenirs_photos': [
    {'rang': 2, 'chemin': 'lea/troisieme.jpg'},
    {'rang': 1, 'chemin': 'lea/deuxieme.jpg'},
  ],
  'profils': {'pseudo': 'lea', 'photo_url': 'lea/avatar.jpg'},
};

SouvenirFeed _lire(
  Map<String, dynamic> ligne, {
  String monId = 'moi',
  ComplementsMoments complements = const ComplementsMoments(),
}) => souvenirDepuisLigne(
  ligne,
  monId: monId,
  complements: complements,
  urlProfil: (chemin) => chemin == null ? null : 'https://avatars/$chemin',
);

const _chezEmma = {
  'nom': 'Chez Emma',
  'ville': '',
  'categories': <dynamic>[],
  'prive': true,
  'genre': 'chez',
  'hote_id': 'emma',
  'hote': {'pseudo': 'emma', 'photo_url': 'emma/avatar.jpg'},
};

void main() {
  test('un moment au restaurant, tel que l’API le rend', () {
    final s = _lire(_ligne);
    expect(s.id, 's1');
    expect(s.restaurantNom, 'Bibo');
    expect(s.ville, 'Liège');
    expect(s.restaurantId, 'r1');
    expect(s.categories, ['Japonais']);
    expect(s.lieuPersonnel, isFalse);
    expect(s.legende, 'Le meilleur ramen');
    expect(s.emotion, Emotion.inoubliable);
    expect(s.moment, 'diner');
    expect(s.dateVisite, DateTime(2026, 11, 20));
    expect(s.impressions, ['Copieux']);
    expect(s.notes, {'cuisine': 4, clePlat('Ramen'): 5});
    expect(s.auteurId, 'lea');
    expect(s.auteurPseudo, 'lea');
    expect(s.auteurPhotoUrl, 'https://avatars/lea/avatar.jpg');
    expect(s.estAMoi, isFalse);
    expect(s.audienceRestreinte, isFalse);
    expect(s.estSouvenir, isFalse);
    expect(s.jourConnu, isTrue);
    expect(s.recetteTexte, isNull);
    expect(s.recettePhotosUrls, isEmpty);
  });

  group('photos', () {
    test('la principale, puis les suivantes dans leur ordre, signées', () {
      final s = _lire(
        _ligne,
        complements: const ComplementsMoments(
          urlParChemin: {
            'lea/principale.jpg': 'https://signe/1',
            'lea/deuxieme.jpg': 'https://signe/2',
            'lea/troisieme.jpg': 'https://signe/3',
          },
        ),
      );
      expect(s.photoUrl, 'https://signe/1');
      expect(s.autresPhotosUrls, ['https://signe/2', 'https://signe/3']);
      // Une photo d'avant les miniatures : la petite place prend la grande.
      expect(s.vignetteUrl, isNull);
      expect(s.photoPetite, 'https://signe/1');
    });

    test('la miniature signée : les petites places la chargent', () {
      final s = _lire(
        _ligne,
        complements: const ComplementsMoments(
          urlParChemin: {
            'lea/principale.jpg': 'https://signe/1',
            'lea/principale.jpg-vignette.jpg': 'https://signe/v',
          },
        ),
      );
      expect(s.photoUrl, 'https://signe/1');
      expect(s.photoPetite, 'https://signe/v');
    });

    test('une photo sans lien signé n’est pas affichée', () {
      final s = _lire(
        _ligne,
        complements: const ComplementsMoments(
          urlParChemin: {'lea/troisieme.jpg': 'https://signe/3'},
        ),
      );
      expect(s.photoUrl, isNull);
      expect(s.autresPhotosUrls, ['https://signe/3']);
    });

    test('à signer : principale et sa miniature, suivantes et recette, de '
        'chaque ligne', () {
      expect(
        cheminsASigner([
          _ligne,
          {
            ..._ligne,
            'photo_url': null,
            'souvenirs_photos': null,
            'recettes': {'texte': 'Pâtes', 'photo_url': 'lea/recette.jpg'},
          },
        ]),
        [
          'lea/principale.jpg',
          'lea/principale.jpg-vignette.jpg',
          'lea/deuxieme.jpg',
          'lea/troisieme.jpg',
          'lea/recette.jpg',
        ],
      );
    });
  });

  group('recette', () {
    test('un objet ou une liste, selon ce que l’API déduit du lien', () {
      const recette = {'texte': ' Pâtes au pesto ', 'photo_url': 'lea/r.jpg'};
      const urls = ComplementsMoments(urlParChemin: {'lea/r.jpg': 'https://r'});
      for (final forme in [
        recette,
        [recette],
      ]) {
        final s = _lire({..._ligne, 'recettes': forme}, complements: urls);
        expect(s.recetteTexte, 'Pâtes au pesto');
        expect(s.recettePhotosUrls, ['https://r']);
      }
    });

    test('plusieurs photos : `photos` dans l’ordre, signées toutes', () {
      const recette = {
        'texte': null,
        'photo_url': 'lea/r-0.jpg',
        'photos': ['lea/r-0.jpg', 'lea/r-1.jpg', 'lea/r-2.jpg'],
      };
      final ligne = {..._ligne, 'recettes': recette};
      expect(
        cheminsASigner([ligne]),
        containsAllInOrder(['lea/r-0.jpg', 'lea/r-1.jpg', 'lea/r-2.jpg']),
      );
      const urls = ComplementsMoments(
        urlParChemin: {
          'lea/r-0.jpg': 'https://0',
          'lea/r-1.jpg': 'https://1',
          'lea/r-2.jpg': 'https://2',
        },
      );
      final s = _lire(ligne, complements: urls);
      expect(s.recettePhotosUrls, ['https://0', 'https://1', 'https://2']);
      expect(s.aUneRecette, isTrue);
    });

    test('`photos` vide (avant la migration, ou une seule photo) : '
        '`photo_url`', () {
      expect(cheminsRecette({'photo_url': 'lea/r.jpg', 'photos': <String>[]}), [
        'lea/r.jpg',
      ]);
      expect(cheminsRecette({'texte': 'Pâtes', 'photo_url': null}), isEmpty);
      expect(cheminsRecette(null), isEmpty);
    });

    test('un texte vide n’est pas une recette', () {
      final s = _lire({
        ..._ligne,
        'recettes': {'texte': '   ', 'photo_url': null},
      });
      expect(s.recetteTexte, isNull);
    });
  });

  group('lieu personnel', () {
    test('chez quelqu’un de Tabl : son pseudo, « Chez vous » pour lui', () {
      final ligne = {..._ligne, 'restaurants': _chezEmma};
      final pourMoi = _lire(ligne);
      expect(pourMoi.restaurantNom, 'Chez emma');
      expect(pourMoi.lieuPersonnel, isTrue);
      expect(pourMoi.hoteId, 'emma');
      expect(pourMoi.hotePseudo, 'emma');
      expect(pourMoi.hotePhotoUrl, 'https://avatars/emma/avatar.jpg');
      expect(pourMoi.jeSuisLHote, isFalse);

      final pourEmma = _lire(ligne, monId: 'emma');
      expect(pourEmma.restaurantNom, 'Chez vous');
      expect(pourEmma.jeSuisLHote, isTrue);
    });

    test('chez l’auteur : « Chez vous » pour lui, « Chez lea » sinon', () {
      final ligne = {
        ..._ligne,
        'restaurants': {
          ..._chezEmma,
          'nom': 'Chez moi',
          'genre': 'domicile',
          'hote_id': null,
          'hote': null,
        },
      };
      expect(_lire(ligne).restaurantNom, 'Chez lea');
      final pourLea = _lire(ligne, monId: 'lea');
      expect(pourLea.restaurantNom, 'Chez vous');
      expect(pourLea.estAMoi, isTrue);
    });
  });

  test('« audience restreinte » : seulement sur mes moments', () {
    final restreint = {..._ligne, 'visibilite': 'seulement'};
    expect(_lire(restreint, monId: 'lea').audienceRestreinte, isTrue);
    expect(_lire(restreint).audienceRestreinte, isFalse);
    expect(_lire(_ligne, monId: 'lea').audienceRestreinte, isFalse);
  });

  test('les compléments : j’aime, commentaires, présents, envie, rang', () {
    final commentaire = Commentaire(
      id: 'c1',
      texte: 'Miam',
      creeLe: DateTime(2026, 11, 21),
      auteurPseudo: 'emma',
      estLeMien: false,
    );
    const emma = PersonneQuiAime(pseudo: 'emma', suivie: true);
    const moi = PersonneQuiAime(pseudo: 'moi');
    final s = _lire(
      _ligne,
      complements: ComplementsMoments(
        reactions: {
          's1': (
            nombre: 3,
            maReaction: '🔥',
            parEmoji: {'🔥': 2, '😋': 1},
            nommees: [emma],
          ),
        },
        commentaires: {
          's1': [commentaire],
        },
        presents: {
          's1': [const PersonnePresente(id: 'emma', pseudo: 'emma')],
        },
        envies: {'r1'},
        monVisage: moi,
        rangs: {'s1': 3},
      ),
    );
    expect(s.nombreReactions, 3);
    expect(s.jaiReagi, isTrue);
    expect(s.maReaction, '🔥');
    expect(s.emojisAffiches, ['🔥', '😋']);
    expect(s.premieresReactions, [emma]);
    expect(s.monVisage, moi);
    expect(s.nombreCommentaires, 1);
    expect([for (final c in s.derniersCommentaires) c.id], ['c1']);
    expect(s.presents.single.id, 'emma');
    expect(s.estEnvie, isTrue);
    expect(s.rangVisite, 3);
  });

  test('sans rien autour, un moment reste lisible', () {
    final s = _lire({
      'id': 's2',
      'auteur_id': 'lea',
      'date_visite': '2023-03-01',
    });
    expect(s.restaurantNom, '');
    expect(s.ville, '');
    expect(s.auteurPseudo, '');
    expect(s.auteurPhotoUrl, isNull);
    expect(s.photoUrl, isNull);
    expect(s.autresPhotosUrls, isEmpty);
    expect(s.emotion, isNull);
    expect(s.notes, isEmpty);
    expect(s.impressions, isEmpty);
    expect(s.nombreReactions, 0);
    expect(s.jaiReagi, isFalse);
    expect(s.nombreCommentaires, 0);
    expect(s.derniersCommentaires, isEmpty);
    expect(s.estEnvie, isFalse);
    expect(s.rangVisite, isNull);
    expect(s.estSouvenir, isFalse);
    expect(s.jourConnu, isTrue);
  });

  test('un souvenir dont on ne sait que le mois', () {
    final s = _lire({..._ligne, 'est_souvenir': true, 'jour_connu': false});
    expect(s.estSouvenir, isTrue);
    expect(s.jourConnu, isFalse);
  });

  test('les émojis en tête : les plus donnés, à égalité dans l’ordre du '
      'choix (le mien compté comme les autres : le bouton le montre)', () {
    const comptes = {'😋': 1, '🔥': 4, '😍': 2, '👏': 2};
    expect(emojisEnTete(comptes), ['🔥', '😍', '👏']);
    expect(emojisEnTete(const {'😋': 1}), ['😋']);
    expect(emojisEnTete(const {'😋': 0}), isEmpty);
  });
}
