import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

ProfilPublic _personne(String id, String pseudo) =>
    ProfilPublic(id: id, pseudo: pseudo, statut: StatutAbonnement.abonne);

void main() {
  group('priseLePourMoment', () {
    test('garde l\'heure quand la prise est déjà de ce moment', () {
      final midi = DateTime(2026, 11, 8, 12, 10);
      expect(priseLePourMoment(midi, 'midi'), midi);
    });

    test('passe au soir à l\'heure habituelle du repas', () {
      final midi = DateTime(2026, 11, 8, 12, 10);
      expect(priseLePourMoment(midi, 'soir'), DateTime(2026, 11, 8, 20));
      expect(momentDuBrouillon(priseLePourMoment(midi, 'soir')), 'soir');
    });

    test('passe au petit-déjeuner à 8 h 30, le même jour', () {
      final soir = DateTime(2026, 11, 8, 21);
      final matin = priseLePourMoment(soir, 'matin');
      expect(matin, DateTime(2026, 11, 8, 8, 30));
      expect(momentDuBrouillon(matin), 'matin');
    });

    test('repasse au midi le même jour', () {
      final soir = DateTime(2026, 11, 8, 21);
      final midi = priseLePourMoment(soir, 'midi');
      expect(midi, DateTime(2026, 11, 8, 12, 30));
      expect(momentDuBrouillon(midi), 'midi');
    });
  });

  group('filtrerPersonnes', () {
    final gens = [_personne('1', 'Zoé'), _personne('2', 'Clément')];

    test('vide : tout le monde', () {
      expect(filtrerPersonnes(gens, '  '), gens);
    });

    test('sans accent ni casse', () {
      expect(filtrerPersonnes(gens, 'ZOE').map((p) => p.id), ['1']);
      expect(filtrerPersonnes(gens, 'clem').map((p) => p.id), ['2']);
      expect(filtrerPersonnes(gens, 'xyz'), isEmpty);
    });
  });

  group('personnesChezQui', () {
    ProfilPublic p(String id) =>
        ProfilPublic(id: id, pseudo: id, statut: StatutAbonnement.abonne);
    final suivis = [
      p('zoe'),
      p('emma'),
      p('léa'),
      p('martin'),
      p('ana'),
      p('bob'),
    ];

    test(
      'ceux qui étaient à table d\'abord, puis par pseudo, cinq au plus',
      () {
        expect(
          [
            for (final x in personnesChezQui(
              suivis,
              prioritairesIds: {'zoe'},
              max: 5,
            ))
              x.id,
          ],
          ['zoe', 'ana', 'bob', 'emma', 'léa'],
        );
      },
    );

    test('celle déjà choisie reste là, même au-delà de cinq', () {
      expect(
        [
          for (final x in personnesChezQui(suivis, choisieId: 'zoe', max: 5))
            x.id,
        ],
        ['ana', 'bob', 'emma', 'léa', 'martin', 'zoe'],
      );
    });

    test('sans maximum : toutes, celles d\'abord à table', () {
      expect(
        [
          for (final x in personnesChezQui(suivis, prioritairesIds: {'zoe'}))
            x.id,
        ],
        ['zoe', 'ana', 'bob', 'emma', 'léa', 'martin'],
      );
    });

    test('la recherche montre toutes celles qui correspondent', () {
      expect(
        [for (final x in personnesChezQui(suivis, recherche: 'LE')) x.id],
        ['léa'],
      );
    });
  });

  group('« Chez qui, ou où ? »', () {
    const martin = ProfilPublic(
      id: 'martin-id',
      pseudo: 'martin',
      statut: StatutAbonnement.abonne,
    );
    const mamie = LieuRestaurant.personnel(
      nom: 'Chez Mamie',
      restaurantId: 'r-mamie',
    );

    test('chaque suggestion écrit son texte', () {
      expect(texteChezQui(const LieuRestaurant.domicile()), 'Chez moi');
      expect(
        texteChezQui(
          const LieuRestaurant.chezQuelquun(
            hoteId: 'martin-id',
            hotePseudo: 'martin',
          ),
        ),
        'Chez @martin',
      );
      expect(texteChezQui(mamie), 'Chez Mamie');
      expect(
        texteChezQui(
          const LieuRestaurant.personnel(
            nom: 'Pique-nique',
            genre: GenreLieu.ailleurs,
          ),
        ),
        'Pique-nique',
      );
    });

    test('le texte cherché, sans « chez » ni « @ »', () {
      expect(rechercheChezQui('Chez @ma'), 'ma');
      expect(rechercheChezQui('chez Mam'), 'Mam');
      expect(rechercheChezQui('pique'), 'pique');
      expect(rechercheChezQui('chez '), '');
    });

    test('« Chez moi », écrit à la main', () {
      expect(lieuChezQui('chez moi').lieu?.genre, GenreLieu.domicile);
    });

    test('« Chez @martin » : la personne que je suis, par son profil', () {
      final lieu = lieuChezQui('Chez @Martin', suivis: [martin]).lieu!;
      expect(lieu.hoteId, 'martin-id');
      expect(lieu.genre, GenreLieu.chez);
      expect(lieu.latitude, isNull);
    });

    test('« Chez @quelquun » que je ne suis pas : juste un nom', () {
      final lieu = lieuChezQui('Chez @paul', suivis: [martin]).lieu!;
      expect(lieu.hoteId, isNull);
      expect(lieu.genre, GenreLieu.chez);
      expect(lieu.nom, 'Chez paul');
    });

    test('« Chez Mamie » : mon lieu déjà enregistré', () {
      final lieu = lieuChezQui('chez mamie', mesLieux: [mamie]).lieu!;
      expect(lieu.restaurantId, 'r-mamie');
    });

    test('tout le reste est ailleurs, sans adresse', () {
      final lieu = lieuChezQui('Au bord du lac').lieu!;
      expect(lieu.genre, GenreLieu.ailleurs);
      expect(lieu.nom, 'Au bord du lac');
      expect(lieu.latitude, isNull);
    });

    test('vide : rien, sans erreur ; « chez » seul : un mot', () {
      expect(lieuChezQui('  '), (lieu: null, erreur: null));
      expect(lieuChezQui('chez ').erreur, 'Donnez-lui un nom.');
    });
  });
}
