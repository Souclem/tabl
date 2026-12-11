// De vraies publications (TikTok, YouTube…), lues une fois pour de vrai
// et enregistrées dans `partages_reels.json` avec les réponses de Mapbox :
// le test les rejoue sans réseau. Chaque publication dit ce qu'on doit y
// lire (le nom du restaurant, sa ville, son adresse).
//
// Ajouter des publications (seules celles qui manquent sont lues) :
//   flutter test test/services/partages_reels_test.dart \
//     --dart-define=RESEAU=true --dart-define-from-file=.env
// Avec --dart-define=RELIRE=true en plus, toutes sont relues (après un
// changement du lecteur ; une page devenue privée n'a plus rien à lire).
// On vérifie ce que Tabl tire de la publication et où il la situe.
//
// Avec ANNUAIRE=foursquare ou google, chaque publication est aussi cherchée
// dans cet annuaire, par le vrai code de l'app (`annuaireRestaurants`) :
// Foursquare sur une base locale (SUPABASE_LOCAL, PGlite chargé de
// l'annuaire), Google par son API (GOOGLE_PLACES_CLE, GOOGLE_PLACES_URL).
// Une mesure, jamais un échec : le bilan dit combien sont retrouvées, et
// RESULTATS=<fichier.json> garde le détail.
import 'dart:convert';
import 'dart:io';

import 'package:app/config_mapbox.dart';
import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'services_simules.dart';

const _reseau = bool.fromEnvironment('RESEAU');
const _annuaire = String.fromEnvironment('ANNUAIRE');

/// Avec ANNUAIRE=google et une clé d'API d'Anthropic dans `.env` : l'IA en
/// dernier recours, comme l'app (même consigne, même format de réponse que
/// la fonction `identifier-restaurant`), appelée ici directement.
const _cleAnthropic = String.fromEnvironment('ANTHROPIC_API_KEY');
const _fichier = 'test/services/partages_reels.json';

/// Là où est l'utilisateur (la Belgique) : la recherche d'un endroit s'y
/// rapporte, comme dans l'app.
const _ici = (latitude: 50.85, longitude: 4.35);

const _bruxelles = (latitude: 50.8466, longitude: 4.3528);
const _liege = (latitude: 50.6326, longitude: 5.5797);
const _paris = (latitude: 48.8566, longitude: 2.3522);
const _lille = (latitude: 50.6292, longitude: 3.0573);
const _anvers = (latitude: 51.2194, longitude: 4.4025);
const _gand = (latitude: 51.0543, longitude: 3.7174);
const _waterloo = (latitude: 50.7148, longitude: 4.3992);
const _charleroi = (latitude: 50.4108, longitude: 4.4446);
const _lyon = (latitude: 45.7640, longitude: 4.8357);
const _mons = (latitude: 50.4542, longitude: 3.9523);
const _marseille = (latitude: 43.2965, longitude: 5.3698);
const _malines = (latitude: 51.0259, longitude: 4.4776);

/// Ce qu'une publication doit donner : [nom] parmi les noms cherchés
/// (`null` : elle ne le dit pas ; [nomEcrit] faux : pas lisiblement, il
/// n'est attendu que de l'annuaire, à l'adresse) ; située à moins de
/// 25 km de [ville] (`null` : on ne sait pas où ; [villeEcrite] faux :
/// ni elle ni son compte ne le disent, la ville ne sert qu'à la mesure
/// dans l'annuaire, qui cherche alors autour du téléphone) ; [adresse] :
/// à son adresse exacte.
typedef _Cas = ({
  String lien,
  String? nom,
  bool nomEcrit,
  Coordonnees? ville,
  bool villeEcrite,
  bool adresse,
});

_Cas _cas(
  String lien, {
  String? nom,
  bool nomEcrit = true,
  Coordonnees? ville,
  bool villeEcrite = true,
  bool adresse = false,
}) => (
  lien: lien,
  nom: nom,
  nomEcrit: nomEcrit,
  ville: ville,
  villeEcrite: villeEcrite,
  adresse: adresse,
);

const _tt = 'https://www.tiktok.com/';
const _ig = 'https://www.instagram.com/';

