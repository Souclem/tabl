import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

const _prive = ContexteAudience(
  profilPrive: true,
  abonnesIds: {'emma', 'thomas', 'maman'},
  membresParTable: {
    'marbella': {'emma', 'lucas'},
  },
);

const _public = ContexteAudience(
  profilPrive: false,
  abonnesIds: {'emma'},
  membresParTable: {},
);

void main() {
  group('profil privé', () {
    test('"Tout le monde" = les abonnés', () {
      expect(_prive.personnesVisibles(AudienceSouvenir.toutLeMonde), {
        'emma',
        'thomas',
        'maman',
      });
    });

    test('"Seulement…" réunit Tables et personnes, sans doublon', () {
      const audience = AudienceSouvenir(
        mode: ModeAudience.seulement,
        tableIds: {'marbella'},
        personneIds: {'emma', 'thomas'},
      );
      expect(_prive.personnesVisibles(audience), {'emma', 'lucas', 'thomas'});
    });

    test('"Tout le monde sauf…" retire les exclus des abonnés', () {
      const audience = AudienceSouvenir(
        mode: ModeAudience.sauf,
        personneIds: {'maman'},
      );
      expect(_prive.personnesVisibles(audience), {'emma', 'thomas'});
    });

    test('identifiée sans suivre : elle voit quand même', () {
      expect(
        _prive.personnesVisibles(
          AudienceSouvenir.toutLeMonde,
          tagues: {'sarah'},
        ),
        {'emma', 'thomas', 'maman', 'sarah'},
      );
    });

    test('identifiée et exclue : elle voit quand même', () {
      const audience = AudienceSouvenir(
        mode: ModeAudience.sauf,
        personneIds: {'emma'},
      );
      expect(_prive.personnesVisibles(audience, tagues: {'emma'}), {
        'emma',
        'thomas',
        'maman',
      });
      // Son tag retiré, l'exclusion revient.
      expect(_prive.personnesVisibles(audience), {'thomas', 'maman'});
    });

    test('« Seulement… » sans elle : identifiée, elle voit', () {
      const audience = AudienceSouvenir(
        mode: ModeAudience.seulement,
        personneIds: {'thomas'},
      );
      expect(_prive.personnesVisibles(audience, tagues: {'sarah'}), {
        'thomas',
        'sarah',
      });
    });
  });

  group('profil public', () {
    test('"Tout le monde" = tous les utilisateurs, pas un nombre', () {
      expect(_public.personnesVisibles(AudienceSouvenir.toutLeMonde), isNull);
    });

    test('« Tout le monde sauf » : toujours tous, identifiés compris', () {
      const audience = AudienceSouvenir(
        mode: ModeAudience.sauf,
        personneIds: {'emma'},
      );
      expect(_public.personnesVisibles(audience, tagues: {'emma'}), isNull);
    });
  });

  test('"Seulement…" vide est invalide, les autres modes toujours valides', () {
    expect(
      const AudienceSouvenir(mode: ModeAudience.seulement).estValide,
      isFalse,
    );
    expect(const AudienceSouvenir(mode: ModeAudience.sauf).estValide, isTrue);
  });

  test('"Seulement…" vide, mais quelqu\'un d\'identifié : il le verra', () {
    const seul = AudienceSouvenir(mode: ModeAudience.seulement);
    expect(seul.estValideAvec({'emma'}), isTrue);
    expect(seul.estValideAvec(const {}), isFalse);
  });

  test('normalisée : vide ce qui ne compte pas pour le mode', () {
    const audience = AudienceSouvenir(
      mode: ModeAudience.sauf,
      tableIds: {'marbella'},
      personneIds: {'maman'},
    );
    final normalisee = audience.normalisee();
    expect(normalisee.tableIds, isEmpty);
    expect(normalisee.personneIds, {'maman'});
  });

  test('libellé court', () {
    const audience = AudienceSouvenir(
      mode: ModeAudience.seulement,
      tableIds: {'marbella'},
      personneIds: {'emma', 'thomas'},
    );
    expect(
      libelleAudience(
        audience,
        nomsTables: {'marbella': 'Marbella'},
        pseudos: {'emma': 'Emma', 'thomas': 'Thomas'},
      ),
      'Seulement Marbella, Emma +1',
    );
  });
}
