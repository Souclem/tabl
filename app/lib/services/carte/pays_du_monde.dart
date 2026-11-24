import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../souvenirs/couverture_profil.dart';
import 'ciel_constellation.dart';
import 'fond_carte.dart';

/// Les codes ISO des pays dont la couverture du profil sait dessiner le
/// drapeau, par leur nom dans les contours du monde (`regions.json`).
const codesPays = {
  'Belgique': 'BE',
  'France': 'FR',
  'Italie': 'IT',
  'Espagne': 'ES',
  'Portugal': 'PT',
  'Pays-Bas': 'NL',
  'Allemagne': 'DE',
  'Grèce': 'GR',
  'Suisse': 'CH',
  'Autriche': 'AT',
  'Irlande': 'IE',
  'Danemark': 'DK',
  'Suède': 'SE',
  'Norvège': 'NO',
  'Finlande': 'FI',
  'Islande': 'IS',
  'Pologne': 'PL',
  'Tchéquie': 'CZ',
  'Hongrie': 'HU',
  'Luxembourg': 'LU',
  'Estonie': 'EE',
  'Lituanie': 'LT',
  'Roumanie': 'RO',
  'Bulgarie': 'BG',
  'Turquie': 'TR',
  'Japon': 'JP',
  'Corée du Sud': 'KR',
  'Chine': 'CN',
  'Viêt Nam': 'VN',
  'Thaïlande': 'TH',
  'Inde': 'IN',
  'Indonésie': 'ID',
  'Liban': 'LB',
  'Maroc': 'MA',
  'Tunisie': 'TN',
  'Sénégal': 'SN',
  "Côte d'Ivoire": 'CI',
  'Nigeria': 'NG',
  'États-Unis': 'US',
  'Canada': 'CA',
  'Mexique': 'MX',
  'Pérou': 'PE',
  'Argentine': 'AR',
  'Brésil': 'BR',
  'Colombie': 'CO',
};

/// Le pays où tombe une position, d'après les contours du monde que
/// l'app embarque (ceux de la Constellation) ; `null` en pleine mer.
typedef PaysDe = PaysVisite? Function(double latitude, double longitude);

/// Lit les contours des pays, hors du fil de l'interface, et rend de quoi
/// dire le pays d'une position.
Future<PaysDe> chargerPaysDuMonde([AssetBundle? bundle]) async {
  final regions = await (bundle ?? rootBundle).loadString(
    'assets/carte/regions.json',
  );
  final fond = await compute(_decoder, regions);
  return (latitude, longitude) {
    final e = endroitDuPoint(fond, longitude, mercY(latitude));
    if (e == null) return null;
    return PaysVisite(nom: e.pays, code: codesPays[e.pays]);
  };
}

FondCarte _decoder(String regions) => fondCarteDepuisJson(
  terres: '[]',
  frontieres: '[]',
  routes: '[]',
  regions: regions,
);