final _publications = <_Cas>[
  // Bruxelles
  _cas(
    '$_tt@margauxmarissen/video/7468790107160513814',
    nom: 'Zeyya',
    ville: _bruxelles,
  ),
  _cas(
    '$_tt@brusselshalalfood/video/7451690647532145942',
    nom: 'ZouZou',
    ville: _bruxelles,
  ),
  _cas(
    '$_tt@brizdalle/video/7649458575798013206',
    nom: 'Brizdalle',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@discoverwithdreyz/video/7402739912581172512',
    nom: 'L’Illusion',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@itsmargxs/video/7378166614887353633',
    nom: 'L’Illusion',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@brusselshalalfood/video/7200104671116020997',
    nom: 'Street Pat',
    ville: _bruxelles,
  ),
  _cas(
    '$_tt@lagraine.coffee/video/7484184986409553174',
    nom: 'La Graine',
    ville: _bruxelles,
  ),
  _cas(
    '$_tt@foodinbrussels/video/7297299381026311456',
    nom: 'Ozashi',
    ville: _bruxelles,
  ),
  _cas(
    '$_tt@my.koffee/video/7525900162481311008',
    nom: 'MyKoffee',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@bonnes_adresses_bxl/video/7254230123745004826',
    nom: 'Ô Chicago Brunch',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@bonnes_adresses_bxl/video/7297542324530285856',
    nom: 'Ô Chicago Brunch',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@theguidebrussels/video/7435955558517132551',
    nom: 'Poz',
    ville: _bruxelles,
    adresse: true,
  ),
  // ZouZou ne se nomme pas : le nom n'est que celui du compte.
  _cas('$_tt@zouzoubrussels/video/7384009264081145121', ville: _bruxelles),
  _cas(
    '$_tt@carlo.de.pascale/video/7411803559487917344',
    nom: 'Les Brigittines',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas('$_tt@brusselshalalfood/video/7113617645714296069'),
  _cas('$_tt@brussels_foodspots/video/7130640332185816326'),
  _cas('$_tt@trang__thai/video/7210473037894864133'),
  // Liège
  _cas(
    '$_tt@leslieencuisine/video/7481685227400613142',
    nom: 'Bistrot Mentin',
    ville: _liege,
  ),
  _cas(
    '$_tt@yum.liege/video/7390015365289381152',
    nom: 'Smala',
    ville: _liege,
    adresse: true,
  ),
  _cas(
    '$_tt@yum.liege/video/7465742109371403542',
    nom: 'Mr Naan',
    ville: _liege,
    adresse: true,
  ),
  _cas(
    '$_tt@by.celiadb/video/7335155997406809377',
    nom: 'Delissif',
    ville: _liege,
  ),
  _cas(
    '$_tt@by.celiadb/video/7408891370976464161',
    nom: 'Nouilles Fraîches',
    ville: _liege,
    adresse: true,
  ),
  _cas(
    '$_tt@sarafollequoi/video/7485082239932304662',
    nom: 'Nonloso',
    ville: _liege,
  ),
  _cas(
    '$_tt@yum.liege/video/7400326268006239521',
    nom: 'Da Marina',
    ville: _liege,
    adresse: true,
  ),
  // Paris
  _cas(
    '$_tt@restaurant_parisien/video/7226011020026744090',
    nom: 'Stellar',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@les.adresses.de.yass/video/7157326311558565125',
    nom: 'City Barbecue',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@iyasoony/video/7303300944320630048',
    nom: 'Le Tais',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@lola.mtrrs/video/7378967763840240928',
    nom: 'Stellar',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@parisiantables/video/7201477767462931718',
    nom: 'Shodai Matcha',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@manonlafrenchy/video/7271185851575536928',
    nom: 'Mangez et Cassez-vous',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@foufiguide/video/7282412176403369248',
    nom: 'Nove',
    ville: _paris,
    adresse: true,
  ),
  // Lille
  _cas(
    '$_tt@jefeburger/video/7387059431973948705',
    nom: 'Jefe Burger',
    ville: _lille,
    adresse: true,
  ),
  _cas(
    '$_tt@jefeburger/video/7386683972757048608',
    nom: 'Jefe Burger',
    ville: _lille,
  ),
  _cas(
    '$_tt@yummylille/video/7289717957784096033',
    nom: 'Au Palais du Grill',
    ville: _lille,
  ),
  _cas(
    '$_tt@lilleaddict/video/7619650658530102530',
    nom: 'Pocha',
    ville: _lille,
    adresse: true,
  ),
  _cas(
    '$_tt@chenmiammiam/video/7354853470463085856',
    ville: _lille,
    adresse: true,
  ),
  _cas(
    '$_tt@gourmettes_bavardes/video/7333469493240417568',
    nom: 'Wagon',
    ville: _lille,
  ),
  _cas(
    '$_tt@lilleaddict/video/7389560292235037984',
    nom: 'Umami',
    ville: _lille,
    adresse: true,
  ),
  _cas(
    '$_tt@lamaisondugrill/video/7369777539901885728',
    nom: 'La Maison du Grill',
    ville: _lille,
  ),
  _cas(
    '$_tt@patestime/video/7359225533848128801',
    nom: 'PâtesTime',
    ville: _lille,
  ),
  // Anvers, Gand
  _cas('$_tt@foodofantwerp/video/7426782673265233185', ville: _anvers),
  _cas(
    '$_tt@freddy.eats.world/video/7545139885020040468',
    nom: 'Afghan Restaurant',
    ville: _anvers,
  ),
  _cas(
    '$_tt@chopsbyamber/video/7481730468216327446',
    nom: 'Chubby Cheeks',
    ville: _gand,
  ),
  _cas(
    '$_tt@foodofantwerp/video/7434149052926692641',
    nom: 'Avenida',
    ville: _anvers,
  ),
  _cas(
    '$_tt@foodofantwerp/video/7534782112986058017',
    ville: _anvers,
    adresse: true,
  ),
  _cas(
    '$_tt@foodofantwerp/video/7493177752514809110',
    nom: 'Daily Bingsu',
    ville: _anvers,
  ),
  _cas(
    '$_tt@gent_foodies/video/7523875786802072854',
    nom: 'Terra',
    ville: _gand,
  ),
  _cas(
    '$_tt@yestravelguide/video/7293845582068616480',
    nom: 'Daniele il Divino',
    ville: _anvers,
  ),
  // YouTube
  _cas(
    'https://www.youtube.com/shorts/RhPjjKlmasw',
    nom: 'Chez Leon',
    ville: _bruxelles,
  ),
  _cas(
    'https://www.youtube.com/shorts/tI2cyZGe88w',
    nom: 'Cliff',
    ville: _bruxelles,
  ),
  _cas('https://www.youtube.com/shorts/mQRLU_PTkvY', ville: _bruxelles),
  _cas(
    'https://www.youtube.com/watch?v=_QeawjnpqbI',
    nom: 'L’Adresse',
    ville: _bruxelles,
  ),
  _cas(
    'https://www.youtube.com/shorts/jOkZytFbT3s',
    nom: 'Le Bouillon Belge',
    ville: _waterloo,
  ),

  // Lot 2 (2026-12-08) : ajouté après le réglage des règles sur le
  // premier, pour mesurer sur des publications jamais vues.
  // Le Brunchist (Namur) : la vidéo n'est plus publique (TikTok :
  // « author_invalid, status_reviewing ») ; rien à lire, rien de trouvé.
  _cas('$_tt@oli.guide/video/7498290935147629846'),
  _cas(
    '$_tt@max.sudinfo/video/7700899969078725921',
    nom: 'Kumo',
    ville: _waterloo,
  ),
  _cas(
    '$_tt@mathieu_9857/video/7470577884290092310',
    nom: 'Au Sommet',
    ville: _charleroi,
    adresse: true,
  ),
  _cas('$_tt@adressecharleroi/video/7289081226382560544', ville: _charleroi),
  _cas(
    '$_tt@gniaco/video/7469110532776234262',
    nom: 'Magari',
    ville: _charleroi,
    adresse: true,
  ),
  _cas(
    '$_tt@mizmimiz/video/7504814537971961110',
    nom: 'Ichiban Sushi & Grill',
    ville: _charleroi,
  ),
  _cas(
    '$_tt@gniaco/video/7580064022867774752',
    nom: 'Mamma Gyros',
    ville: _charleroi,
  ),
  _cas(
    '$_tt@foodbylyon/video/7526897684037356822',
    nom: 'Shiyo',
    ville: _lyon,
    adresse: true,
  ),
  _cas(
    '$_tt@lyonresto/video/7364047242098969888',
    nom: 'Brut',
    ville: _lyon,
    adresse: true,
  ),
  _cas(
    '$_tt@lyonresto/video/7423812608588811552',
    nom: 'Epicure',
    ville: _lyon,
    adresse: true,
  ),
  _cas(
    '$_tt@silyon69/video/7371138676597722400',
    nom: 'Le Valentinoo',
    ville: _lyon,
    adresse: true,
  ),
  _cas(
    '$_tt@onlyfoodlyon/video/7335935298746043681',
    nom: 'Bloomy',
    ville: _lyon,
    adresse: true,
  ),
  _cas(
    '$_tt@amar_food/video/7296168097621249312',
    nom: 'Casa Restaurant',
    ville: _lyon,
    adresse: true,
  ),
  _cas(
    '$_tt@lyonresto/video/7382472536744856865',
    nom: 'The Jungle',
    ville: _lyon,
    adresse: true,
  ),
  _cas(
    '$_tt@onlyfoodlyon/video/7309575818940845344',
    nom: 'Litani',
    ville: _lyon,
    adresse: true,
  ),
  _cas(
    '$_tt@brusselshalalfood/video/7500671318476541206',
    nom: 'La Table Rustique',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@bonnes_adresses_bxl/video/7256411132674542874',
    nom: 'Mondday',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@theguidebrussels/video/7383764873416592647',
    nom: 'Popotes',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@bonnes_adresses_bxl/video/7229808155994377498',
    nom: 'Dyossa',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@bonnes_adresses_bxl/video/7274630013259894049',
    nom: 'Pompon',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@theguidebrussels/video/7193424179457264898',
    nom: 'ZouZou',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas('https://www.youtube.com/shorts/3HJxD9AQFWI', ville: _bruxelles),
  _cas('https://www.youtube.com/shorts/lcC9AB3lnWA', ville: _bruxelles),
  _cas('https://www.youtube.com/shorts/aYsQ2gzOqk8', ville: _bruxelles),
  // Instagram (2026-12-08) : la légende ne dit rien du restaurant ; c'est
  // son propre compte qui publie, et sa bio donne l'adresse.
  _cas(
    'https://www.instagram.com/reel/CvMu0HtNFWQ/',
    nom: 'Le Bistrot Ans',
    ville: _liege,
    adresse: true,
  ),
  // Lot du 2026-12-09 : de nouvelles vidéos, jamais vues, trouvées par
  // une recherche sur le web (« restaurant <ville> » sur TikTok).
  _cas(
    '$_tt@eatwithcali/video/7638346893436701984',
    nom: 'Ralph',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@bonnes_adresses_bxl/video/7389613795640937761',
    nom: 'Le Thème',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@empereur_zi/video/7425290299838057761',
    nom: 'Panda Wok',
    // Jamais écrit, et la vidéo dit « panda Walk » : ce qui est à
    // l'adresse le propose.
    nomEcrit: false,
    ville: _liege,
    adresse: true,
  ),
  _cas(
    '$_tt@hunterfood.fr/video/7223099876278684933',
    nom: 'Secret Garden',
    ville: _paris,
  ),
  _cas(
    '$_tt@inspiration.parisienne/video/7484966867560303895',
    nom: 'Pacific 78',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@parisinsider/video/7218986877980839173',
    nom: 'Mistinguett',
    ville: _paris,
  ),
  _cas('$_tt@hunterfood.fr/video/7319186989662686497', ville: _paris),
  _cas(
    '$_tt@leparisfoodalex/video/7231955780444949787',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@paname_in_my_belly/video/7575842643054251286',
    nom: 'Mr Chow',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@loic_cardosovieira/video/7279730687349968160',
    nom: 'Choukran Club',
    ville: _paris,
  ),
  _cas(
    '$_tt@paris__secret/video/7500235637950270742',
    nom: 'Maslow Temple',
    ville: _paris,
    adresse: true,
  ),
  _cas(
    '$_tt@afole_food/video/7489506288934702358',
    nom: 'Afolé',
    ville: _paris,
  ),
  _cas(
    '$_tt@plansennord/video/7426769576144260385',
    nom: 'La Grande Broche',
    ville: _lille,
    adresse: true,
  ),
  _cas(
    '$_tt@koulhalal/video/7166304171078061318',
    nom: 'Ô Welsh',
    ville: _lille,
    adresse: true,
  ),
  _cas(
    '$_tt@koulhalal/video/7170384289551387910',
    nom: 'La Braza',
    ville: _lille,
    adresse: true,
  ),
  _cas(
    '$_tt@plansennord/video/7657222933546388768',
    nom: 'Fogg',
    ville: _lille,
  ),
  _cas(
    '$_tt@koulhalal/video/7370726898256678176',
    nom: 'El Puerto',
    ville: _lille,
    adresse: true,
  ),
  _cas(
    '$_tt@gniaco/video/7470967381947338006',
    nom: 'W',
    // Une seule lettre : aucune règle ne la lit comme un nom.
    nomEcrit: false,
    ville: _charleroi,
  ),
  _cas(
    '$_tt@eatsaly/video/7639380235930078496',
    nom: 'Frany',
    ville: _charleroi,
    adresse: true,
  ),
  _cas(
    '$_tt@mathieu_9857/video/7560003386230246688',
    nom: 'Tasty Crousty',
    ville: _charleroi,
    adresse: true,
  ),
  _cas(
    '$_tt@zooestories/video/7390386696648396064',
    nom: 'Gratin',
    ville: _bruxelles,
  ),
  _cas(
    '$_tt@labazeee/video/7388940429674237217',
    nom: 'Poz',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas(
    '$_tt@lyontasting/video/7332154486045035809',
    nom: 'Litani',
    ville: _lyon,
  ),
  _cas(
    '$_tt@lyontasting/video/7334761355695721760',
    nom: 'Nouyeah',
    ville: _lyon,
  ),
  _cas(
    '$_tt@_lanaomi/video/7437451203534933280',
    nom: 'Ultime Atome',
    ville: _bruxelles,
  ),
  _cas(
    '$_tt@petracupcake/video/7500646443351510295',
    nom: 'Debra',
    ville: _gand,
  ),
  _cas(
    '$_tt@itsjunemagazine/video/7671188611684945174',
    nom: 'Le ChouChou',
    ville: _gand,
  ),
  _cas(
    '$_tt@gent_foodies/video/7552938031288831264',
    nom: 'Scopa Focacceria',
    ville: _gand,
    adresse: true,
  ),
  _cas(
    '$_tt@sofiekatelijne/video/7396065724873067809',
    nom: 'Toasty',
    ville: _gand,
  ),
  _cas(
    '$_tt@antwerpsefoodspotter/video/7429970855603572001',
    nom: 'Seoul Club House',
    ville: _anvers,
    adresse: true,
  ),
  _cas(
    '$_tt@antwerpsefoodspotter/video/7336840582087642401',
    nom: 'Fidèle',
    ville: _anvers,
    adresse: true,
  ),
  _cas(
    '$_tt@bonnes_adresses_bxl/video/7298695175105252640',
    nom: 'Bella Venezia',
    ville: _mons,
    adresse: true,
  ),
  _cas(
    '$_tt@florine_10028/video/7652059067707362582',
    nom: 'Gangnam',
    ville: _mons,
  ),
  _cas(
    '$_tt@lesamoureuxdelafrite/video/7386667204290333984',
    nom: 'Chez Tonton',
    ville: _mons,
  ),
  _cas(
    '$_tt@lessortiesdecedric/video/7365575847530515745',
    nom: 'Chasse ma Brune',
    ville: _mons,
  ),
  _cas(
    '$_tt@localfoodmarseille/video/7239012935815695642',
    nom: 'Otto',
    ville: _marseille,
    adresse: true,
  ),
  _cas(
    '$_tt@marseilleofficiel13/video/7519097076618218774',
    nom: 'Come Papa',
    ville: _marseille,
  ),
  _cas(
    '$_tt@liane.comme.tarzan/video/7270111124853476641',
    nom: 'La Calanque Blanche',
    ville: _marseille,
  ),
  _cas(
    '$_tt@ciaosettebello/video/7332533410382040353',
    nom: 'Ciao Settebello',
    ville: _mons,
  ),
  _cas(
    '$_tt@petitveau.athismons/video/7438661767384927520',
    nom: 'Petit Veau',
    ville: _paris,
    adresse: true,
  ),
  // Lot Instagram du 2026-12-09 : reels et publications jamais vus,
  // trouvés dans des articles d'Elle Belgique qui les montrent ; le
  // restaurant d'après la publication, son compte et l'article. Les
  // publications d'un restaurant ne disent souvent pas où il est
  // (villeEcrite: false) : l'app cherche alors autour du téléphone.
  _cas(
    '${_ig}reel/C4fZG2otYXx/',
    nom: 'Latypiq',
    ville: _bruxelles,
    villeEcrite: false,
  ),
  _cas('${_ig}reel/C82XIdqNP0Y/', nom: 'Cocina', ville: _bruxelles),
  _cas(
    '${_ig}reel/Da-DC4Yh8ia/',
    nom: 'Brasserie Miroir',
    ville: _bruxelles,
    villeEcrite: false,
  ),
  _cas(
    '${_ig}reel/DAfk8hhII_3/',
    nom: 'Cicciomatto',
    ville: _bruxelles,
    villeEcrite: false,
  ),
  _cas('${_ig}reel/DAQDFXaon1-/', nom: 'Akai', ville: _bruxelles),
  _cas('${_ig}reel/DatmR3zoDwz/', nom: '9 et Voisins', ville: _bruxelles),
  _cas('${_ig}reel/DdT-Xk6IGP1/', nom: 'La Paix', ville: _bruxelles),
  _cas('${_ig}reel/DfKpwB1zd9V/', nom: 'Le Baron Perché', ville: _bruxelles),
  _cas('${_ig}reel/DHdivI_MxG_/', nom: 'Domenica', ville: _bruxelles),
  _cas('${_ig}reel/DIlczHatJNu/', nom: 'Soko', ville: _bruxelles),
  _cas('${_ig}reel/DMpr27fodel/', nom: 'Toma', ville: _liege),
  _cas('${_ig}reel/DOSsKWSCF3M/', nom: 'Al Piccolo Mondo', ville: _bruxelles),
  _cas('${_ig}reel/DRHwMBTiCdj/', nom: 'Domenica', ville: _bruxelles),
  _cas('${_ig}reel/DUDyvWHDJwy/', nom: 'Sun', ville: _bruxelles),
  _cas(
    '${_ig}reel/DY1W-NuIFVt/',
    nom: 'La Fabrique en Ville',
    ville: _bruxelles,
    adresse: true,
  ),
  _cas('${_ig}p/DT5wC46DUql/', nom: 'Liao\'s Food House', ville: _malines),
  _cas(
    '${_ig}p/DTN_89LDQ5F/',
    nom: 'Huggys',
    ville: _bruxelles,
    villeEcrite: false,
  ),
  _cas('${_ig}p/DTxVTFUApBM/', nom: 'Ricotta & Parmesan', ville: _bruxelles),
  _cas('${_ig}p/DUJDOsDDH7T/', nom: 'Ciao', ville: _bruxelles),
  _cas('${_ig}p/DUXrbmekoRB/', nom: 'Frank', ville: _bruxelles),
  _cas('${_ig}p/DV8_-H1kuW_/', nom: 'Arno', ville: _gand),
  _cas('${_ig}p/DViPlzLjMJy/', nom: 'Cocoi', ville: _mons),
  _cas('${_ig}p/DVoY1mKjaUP/', nom: 'Eight', ville: _bruxelles),
  _cas('${_ig}p/DVquUs-CoSV/', nom: 'Take', ville: _malines),
  _cas('${_ig}p/DVszLMpjACQ/', nom: 'Danieli', ville: _liege),
  _cas('${_ig}p/DW02f94EdzX/', nom: 'Bistra', ville: _bruxelles),
  _cas(
    '${_ig}p/DWFFhJhjCIv/',
    nom: 'Bistro Fuego',
    ville: _malines,
    villeEcrite: false,
  ),
  _cas('${_ig}p/DWlwB8UDFMC/', nom: 'Bleu', ville: _bruxelles),
  _cas(
    '${_ig}p/DWqzhIEDPD7/',
    nom: 'Cosmos',
    ville: _bruxelles,
    villeEcrite: false,
  ),
  _cas('${_ig}p/DWr5RHsDaIP/', nom: 'Perbacco', ville: _gand),
  _cas('${_ig}p/DWrH_2SDStJ/', nom: 'Otium', ville: _gand),
  _cas('${_ig}p/DWRmFGLgVTF/', nom: 'Bouillon Brussel', ville: _bruxelles),
  _cas('${_ig}p/DXGv3BODCBT/', nom: 'Grande Piazza', ville: _bruxelles),
  _cas(
    '${_ig}p/DXr53BYlbtj/',
    nom: 'Brasserie Georges',
    ville: _bruxelles,
    villeEcrite: false,
  ),
  _cas('${_ig}p/DXRWm3hiELI/', nom: 'The Merode', ville: _bruxelles),
  _cas(
    '${_ig}p/DXv5-4mjNML/',
    nom: 'Chez Eddy',
    ville: _bruxelles,
    villeEcrite: false,
  ),
  _cas('${_ig}p/DXY0GRiAKFp/', nom: 'Charly\'s Diner', ville: _bruxelles),
  _cas(
    '${_ig}p/DY2K3SuClZ5/',
    nom: 'Poncho',
    ville: _waterloo,
    villeEcrite: false,
  ),
  _cas('${_ig}p/DYpMYa4Fjtq/', nom: 'Le Petit Bon Bon', ville: _bruxelles),
  _cas('${_ig}p/DYrbp82sIZL/', nom: 'Baci', ville: _bruxelles),
];

/// Le nom attendu est-il celui-là ?
bool _memeNom(String piste, String attendu) =>
    correspondanceNom(piste, attendu) == Correspondance.forte ||
    ressemblanceNom(piste, attendu) >= ressemblanceSuffisante;

/// L'annuaire mesuré (ANNUAIRE), branché comme dans l'app ; `null` : aucun.
/// La base locale (SUPABASE_LOCAL) doit avoir son interrupteur
/// (`annuaire_actif`) sur le même monde.
AnnuaireRestaurants? _annuaireMesure() {
  if (_annuaire.isEmpty) return null;
  final source = SourceAnnuaire.depuisNom(_annuaire);
  final client = SupabaseClient(
    const String.fromEnvironment(
      'SUPABASE_LOCAL',
      defaultValue: 'http://127.0.0.1:8797',
    ),
    'local',
  );
  return annuaireRestaurants(
    client,
    source,
    cleGoogle: const String.fromEnvironment('GOOGLE_PLACES_CLE'),
    adresseGoogle: const String.fromEnvironment('GOOGLE_PLACES_URL'),
  );
}

/// Le restaurant attendu est-il celui que Tabl retient, ou l'un des trois
/// premiers proposés, à moins de 25 km de sa ville ?
({bool retenu, bool propose}) _retrouve(RestaurantRepere repere, _Cas cas) {
  bool bon(LieuRestaurant l) {
    if (!_memeNom(l.nom, cas.nom!)) return false;
    final ville = cas.ville;
    if (ville == null || l.latitude == null || l.longitude == null) {
      return true;
    }
    return distanceEnMetres(
          l.latitude!,
          l.longitude!,
          ville.latitude,
          ville.longitude,
        ) <
        25000;
  }

  final trouve = repere.trouve;
  return (
    retenu: trouve != null && bon(trouve),
    propose:
        (trouve != null && bon(trouve)) || repere.candidats.take(3).any(bon),
  );
}

Map<String, dynamic> _lieuJson(LieuRestaurant l) => {
  'nom': l.nom,
  'adresse': l.adresse,
  'ville': l.ville,
  'categories': l.categories,
  'distance_m': l.distanceM?.round(),
};

void main() {
  // Les légendes sont celles d'autres personnes : le fichier reste sur le
  // Mac du propriétaire, hors du dépôt public. Sans lui, rien à rejouer.
  if (!_reseau && !File(_fichier).existsSync()) {
    test(
      'les vraies publications partagées',
      () {},
      skip: '$_fichier absent : relancer avec RESEAU',
    );
    return;
  }

  late _Enregistrement enregistrement;
  // Combien de publications ont leur nom en tête des noms cherchés (le
  // premier qui trouve décide) : affiché à la fin, pour suivre les progrès.
  var enTete = 0;
  var avecNom = 0;
  // Ce que dit la vidéo, seule (sans la légende) : le nom y est-il lu ?
  var parleTrouve = 0;
  var avecParle = 0;
  final pasEnTete = <String>[];
  final annuaire = _annuaireMesure();
  var retenus = 0;
  var proposes = 0;
  final mesures = <Map<String, dynamic>>[];
  // Les recherches dans l'annuaire (chacune se paie chez Google), et
  // combien il en fallait en cherchant tous les noms d'un coup.
  final compteur = annuaire == null ? null : _Compteur(annuaire);
  final ia = annuaire != null && _cleAnthropic.isNotEmpty
      ? _IADirecte(_cleAnthropic)
      : null;
  var dUnCoup = 0;

  setUpAll(() async {
    enregistrement = await _Enregistrement.lire();
    if (!_reseau) return;
    final lecteur = LecteurPublication();
    for (final cas in _publications) {
      if (!const bool.fromEnvironment('RELIRE') &&
          enregistrement.publications.containsKey(cas.lien)) {
        continue;
      }
      final lue = await lecteur.lire(lirePartage(cas.lien)!);
      enregistrement.publications[cas.lien] = {
        'texte': lue.texte,
        'parle': ?lue.texteParle,
        'compte': ?lue.compte,
        'nomCompte': ?lue.nomCompte,
        if (lue.lieu case final lieu?)
          'lieu': {
            'nom': lieu.nom,
            'adresse': lieu.adresse,
            'ville': lieu.ville,
          },
      };
    }
  });

  tearDownAll(() async {
    if (_reseau) await enregistrement.ecrire();
    // ignore: avoid_print
    print('Nom en tête des recherches : $enTete sur $avecNom.');
    // ignore: avoid_print
    print(
      'Nom lu dans ce que dit la vidéo, sans la légende : $parleTrouve sur '
      '$avecParle.',
    );
    if (annuaire != null) {
      // ignore: avoid_print
      print(
        'Dans $_annuaire : retenu d’office $retenus, parmi les 3 premiers '
        '$proposes, sur ${mesures.length}.',
      );
      // ignore: avoid_print
      print(
        'Recherches dans l’annuaire : ${compteur!.recherches} '
        '($dUnCoup en cherchant tous les noms d’un coup).',
      );
      if (ia != null) {
        // ignore: avoid_print
        print('Appels à l’IA : ${ia.appels.length}\n${ia.appels.join('\n')}');
      }
      const fichier = String.fromEnvironment('RESULTATS');
      if (fichier.isNotEmpty) {
        await File(
          fichier,
        ).writeAsString(const JsonEncoder.withIndent(' ').convert(mesures));
      }
    }
    if (const bool.fromEnvironment('DETAILS')) {
      // ignore: avoid_print
      print(pasEnTete.join('\n'));
    }
  });

  for (final cas in _publications) {
    test(cas.lien.replaceFirst(RegExp(r'^https://(www\.)?'), ''), () async {
      final lue = enregistrement.publication(cas.lien);
      expect(lue, isNotNull, reason: 'Pas enregistrée : relancer avec RESEAU');
      final indices = indicesPublication(lue!);
      final repere = await ReperageRestaurant(
        lieux: compteur ?? RechercheLieuServiceSimule(),
        endroits: enregistrement.endroits(),
        ia: ia,
      ).reperer(lue, ici: _ici);
      dUnCoup +=
          indices.noms.length +
          (repere.precis && repere.centre != null ? 1 : 0);
      if (annuaire != null && cas.nom != null) {
        final r = _retrouve(repere, cas);
        if (r.retenu) retenus++;
        if (r.propose) proposes++;
        mesures.add({
          'lien': cas.lien,
          'attendu': cas.nom,
          'retenu': r.retenu,
          'propose': r.propose,
          'recherche': repere.recherche,
          'trouve': repere.trouve == null ? null : _lieuJson(repere.trouve!),
          'candidats': [for (final l in repere.candidats.take(5)) _lieuJson(l)],
        });
      }

      final resume =
          'texte: ${lue.texte?.replaceAll('\n', ' ⏎ ')}\n'
          'parlé: ${lue.texteParle}\n'
          'noms: ${indices.noms}\nadresse: ${indices.adresse}\n'
          'villes: ${indices.villes.map((v) => v.nom).toList()}\n'
          'situé: ${repere.centre} précis: ${repere.precis}';
      if (cas.nom case final nom? when cas.nomEcrit) {
        avecNom++;
        if (lue.texteParle case final parle?) {
          avecParle++;
          if (pistesRestaurant(
            url: lue.url,
            parle: parle,
          ).any((n) => _memeNom(n, nom))) {
            parleTrouve++;
          }
        }
        if (indices.noms.isNotEmpty && _memeNom(indices.noms.first, nom)) {
          enTete++;
        } else {
          pasEnTete.add('$nom ← ${indices.noms}');
        }
        expect(
          indices.noms.any((n) => _memeNom(n, nom)),
          isTrue,
          reason: 'Le nom « $nom » n’est pas lu.\n$resume',
        );
      }
      if (cas.ville case final ville? when cas.villeEcrite) {
        final centre = repere.centre;
        expect(centre, isNotNull, reason: 'Pas située.\n$resume');
        final d = distanceEnMetres(
          centre!.latitude,
          centre.longitude,
          ville.latitude,
          ville.longitude,
        );
        expect(
          d,
          lessThan(25000),
          reason: 'Située à ${d ~/ 1000} km.\n$resume',
        );
      }
      if (cas.adresse) {
        expect(
          repere.precis,
          isTrue,
          reason: 'L’adresse n’est pas située.\n$resume',
        );
      }
    });
  }
}

/// Les publications lues et les réponses de Mapbox, rejouées sans réseau ;
/// avec `RESEAU`, ce qui manque est demandé pour de vrai, puis gardé.
class _Enregistrement {
  _Enregistrement(this.publications, this.reponses);

  final Map<String, dynamic> publications;
  final Map<String, dynamic> reponses;

  static Future<_Enregistrement> lire() async {
    final f = File(_fichier);
    final donnees = f.existsSync()
        ? jsonDecode(await f.readAsString()) as Map<String, dynamic>
        : <String, dynamic>{};
    return _Enregistrement(
      Map<String, dynamic>.from(donnees['publications'] as Map? ?? {}),
      Map<String, dynamic>.from(donnees['mapbox'] as Map? ?? {}),
    );
  }

  Future<void> ecrire() async {
    final donnees = {
      'publications': Map.fromEntries(
        publications.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
      ),
      'mapbox': Map.fromEntries(
        reponses.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
      ),
    };
    await File(
      _fichier,
    ).writeAsString('${const JsonEncoder.withIndent('  ').convert(donnees)}\n');
  }

  PublicationPartagee? publication(String lien) {
    final p = publications[lien] as Map<String, dynamic>?;
    if (p == null) return null;
    final lieu = p['lieu'] as Map<String, dynamic>?;
    return lirePartage(lien)!.avec(
      texte: p['texte'] as String?,
      texteParle: p['parle'] as String?,
      compte: p['compte'] as String?,
      nomCompte: p['nomCompte'] as String?,
      lieu: lieu == null
          ? null
          : LieuTague(
              nom: lieu['nom'] as String,
              adresse: lieu['adresse'] as String?,
              ville: lieu['ville'] as String?,
            ),
    );
  }

  RechercheEndroitService endroits() => _EndroitsEnregistres(this);
}

/// L'IA de la fonction `identifier-restaurant`, appelée directement : sa
/// consigne est lue dans la fonction elle-même (une seule source), la
/// publication lui est présentée de la même façon, et la réponse a le même
/// format imposé.
class _IADirecte implements IdentificationIA {
  _IADirecte(this._cle);

  final String _cle;
  final _client = http.Client();
  final appels = <String>[];

  static final _consigne = () {
    final source = File(
      '../supabase/functions/identifier-restaurant/index.ts',
    ).readAsStringSync();
    return RegExp(
      r'const CONSIGNE = `([\s\S]*?)`;',
    ).firstMatch(source)!.group(1)!;
  }();

  /// Comme `aLire` de la fonction.
  static String _aLire(Map<String, Object> corps) {
    final compte = corps['compte'];
    final morceaux = <(String, Object?)>[
      ('plateforme', corps['plateforme']),
      (
        'compte',
        compte == null
            ? null
            : '@$compte${corps['nomCompte'] == null ? '' : ' (${corps['nomCompte']})'}',
      ),
      ('lieu_tague', corps['lieu']),
      ('legende', corps['texte']),
      ('ce_que_dit_la_video', corps['parle']),
      (
        'noms_deja_essayes_sans_resultat',
        (corps['dejaEssayes'] as List?)?.join(' · '),
      ),
      (
        'lieux_a_l_adresse_de_la_publication',
        (corps['aProximite'] as List?)?.join(' · '),
      ),
    ];
    return [
      for (final (balise, v) in morceaux)
        if (v != null && '$v'.isNotEmpty) '<$balise>\n$v\n</$balise>',
    ].join('\n');
  }

  @override
  Future<LectureIA?> identifier(
    PublicationPartagee publication, {
    List<String> dejaEssayes = const [],
    List<String> aProximite = const [],
  }) async {
    final corps = corpsIdentification(
      publication,
      dejaEssayes: dejaEssayes,
      aProximite: aProximite,
    );
    final reponse = await _client.post(
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'x-api-key': _cle,
        'anthropic-version': '2023-06-01',
        'content-type': 'application/json',
      },
      body: jsonEncode({
        'model': 'claude-haiku-5-5',
        'max_tokens': 1024,
        'output_config': {
          'effort': 'low',
          'format': {
            'type': 'json_schema',
            'schema': {
              'type': 'object',
              'properties': {
                'noms': {
                  'type': 'array',
                  'items': {'type': 'string'},
                },
                'ville': {
                  'type': ['string', 'null'],
                },
              },
              'required': ['noms', 'ville'],
              'additionalProperties': false,
            },
          },
        },
        'system': _consigne,
        'messages': [
          {'role': 'user', 'content': _aLire(corps)},
        ],
      }),
    );
    if (reponse.statusCode != 200) {
      appels.add('${publication.url} → erreur ${reponse.statusCode}');
      return null;
    }
    final message = jsonDecode(utf8.decode(reponse.bodyBytes)) as Map;
    final texte = [
      for (final b in message['content'] as List)
        if (b['type'] == 'text') b['text'],
    ].join();
    final lecture = lectureDepuis(jsonDecode(texte));
    appels.add('${publication.url} → ${lecture?.noms} · ${lecture?.ville}');
    return lecture;
  }
}

/// L'annuaire mesuré, qui compte ce qu'on lui demande.
class _Compteur implements RechercheLieuService {
  _Compteur(this._annuaire);

  final RechercheLieuService _annuaire;
  var recherches = 0;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) {
    recherches++;
    return _annuaire.rechercher(
      texte,
      latitude: latitude,
      longitude: longitude,
    );
  }

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) {
    recherches++;
    return _annuaire.lieuxProches(
      latitude: latitude,
      longitude: longitude,
      rayonM: rayonM,
      limite: limite,
    );
  }

  @override
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom}) =>
      _annuaire.lieuxDansZone(zone, zoom: zoom);

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() =>
      _annuaire.mesLieuxPersonnels();
}

