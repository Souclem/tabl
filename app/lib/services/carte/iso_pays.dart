import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ciel_constellation.dart' show mercY;
import 'endroits_de_loin.dart';
import 'fond_carte.dart';

/// Le code ISO (alpha-2) de chaque pays des contours du monde que l'app
/// embarque (`regions.json`, noms en français), tel que les contours de
/// Mapbox le donnent (`iso_3166_1`) : la carte des tables entoure ainsi
/// les pays où il y a des tables. Les bases militaires et les îlots
/// disputés n'en ont pas.
const isoDesPays = {
  'Afghanistan': 'AF', 'Afrique du Sud': 'ZA', 'Albanie': 'AL', //
  'Algérie': 'DZ', 'Allemagne': 'DE', 'Andorre': 'AD', 'Angola': 'AO',
  'Anguilla': 'AI', 'Antarctique': 'AQ', 'Antigua-et-Barbuda': 'AG',
  'Arabie saoudite': 'SA', 'Argentine': 'AR', 'Arménie': 'AM',
  'Aruba': 'AW', 'Australie': 'AU', 'Autriche': 'AT', 'Azerbaïdjan': 'AZ',
  'Bahamas': 'BS', 'Bahreïn': 'BH', 'Bangladesh': 'BD', 'Barbade': 'BB',
  'Belgique': 'BE', 'Belize': 'BZ', 'Bermudes': 'BM', 'Bhoutan': 'BT',
  'Birmanie': 'MM', 'Biélorussie': 'BY', 'Bolivie': 'BO',
  'Bosnie-Herzégovine': 'BA', 'Botswana': 'BW', 'Brunei': 'BN',
  'Brésil': 'BR', 'Bulgarie': 'BG', 'Burkina Faso': 'BF', 'Burundi': 'BI',
  'Bénin': 'BJ', 'Cambodge': 'KH', 'Cameroun': 'CM', 'Canada': 'CA',
  'Cap-Vert': 'CV', 'Chili': 'CL', 'Chine': 'CN', 'Chypre': 'CY',
  'Cité du Vatican': 'VA', 'Colombie': 'CO', 'Comores': 'KM',
  'Corée du Nord': 'KP', 'Corée du Sud': 'KR', 'Costa Rica': 'CR',
  'Croatie': 'HR', 'Cuba': 'CU', 'Curaçao': 'CW', "Côte d'Ivoire": 'CI',
  'Danemark': 'DK', 'Djibouti': 'DJ', 'Dominique': 'DM', 'Espagne': 'ES',
  'Estonie': 'EE', 'Eswatini': 'SZ', 'Fidji': 'FJ', 'Finlande': 'FI',
  'France': 'FR', 'Gabon': 'GA', 'Gambie': 'GM', 'Ghana': 'GH',
  'Gibraltar': 'GI', 'Grenade': 'GD', 'Groenland': 'GL', 'Grèce': 'GR',
  'Guam': 'GU', 'Guatemala': 'GT', 'Guernesey': 'GG', 'Guinée': 'GN',
  'Guinée équatoriale': 'GQ', 'Guinée-Bissau': 'GW', 'Guyana': 'GY',
  'Géorgie': 'GE', 'Géorgie du Sud-et-les Îles Sandwich du Sud': 'GS',
  'Haïti': 'HT', 'Honduras': 'HN', 'Hong Kong': 'HK', 'Hongrie': 'HU',
  'Iles Pitcairn': 'PN', 'Inde': 'IN', 'Indonésie': 'ID', 'Irak': 'IQ',
  'Iran': 'IR', 'Irlande': 'IE', 'Islande': 'IS', 'Israël': 'IL',
  'Italie': 'IT', 'Jamaïque': 'JM', 'Japon': 'JP', 'Jersey': 'JE',
  'Jordanie': 'JO', 'Kazakhstan': 'KZ', 'Kenya': 'KE', 'Kirghizistan': 'KG',
  'Kiribati': 'KI', 'Kosovo': 'XK', 'Koweït': 'KW', 'Laos': 'LA',
  'Lesotho': 'LS', 'Lettonie': 'LV', 'Liban': 'LB', 'Liberia': 'LR',
  'Libye': 'LY', 'Liechtenstein': 'LI', 'Lituanie': 'LT',
  'Luxembourg': 'LU', 'Macao': 'MO', 'Macédoine du Nord': 'MK',
  'Madagascar': 'MG', 'Malaisie': 'MY', 'Malawi': 'MW', 'Maldives': 'MV',
  'Mali': 'ML', 'Malte': 'MT', 'Maroc': 'MA', 'Maurice': 'MU',
  'Mauritanie': 'MR', 'Mexique': 'MX', 'Moldavie': 'MD', 'Monaco': 'MC',
  'Mongolie': 'MN', 'Montserrat': 'MS', 'Monténégro': 'ME',
  'Mozambique': 'MZ', 'Namibie': 'NA', 'Nauru': 'NR', 'Nicaragua': 'NI',
  'Niger': 'NE', 'Nigeria': 'NG', 'Niue': 'NU', 'Norvège': 'NO',
  'Nouvelle-Calédonie': 'NC', 'Nouvelle-Zélande': 'NZ', 'Népal': 'NP',
  'Oman': 'OM', 'Ouganda': 'UG', 'Ouzbékistan': 'UZ', 'Pakistan': 'PK',
  'Palaos': 'PW', 'Palestine': 'PS', 'Panama': 'PA',
  'Papouasie-Nouvelle-Guinée': 'PG', 'Paraguay': 'PY', 'Pays-Bas': 'NL',
  'Philippines': 'PH', 'Pologne': 'PL', 'Polynésie française': 'PF',
  'Porto Rico': 'PR', 'Portugal': 'PT', 'Pérou': 'PE', 'Qatar': 'QA',
  'Roumanie': 'RO', 'Royaume-Uni': 'GB', 'Russie': 'RU', 'Rwanda': 'RW',
  'République centrafricaine': 'CF', 'République dominicaine': 'DO',
  'République du Congo': 'CG', 'République démocratique du Congo': 'CD',
  'Sahara occidental': 'EH', 'Saint-Barthélemy': 'BL',
  'Saint-Christophe-et-Niévès': 'KN', 'Saint-Marin': 'SM',
  'Saint-Martin': 'MF', 'Saint-Pierre-et-Miquelon': 'PM',
  'Saint-Vincent-et-les-Grenadines': 'VC', 'Sainte-Hélène': 'SH',
  'Sainte-Lucie': 'LC', 'Salvador': 'SV', 'Samoa': 'WS',
  'Samoa américaines': 'AS', 'Sao Tomé-et-Principe': 'ST', 'Serbie': 'RS',
  'Seychelles': 'SC', 'Sierra Leone': 'SL', 'Singapour': 'SG',
  'Slovaquie': 'SK', 'Slovénie': 'SI', 'Somalie': 'SO', 'Somaliland': 'SO',
  'Soudan': 'SD', 'Soudan du Sud': 'SS', 'Sri Lanka': 'LK', 'Suisse': 'CH',
  'Suriname': 'SR', 'Suède': 'SE', 'Syrie': 'SY', 'Sénégal': 'SN',
  'Tadjikistan': 'TJ', 'Tanzanie': 'TZ', 'Taïwan': 'TW', 'Tchad': 'TD',
  'Tchéquie': 'CZ', 'Terres australes et antarctiques françaises': 'TF',
  'Territoire britannique de l’océan Indien': 'IO', 'Thaïlande': 'TH',
  'Timor oriental': 'TL', 'Togo': 'TG', 'Tonga': 'TO',
  'Trinité-et-Tobago': 'TT', 'Tunisie': 'TN', 'Turkménistan': 'TM',
  'Turquie': 'TR', 'Tuvalu': 'TV', 'Ukraine': 'UA', 'Uruguay': 'UY',
  'Vanuatu': 'VU', 'Venezuela': 'VE', 'Viêt Nam': 'VN',
  'Wallis-et-Futuna': 'WF', 'Yémen': 'YE', 'Zambie': 'ZM',
  'Zimbabwe': 'ZW', 'Åland': 'AX', 'Égypte': 'EG',
  'Émirats arabes unis': 'AE', 'Équateur': 'EC', 'Érythrée': 'ER',
  'États fédérés de Micronésie': 'FM', 'États-Unis': 'US', 'Éthiopie': 'ET',
  'Île Norfolk': 'NF', 'Îles Cook': 'CK', 'Îles Marshall': 'MH',
  'Îles Salomon': 'SB', 'île de Man': 'IM', 'îles Caïmans': 'KY',
  'îles Féroé': 'FO', 'îles Heard-et-MacDonald': 'HM',
  'îles Malouines': 'FK', 'îles Mariannes du Nord': 'MP',
  'îles Turques-et-Caïques': 'TC', 'îles Vierges britanniques': 'VG',
  'îles Vierges des États-Unis': 'VI',
};

