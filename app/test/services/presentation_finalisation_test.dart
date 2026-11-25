import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('compteurMot', () {
    test('n\'apparaît qu\'à partir de 250 caractères', () {
      expect(compteurMot(0), isNull);
      expect(compteurMot(249), isNull);
      expect(compteurMot(250), '250 / 300');
      expect(compteurMot(270), '270 / 300');
      expect(compteurMot(301), '301 / 300');
    });
  });

  group('ValidationSouvenir.mot', () {
    test('accepte jusqu\'à 300 caractères', () {
      expect(ValidationSouvenir.mot(''), isNull);
      expect(ValidationSouvenir.mot('a' * 300), isNull);
      expect(ValidationSouvenir.mot('a' * 301), '300 caractères maximum.');
    });
  });

  test('cinq catégories d\'étoiles, dans l\'ordre', () {
    expect(
      [for (final c in categoriesEtoiles) c.cle],
      ['cuisine', 'ambiance', 'service', 'lieu', 'qualite_prix'],
    );
  });

  group('repasDApresHeure', () {
    test('suit l\'heure', () {
      expect(repasDApresHeure(DateTime(2026, 8, 20, 8)), 'petit-déjeuner');
      expect(repasDApresHeure(DateTime(2026, 8, 20, 12, 30)), 'déjeuner');
      expect(repasDApresHeure(DateTime(2026, 8, 20, 16)), 'goûter');
      expect(repasDApresHeure(DateTime(2026, 8, 20, 20)), 'dîner');
      expect(repasDApresHeure(DateTime(2026, 8, 20, 2)), 'dîner');
    });
  });

  group('dates', () {
    final maintenant = DateTime(2026, 8, 20, 14);

    test('un moment en création', () {
      expect(
        dateLisibleBrouillon(
          DateTime(2026, 8, 20, 12, 30),
          maintenant: maintenant,
        ),
        'Aujourd’hui · déjeuner · 12 h 30',
      );
      expect(
        dateLisibleBrouillon(DateTime(2026, 8, 19, 20), maintenant: maintenant),
        startsWith('Hier · dîner · '),
      );
    });

    test('un moment publié : seulement midi ou soir', () {
      expect(
        dateLisibleMomentPublie(
          DateTime(2026, 8, 19),
          'soir',
          maintenant: maintenant,
        ),
        'Hier · dîner',
      );
      expect(
        dateLisibleMomentPublie(
          DateTime(2026, 8, 20),
          'midi',
          maintenant: maintenant,
        ),
        'Aujourd’hui · déjeuner',
      );
    });
  });

  group('etapeFinalisation', () {
    test('publier, même sans lieu ; en modification, enregistrer', () {
      expect(etapeFinalisation(modification: false), EtapeFinalisation.publier);
      expect(
        etapeFinalisation(modification: true),
        EtapeFinalisation.enregistrer,
      );
    });

    test('libellés', () {
      expect(EtapeFinalisation.publier.libelle, 'Publier');
      expect(EtapeFinalisation.enregistrer.libelle, 'Enregistrer');
    });
  });

  group('Avec qui', () {
    test('la note n\'apparaît qu\'à la limite', () {
      expect(noteAvecQui(nombreMaxTagues - 1), isNull);
      expect(noteAvecQui(nombreMaxTagues), '20 au plus');
    });

    test('on peut se retirer du moment d\'un autre, pas du sien', () {
      SouvenirFeed moment({required bool estAMoi, required bool moiPresent}) =>
          SouvenirFeed(
            id: 's',
            photoUrl: null,
            legende: null,
            restaurantNom: 'Bibo',
            ville: 'Liège',
            moment: 'soir',
            dateVisite: DateTime(2026, 11, 20),
            auteurPseudo: 'zoe',
            nombreReactions: 0,
            jaiReagi: false,
            nombreCommentaires: 0,
            estAMoi: estAMoi,
            presents: [
              PersonnePresente(id: 'm', pseudo: 'moi', estMoi: moiPresent),
            ],
          );
      expect(moment(estAMoi: false, moiPresent: true).jeSuisTague, isTrue);
      expect(moment(estAMoi: false, moiPresent: false).jeSuisTague, isFalse);
      expect(moment(estAMoi: true, moiPresent: true).jeSuisTague, isFalse);
    });
  });
}
