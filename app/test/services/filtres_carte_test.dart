import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

void main() {
  test('familles de cuisine dépliées en catégories pour la base', () {
    expect(FiltresCarte.aucun.categories, isNull);
    expect(
      const FiltresCarte(familles: {'Italienne et pizza'}).categories,
      unorderedEquals(['Italian Restaurant', 'Pizzeria']),
    );
  });

  test('nombre de filtres actifs', () {
    expect(FiltresCarte.aucun.nombreActifs, 0);
    expect(
      const FiltresCarte(
        coupsDeCoeur: true,
        familles: {'Asiatique'},
      ).nombreActifs,
      2,
    );
  });

  test('le réseau étendu : un filtre, qui ne va qu\'avec la cuisine', () {
    const etendu = FiltresCarte(reseauEtendu: true);
    expect(etendu.nombreActifs, 1);
    expect(etendu.permetReseauEtendu, isTrue);
    expect(etendu.copierAvec(familles: {'Bar'}).permetReseauEtendu, isTrue);
    for (final autre in [
      etendu.copierAvec(coupsDeCoeur: true),
      etendu.copierAvec(personneId: () => 'emma'),
      etendu.copierAvec(tableId: () => 't1'),
      etendu.copierAvec(mesEnvies: true),
      etendu.copierAvec(jamaisEssaye: true),
      etendu.copierAvec(laOuOnRevient: true),
      etendu.copierAvec(moment: () => 'midi'),
      etendu.copierAvec(periode: PeriodeCarte.unAn),
    ]) {
      expect(autre.permetReseauEtendu, isFalse);
    }
    expect(etendu.copierAvec(reseauEtendu: false).nombreActifs, 0);
  });
}