/// Ceux des contours du monde qui n'ont pas de code : bases militaires,
/// îlots disputés ou sans habitants. Une table là n'allume aucun contour.
const paysSansCode = {
  'Akrotiri Sovereign Base Area', 'Baykonur Cosmodrome', //
  'Chypre du Nord', 'Clipperton Island', 'Coral Sea Islands',
  'Dhekelia Sovereign Base Area', 'Spratly Is.',
  "Territoires extérieurs australiens de l'Océan Indien",
  'US Naval Base Guantanamo Bay', 'United States Minor Outlying Islands',
  'glacier de Siachen', 'Îles Ashmore-et-Cartier',
};

/// Ce que la carte sait d'un point : son pays (son nom dans les contours du
/// monde) et la grande ville dont il fait partie.
typedef EndroitTable = ({String? pays, GrandeVille? grandeVille});

/// Le pays et la grande ville de chaque point, par sa clé. Calculé hors du
/// fil de l'interface : les tables d'un même quartier ne demandent leur
/// pays qu'une fois.
Future<Map<String, EndroitTable>> endroitsDesPoints(
  Map<String, ({double latitude, double longitude})> points, [
  AssetBundle? bundle,
]) async {
  if (points.isEmpty) return const {};
  final fichiers = bundle ?? rootBundle;
  final (regions, villes) = await (
    fichiers.loadString('assets/carte/regions.json'),
    fichiers.loadString('assets/carte/grandes_villes.json'),
  ).wait;
  return compute(_endroitsDesPoints, (
    regions: regions,
    villes: villes,
    points: [
      for (final MapEntry(key: cle, value: p) in points.entries)
        (cle, p.latitude, p.longitude),
    ],
  ));
}

