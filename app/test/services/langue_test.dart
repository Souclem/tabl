import 'dart:ui';

import 'package:app/l10n/textes.dart';
import 'package:app/services/carte/noms_villes.dart';
import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// La langue de l'app (lib/l10n) : celle du téléphone si Tabl la parle,
/// et ce que chaque langue écrit à sa façon (dates, nombres, pluriels).
void main() {
  group('choisirLangue', () {
    test('la première langue du téléphone que Tabl parle', () {
      expect(
        choisirLangue(const [Locale('de'), Locale('fr', 'BE')]),
        const Locale('fr'),
      );
      expect(tr.localeName, 'fr');
      expect(choisirLangue(const [Locale('en', 'GB')]), const Locale('en'));
      expect(tr.annulerCancel, 'Cancel');
    });

    test('une langue que Tabl ne parle pas encore : l\'anglais', () {
      expect(choisirLangue(const [Locale('nl', 'BE')]), langueParDefaut);
      expect(choisirLangue(null), langueParDefaut);
      expect(tr.localeName, 'en');
    });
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
}
