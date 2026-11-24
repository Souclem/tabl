import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _maintenant = DateTime(2026, 11, 24, 20);

SouvenirFeed _moment(
  String id, {
  required String auteur,
  required String resto,
  int ilYaJours = 1,
  bool estAMoi = false,
  bool lieuPersonnel = false,
  bool estSouvenir = false,
}) => SouvenirFeed(
  id: id,
  photoUrl: null,
  legende: null,
  restaurantNom: resto,
  ville: 'Liège',
  moment: 'soir',
  dateVisite: _maintenant.subtract(Duration(days: ilYaJours)),
  auteurPseudo: auteur,
  auteurId: 'id-$auteur',
  restaurantId: 'r-$resto',
  nombreReactions: 0,
  jaiReagi: false,
  nombreCommentaires: 0,
  estAMoi: estAMoi,
  lieuPersonnel: lieuPersonnel,
  estSouvenir: estSouvenir,
);

void main() {
  group('statistiques', () {
    test('découvertes de la semaine : la personne aux plus d’adresses', () {
      final encart = decouvertesDeLaSemaine([
        _moment('1', auteur: 'Léa', resto: 'Bibo'),
        _moment('2', auteur: 'Léa', resto: 'Forno'),
        _moment('3', auteur: 'Léa', resto: 'Forno'),
        _moment('4', auteur: 'Hugo', resto: 'Bibo'),
      ], _maintenant)!;
      expect(encart.titre, 'Cette semaine, Léa a découvert 2\u00A0adresses');
      expect(encart.texte, 'Bibo et Forno');
      expect(encart.personnes.single.pseudo, 'Léa');
      expect(encart.action, ActionEncart.profil);
    });

    test('rien à dire : ni soi, ni lieu personnel, ni souvenir, ni vieux '
        'repas', () {
      expect(
        decouvertesDeLaSemaine([
          _moment('1', auteur: 'Moi', resto: 'Bibo', estAMoi: true),
          _moment('2', auteur: 'Moi', resto: 'Forno', estAMoi: true),
          _moment('3', auteur: 'Léa', resto: 'Chez', lieuPersonnel: true),
          _moment('4', auteur: 'Léa', resto: 'Vieux', ilYaJours: 9),
          _moment('5', auteur: 'Léa', resto: 'Passé', estSouvenir: true),
          _moment('6', auteur: 'Léa', resto: 'Bibo'),
        ], _maintenant),
        isNull,
      );
    });

    test('une adresse qui a la cote : deux personnes au moins ce mois-ci', () {
      final encart = adresseQuiALaCote([
        _moment('1', auteur: 'Léa', resto: 'Bibo'),
        _moment('2', auteur: 'Hugo', resto: 'Bibo', ilYaJours: 20),
        _moment('3', auteur: 'Léa', resto: 'Bibo', ilYaJours: 3),
      ], _maintenant)!;
      expect(encart.titre, 'Bibo a la cote');
      expect(encart.texte, 'Léa et Hugo y ont mangé ce mois-ci.');
      expect(encart.personnes, hasLength(2));
      expect(
        adresseQuiALaCote([
          _moment('1', auteur: 'Léa', resto: 'Bibo'),
          _moment('2', auteur: 'Léa', resto: 'Bibo'),
        ], _maintenant),
        isNull,
      );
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

    test('TikTok reste éteint tant que l’import n’existe pas', () {
      expect(
        astucesFeed.singleWhere((a) => a.id == 'astuce_tiktok').active,
        isFalse,
      );
    });
  });
}
