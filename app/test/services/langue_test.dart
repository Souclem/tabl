import 'dart:ui';

import 'package:app/l10n/textes.dart';
import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// La langue de l'app (lib/l10n) : celle du téléphone si Tabl la parle,
/// et ce que chaque langue écrit à sa façon (dates, nombres, pluriels).
void main() {
  group('choisirLangue', () {
    test('la première langue du téléphone que Tabl parle', () {
      expect(
        choisirLangue(const [Locale('sv'), Locale('fr', 'BE')]),
        const Locale('fr'),
      );
      expect(tr.localeName, 'fr');
      expect(choisirLangue(const [Locale('en', 'GB')]), const Locale('en'));
      expect(tr.annulerCancel, 'Cancel');
      expect(choisirLangue(const [Locale('nl', 'BE')]), const Locale('nl'));
      expect(choisirLangue(const [Locale('de', 'CH')]), const Locale('de'));
      expect(choisirLangue(const [Locale('es', 'MX')]), const Locale('es'));
    });

    test('une langue que Tabl ne parle pas encore : l\'anglais', () {
      expect(choisirLangue(const [Locale('sv')]), langueParDefaut);
      expect(choisirLangue(null), langueParDefaut);
      expect(tr.localeName, 'en');
    });
  });

  test('les langues proposées : chacune par son propre nom', () {
    expect(languesDeTabl.map(nomDeLangue), [
      'Deutsch',
      'English',
      'Español',
      'Français',
      'Italiano',
      'Nederlands',
      'Português',
    ]);
  });

  group('en français', () {
    test('ordinaux, nombres, pluriels', () {
      expect(ordinal(1), '1er');
      expect(ordinal(1, feminin: true), '1re');
      expect(ordinal(2, exposant: true), '2ᵉ');
      expect(nombreDecimal(1.5, 1), '1,5');
      expect(nombreLisible(12345), '12 345');
      expect(tr.nbAutres(0), '0 autre');
      expect(tr.nbAutres(1), '1 autre');
      expect(tr.nbAutres(2), '2 autres');
      expect(libelleNiemeFois(1), '1re fois ici');
      expect(libelleNiemeFois(3), '3e fois ici');
    });

    test('dates', () {
      final maintenant = DateTime(2026, 12, 10);
      expect(
        dateLisibleSouvenir(DateTime(2026, 3, 12), maintenant: maintenant),
        '12 mars',
      );
      expect(
        dateLisibleSouvenir(DateTime(2025, 11, 3), maintenant: maintenant),
        '3 novembre 2025',
      );
      expect(
        dateLisibleSouvenir(DateTime(2023, 3, 1), jourConnu: false),
        'mars 2023',
      );
    });
  });

  group('en anglais', () {
    setUp(() => choisirLangue(const [Locale('en')]));

    test('ordinaux, nombres, pluriels', () {
      expect(ordinal(1), '1st');
      expect(ordinal(2), '2nd');
      expect(ordinal(3), '3rd');
      expect(ordinal(11), '11th');
      expect(ordinal(22), '22nd');
      expect(ordinal(2, exposant: true), '2nd');
      expect(nombreDecimal(1.5, 1), '1.5');
      expect(nombreLisible(12345), '12,345');
      expect(compteLisible(1200), '1.2 k');
      expect(distanceLisible(1600), '1.6 km');
      expect(tr.nbAutres(0), '0 others');
      expect(tr.nbAutres(1), '1 other');
      expect(tr.nbPersonnes(2), '2 people');
      // « repas » ne change pas au pluriel, « meal » si.
      expect(tr.repasNombreRepas(1), '1 meal');
      expect(tr.repasNombreRepas(2), '2 meals');
      expect(libelleNiemeFois(1), '1st time here');
      expect(libelleNiemeFois(3), '3rd time here');
    });

    test('dates', () {
      final maintenant = DateTime(2026, 12, 10);
      expect(
        dateLisibleSouvenir(DateTime(2026, 3, 12), maintenant: maintenant),
        'March 12',
      );
      expect(
        dateLisibleSouvenir(DateTime(2025, 11, 3), maintenant: maintenant),
        'November 3, 2025',
      );
      expect(moisLisibleSouvenir(DateTime(2026, 11)), 'Nov. 2026');
    });

    test('ce qui vient d\'ailleurs : catégories, pays, villes, lieux', () {
      expect(libelleCategorie('Italian Restaurant'), 'Italian');
      expect(libelleCategorie('Peruvian Restaurant'), 'Peruvian');
      expect(libelleCategorie('Bakery'), 'Bakery');
      expect(nomDuPays('Belgique'), 'Belgium');
      expect(nomDuPays('Pays inconnu'), 'Pays inconnu');
      expect(nomVilleLisible(nomFrancaisVille('Antwerpen')), 'Antwerp');
      expect(nomFrancaisVille('Brussels'), 'Bruxelles');
      expect(nomPersonnelLisible(nomDomicile), 'My place');
      expect(nomPersonnelLisible('Chez Mamie'), 'At Mamie’s');
    });
  });

  // Ce qui change d'une langue à l'autre, au même endroit.
  for (final (langue, attendu) in [
    (
      'nl',
      (
        ordinal: '2e',
        nombre: '1,5',
        milliers: '12.345',
        date: '12 maart',
        longue: '3 november 2025',
        personnes: '1 persoon',
        guillemets: '“Trop bon”',
        suite: 'Gisteren · avondeten',
        ville: 'Antwerpen',
        pays: 'Duitsland',
        cuisine: 'Italiaans',
        chez: 'Bij Mamie',
        retour: ('2', 'e'),
      ),
    ),
    (
      'de',
      (
        ordinal: '2.',
        nombre: '1,5',
        milliers: '12.345',
        date: '12. März',
        longue: '3. November 2025',
        personnes: '1 Person',
        guillemets: '„Trop bon“',
        // Un nom garde sa capitale.
        suite: 'Gestern · Abendessen',
        ville: 'Antwerpen',
        pays: 'Deutschland',
        cuisine: 'Italienisch',
        chez: 'Bei Mamie',
        retour: ('2.', null),
      ),
    ),
    (
      'es',
      (
        ordinal: '2.ª',
        nombre: '1,5',
        milliers: '12.345',
        date: '12 de marzo',
        longue: '3 de noviembre de 2025',
        personnes: '1 persona',
        guillemets: '«Trop bon»',
        suite: 'Ayer · cena',
        ville: 'Amberes',
        pays: 'Alemania',
        cuisine: 'Italiano',
        chez: 'En casa de Mamie',
        retour: ('2', 'ª'),
      ),
    ),
    (
      'it',
      (
        ordinal: '2ª',
        nombre: '1,5',
        milliers: '12.345',
        date: '12 marzo',
        longue: '3 novembre 2025',
        personnes: '1 persona',
        guillemets: '“Trop bon”',
        suite: 'Ieri · cena',
        ville: 'Anversa',
        pays: 'Germania',
        cuisine: 'Italiano',
        chez: 'Da Mamie',
        retour: ('2', 'ª'),
      ),
    ),
    (
      'pt',
      (
        ordinal: '2.ª',
        nombre: '1,5',
        milliers: '12.345',
        date: '12 de março',
        longue: '3 de novembro de 2025',
        personnes: '1 pessoa',
        guillemets: '“Trop bon”',
        suite: 'Ontem · jantar',
        ville: 'Antuérpia',
        pays: 'Alemanha',
        cuisine: 'Italiano',
        chez: 'Em casa de Mamie',
        retour: ('2', 'ª'),
      ),
    ),
  ]) {
    test('en $langue : dates, nombres, guillemets, noms', () {
      choisirLangue([Locale(langue)]);
      final maintenant = DateTime(2026, 12, 10);
      expect(ordinal(2, feminin: true), attendu.ordinal);
      expect(ordinalEnDeux(2, feminin: true), attendu.retour);
      expect(nombreDecimal(1.5, 1), attendu.nombre);
      expect(nombreLisible(12345), attendu.milliers);
      expect(
        dateLisibleSouvenir(DateTime(2026, 3, 12), maintenant: maintenant),
        attendu.date,
      );
      expect(
        dateLisibleSouvenir(DateTime(2025, 11, 3), maintenant: maintenant),
        attendu.longue,
      );
      expect(tr.nbPersonnes(1), attendu.personnes);
      expect(legendeAffichee('Trop bon'), attendu.guillemets);
      expect(
        dateLisibleMomentPublie(
          DateTime(2026, 12, 9),
          'soir',
          maintenant: maintenant,
        ),
        attendu.suite,
      );
      expect(nomVilleLisible('Anvers'), attendu.ville);
      expect(nomDuPays('Allemagne'), attendu.pays);
      expect(libelleCategorie('Italian Restaurant'), attendu.cuisine);
      expect(nomPersonnelLisible('Chez Mamie'), attendu.chez);
      expect(heureDeSortie('20:05'), '20:05');
    });
  }

  test('« chez » tapé dans sa langue n\'est pas doublé', () {
    for (final saisie in ['Mamie', 'chez Mamie', 'bij Mamie', 'Bei Mamie']) {
      expect(nomChezHorsTabl(saisie), 'Chez Mamie');
    }
    expect(nomChezHorsTabl('en casa de Mamie'), 'Chez Mamie');
    expect(nomChezHorsTabl('Beistegui'), 'Chez Beistegui');
  });
}