Map<String, EndroitTable> _endroitsDesPoints(
  ({String regions, String villes, List<(String, double, double)> points})
  donnees,
) {
  final fond = fondCarteDepuisJson(
    terres: '[]',
    frontieres: '[]',
    routes: '[]',
    regions: donnees.regions,
  );
  final villes = [
    for (final v in jsonDecode(donnees.villes) as List)
      if (v case [final String nom, final int x, final int y, final int rayon])
        (
          ville: (nom: nom, latitude: y / 1000, longitude: x / 1000),
          rayon: rayon / 10,
        ),
  ];
  // Une case d'environ 5 km : les tables d'un même quartier ensemble.
  final paysParCase = <(int, int), String?>{};
  final resultat = <String, EndroitTable>{};
  for (final (cle, latitude, longitude) in donnees.points) {
    final c = ((latitude * 20).round(), (longitude * 20).round());
    resultat[cle] = (
      pays: paysParCase.putIfAbsent(
        c,
        () => endroitDuPoint(fond, longitude, mercY(latitude))?.pays,
      ),
      grandeVille: _grandeVille(villes, latitude, longitude),
    );
  }
  return resultat;
}

/// La grande ville dont ce point fait partie : celle où il est le plus au
/// centre, à la mesure de chacune.
GrandeVille? _grandeVille(
  List<({GrandeVille ville, double rayon})> villes,
  double latitude,
  double longitude,
) {
  const km = 111.2;
  final parDegre = km * math.cos(latitude * math.pi / 180);
  GrandeVille? choisie;
  var pres = 1.0;
  for (final (:ville, :rayon) in villes) {
    final dy = (ville.latitude - latitude) * km;
    if (dy.abs() > rayon) continue;
    final dx = (ville.longitude - longitude) * parDegre;
    final d = math.sqrt(dx * dx + dy * dy) / rayon;
    if (d < pres) (choisie, pres) = (ville, d);
  }
  return choisie;
}