class _EndroitsEnregistres implements RechercheEndroitService {
  _EndroitsEnregistres(this._e);

  final _Enregistrement _e;
  static final _mapbox = RechercheEndroitMapbox(ConfigMapbox.token);

  @override
  Future<List<EndroitTrouve>> chercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    var gardes = _e.reponses[texte] as List<dynamic>?;
    if (gardes == null) {
      if (!_reseau) {
        throw StateError(
          'Mapbox « $texte » pas enregistrée : relancer avec RESEAU',
        );
      }
      final trouves = await _mapbox.chercher(
        texte,
        latitude: latitude,
        longitude: longitude,
      );
      gardes = [
        for (final e in trouves.take(3))
          {
            'nom': e.nom,
            'detail': e.detail,
            'zone': [e.zone.sud, e.zone.ouest, e.zone.nord, e.zone.est],
          },
      ];
      _e.reponses[texte] = gardes;
    }
    return [
      for (final g in gardes.cast<Map<String, dynamic>>())
        EndroitTrouve(
          nom: g['nom'] as String,
          detail: g['detail'] as String?,
          zone: ZoneCarte(
            sud: (g['zone'] as List)[0] as double,
            ouest: (g['zone'] as List)[1] as double,
            nord: (g['zone'] as List)[2] as double,
            est: (g['zone'] as List)[3] as double,
          ),
        ),
    ];
  }
}
