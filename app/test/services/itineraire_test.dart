import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

void main() {
  group('lien d\'itinéraire', () {
    test('avec les coordonnées : Google Maps', () {
      final lien = lienItineraire(
        latitude: 50.6326,
        longitude: 5.5797,
        nom: 'Bibo',
        adresse: 'Rue Saint-Gilles 1',
      );
      expect(
        lien.toString(),
        'https://www.google.com/maps/dir/?api=1&destination=50.6326%2C5.5797'
        '&travelmode=driving',
      );
    });

    test('à pied ou en voiture', () {
      final aPied = lienItineraire(latitude: 50.6, longitude: 5.5, aPied: true);
      expect(aPied?.queryParameters['travelmode'], 'walking');
      final plans = lienItineraire(
        latitude: 50.6,
        longitude: 5.5,
        pourApple: true,
        aPied: true,
      );
      expect(plans?.queryParameters['dirflg'], 'w');
      expect(
        lienItineraire(
          latitude: 50.6,
          longitude: 5.5,
          pourApple: true,
        )?.queryParameters['dirflg'],
        'd',
      );
    });

    test('avec les coordonnées : Plans sur iPhone', () {
      final lien = lienItineraire(
        latitude: 50.6326,
        longitude: 5.5797,
        pourApple: true,
      );
      expect(lien?.host, 'maps.apple.com');
      expect(lien?.queryParameters['daddr'], '50.6326,5.5797');
    });

    test('sans coordonnées : le nom et l\'adresse', () {
      final lien = lienItineraire(nom: 'Bibo', adresse: 'Rue Saint-Gilles 1');
      expect(lien?.queryParameters['destination'], 'Bibo, Rue Saint-Gilles 1');
    });

    test('une seule coordonnée ou des coordonnées absurdes : le nom', () {
      expect(
        lienItineraire(
          latitude: 50.6,
          nom: 'Bibo',
        )?.queryParameters['destination'],
        'Bibo',
      );
      expect(
        lienItineraire(
          latitude: 250,
          longitude: 5,
          nom: 'Bibo',
        )?.queryParameters['destination'],
        'Bibo',
      );
    });

    test('nom ou adresse vides ignorés', () {
      expect(
        lienItineraire(
          nom: ' ',
          adresse: 'Rue Saint-Gilles 1',
        )?.queryParameters['destination'],
        'Rue Saint-Gilles 1',
      );
    });

    test('rien à suivre : pas de lien', () {
      expect(lienItineraire(), isNull);
      expect(lienItineraire(nom: '', adresse: '  '), isNull);
    });
  });

  group('durée du trajet', () {
    test('à pied et en voiture, à partir du vol d\'oiseau', () {
      // 1 km à vol d'oiseau : 1,3 km de rues.
      final d = dureesTrajet(1000);
      expect(d.aPied, '17 min');
      expect(d.enVoiture, '6 min');
    });

    test('tout près : jamais 0 min', () {
      expect(dureesTrajet(0).aPied, '1 min');
    });

    test('au-delà d\'une heure', () {
      expect(dureeLisible(60), '1 h');
      expect(dureeLisible(65), '1 h 05');
      expect(dureeLisible(130), '2 h 10');
    });
  });
}
