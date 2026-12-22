import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

const _lien = 'https://www.tiktok.com/@a/video/1';

PublicationPartagee _pub(
  String? texte, {
  LieuTague? lieu,
  String url = _lien,
}) => lirePartage(url)!.avec(texte: texte, lieu: lieu);

LieuRestaurant _lieu(String nom, double lat, double lng) => LieuRestaurant(
  nom: nom,
  ville: '',
  fsqPlaceId: 'fsq-$nom-$lat',
  latitude: lat,
  longitude: lng,
);

void main() {
  group('indices d\'une publication', () {
    test('le lieu tagué : son nom d\'abord, son adresse, sa ville (sûre)', () {
      final i = indicesPublication(
        _pub(
          '📍 Les Brigittines, Bruxelles\nLes Brigittines Bruxelles centre',
          lieu: const LieuTague(
            nom: 'Les Brigittines',
            adresse: 'Pl. de la Chapelle 5, 1000 Bruxelles, Belgique',
            ville: 'Bruxelles',
          ),
        ),
      );
      expect(i.noms.first, 'Les Brigittines');
      expect(i.adresse, 'Pl. de la Chapelle 5, 1000 Bruxelles, Belgique');
      expect(i.villes.first, (nom: 'Bruxelles', sure: true));
    });

    test('ce que dit la vidéo : le nom et la ville, après la légende', () {
      final i = indicesPublication(
        _pub('Trop bon 😍').avec(
          texteParle:
              'À Lyon, on est juste trop fort. Alors venez avec moi, je vous '
              'emmène chez Casa dans le 8e.',
        ),
      );
      expect(i.noms, contains('Casa'));
      expect(i.villes, contains((nom: 'Lyon', sure: false)));
    });

    test('une adresse dans la légende, avec son code postal', () {
      expect(
        adresseDansTexte(
          'Nouveau restaurant à Bruxelles 🦋 Ch.D’Haecht 45, 1210 - L’ILLUSION',
        ),
        'Ch.D’Haecht 45, 1210',
      );
      expect(
        adresseDansTexte('On a adoré, 12 rue de la Paix, 75002 Paris !'),
        '12 rue de la Paix, 75002 Paris',
      );
      expect(
        adresseDansTexte('Je suis allé rue Neuve 12, 1000 Bruxelles hier'),
        'rue Neuve 12, 1000 Bruxelles',
      );
      // Pas de rue : rien.
      expect(adresseDansTexte('Menu à 45, 1210 calories'), isNull);
      expect(adresseDansTexte('Le 12 à Bruxelles'), isNull);
      // Sans code postal : suivie de « à Ville », ou après une épingle.
      expect(
        adresseDansTexte('Rue Neuve 12 à Bruxelles'),
        'Rue Neuve 12, Bruxelles',
      );
      expect(
        adresseDansTexte('Da Marina, installé Rue St-Remy 4-6 à Liège📍'),
        'Rue St-Remy 4-6, Liège',
      );
      expect(
        adresseDansTexte('Smala 📍 Place de la Duchesse de Brabant 17'),
        'Place de la Duchesse de Brabant 17',
      );
      expect(
        adresseDansTexte('📍47 Rue de Gand à Lille'),
        '47 Rue de Gand, Lille',
      );
      // Ni une phrase avec un chiffre.
      expect(adresseDansTexte('📍 Ouvert 7j/7 dès 12h'), isNull);
    });

    test('l\'adresse en entier, pour le géocodage', () {
      expect(
        adresseEnEntier('Ch.D’Haecht 45, 1210', ville: 'Bruxelles'),
        'Chaussée d’Haecht 45, 1210 Bruxelles',
      );
      expect(
        adresseEnEntier('Pl. de la Chapelle 5, 1000 Bruxelles', ville: 'Liège'),
        'Place de la Chapelle 5, 1000 Bruxelles',
      );
      expect(
        adresseEnEntier('Av. Louise 120, 1050'),
        'Avenue Louise 120, 1050',
      );
      expect(motDeLaRue('Chaussée d’Haecht 45, 1210 Bruxelles'), 'haecht');
      expect(motDeLaRue('Place de la Chapelle 5, 1000 Bruxelles'), 'chapelle');
    });

    test('la commune d\'une adresse', () {
      expect(
        villeDeLAdresse('Pl. de la Chapelle 5, 1000 Bruxelles, Belgique'),
        'Bruxelles',
      );
      expect(villeDeLAdresse('Ch.D’Haecht 45, 1210'), isNull);
    });

    test('les villes d\'une légende : candidates, à vérifier', () {
      expect(villesDansTexte('Nouveau restaurant à Bruxelles 🦋'), [
        'Bruxelles',
      ]);
      expect(
        villesDansTexte('Restaurant Kabuki dans le centre de Bruxelles.'),
        ['Bruxelles'],
      );
      expect(villesDansTexte('Where to eat in Brussels: Nightshop'), [
        'Brussels',
      ]);
      expect(villesDansTexte('au cœur de Liège'), ['Liège']);
      expect(villesDansTexte('Chez Léon 1893 | Brussels'), ['Brussels']);
      expect(
        villesDansTexte('Zeyya Restaurant : Le spot à Bruxelles | TikTok'),
        ['Bruxelles'],
      );
      expect(
        villesDansTexte(
          'Dining at Brussels\' Oldest Restaurant Since 1893 — Chez Leon #shorts',
        ),
        ['Brussels', 'shorts'],
      );
      // #food, #fyp, #brusselsfood… : jamais une ville.
      expect(villesDansTexte('trop bon #bruxelles #food #fyp #brusselsfood'), [
        'bruxelles',
      ]);
    });

    test('les villes les plus sûres d\'abord', () {
      // Un code postal et sa commune, sans la phrase qui suit.
      expect(
        villesDansTexte('📍Rue des Compagnons, 7000 Mons Un jardin caché'),
        allOf(contains('Mons'), isNot(contains('Mons Un'))),
      );
      expect(
        villesDansTexte('Route des Goudes, 13008 Marseille'),
        contains('Marseille'),
      );
      // Un titre en capitales.
      expect(
        villesDansTexte('LYON | Un nouveau restaurant près de Confluence'),
        ['Lyon', 'Confluence'],
      );
      // La ville au bout d'un compte cité.
      expect(
        villesDansTexte('chez @gratin.bxl, place du Châtelain'),
        contains('Bruxelles'),
      );
      // Ni une comparaison, ni la bio, ni une année suivie d'une ligne.
      expect(
        villesDansTexte('la vraie Carbonara, comme à Rome'),
        isNot(contains('Rome')),
      );
      expect(villesDansTexte('BOOKING IN BIO 🍸'), isEmpty);
      expect(
        villesDansTexte('Jeudi 4 juillet 2024\nCocina Flagey 7° compleanno'),
        isNot(contains('Cocina Flagey')),
      );
      // Collée au bout d'un compte cité.
      expect(villesDansTexte('[ @domenicabrussels ]'), contains('Brussels'));
      // « D'Hooge » : un nom de famille.
      expect(villesDansTexte('Debra D\'Hooge'), isNot(contains('Hooge')));
    });

    test(
      'ni la commune de l\'adresse, ni « Votre… » ; le compte en dernier',
      () {
        final indices = indicesPublication(
          _pub(
            'Votre nouvelle adresse préférée 📍Situé à Carrefour Athis Mons 180 '
            'Avenue François Mitterand 91200 Athis Mons',
            url: 'https://www.tiktok.com/@petitveau.athismons/video/1',
          ),
        );
        expect(indices.noms, isNot(contains('Athis Mons')));
        expect(
          indices.noms,
          isNot(contains('Votre nouvelle adresse préférée')),
        );
        expect(indices.noms.last, 'petitveau athis');
      },
    );

    test('le compte qui publie (Instagram) : d\'abord, sauf s\'il en cite '
        'un autre', () {
      PublicationPartagee pub(String texte, String compte, String nom) =>
          lirePartage(
            'https://www.instagram.com/p/x/',
          )!.avec(texte: texte, compte: compte, nomCompte: nom);
      final seul = indicesPublication(
        pub('La dolce vita is in the air ☀️', 'grande_piazza', 'Grande Piazza'),
      );
      expect(seul.noms.first, 'Grande Piazza');
      final cite = indicesPublication(
        pub(
          'Chez @sun.brussels , on fait les choses sérieusement',
          'bruxelles_secrete_',
          'Bruxelles Secrète',
        ),
      );
      expect(cite.noms.first, isNot('Bruxelles Secrète'));
      expect(cite.noms, contains('Bruxelles Secrète'));
      // Sa ville aussi.
      expect(
        indicesPublication(
          pub('Our first seasonal menu', 'danieli.liege', 'DANIELI'),
        ).villes.map((v) => v.nom),
        contains('Liege'),
      );
    });

    test('un quartier tagué n\'est pas un restaurant', () {
      expect(
        lieuTagueRestaurant('Gent City Center', 'Korenmarkt 1, 9000 Gent'),
        isFalse,
      );
    });

    test('un lien Google Maps : l\'endroit du lieu, sinon de la carte', () {
      expect(
        positionDansLien(
          'https://www.google.com/maps/place/X/@50.6,5.5,17z/data=!3d50.6411!4d5.5712',
        ),
        (latitude: 50.6411, longitude: 5.5712),
      );
      expect(
        positionDansLien('https://www.google.com/maps/place/X/@50.6,5.5,17z'),
        (latitude: 50.6, longitude: 5.5),
      );
      expect(positionDansLien(_lien), isNull);
    });
  });

  group('indices, d\'après de vraies publications', () {
    test(
      'le lieu tagué : un restaurant, pas une gare, un quartier, un pont',
      () {
        expect(
          lieuTagueRestaurant('Zeyya', 'Rue de la Cathédrale 12, 4000 Liège'),
          isTrue,
        );
        expect(
          lieuTagueRestaurant(
            'Bruxelles-Central',
            'Carr. de l\'Europe, 1000 Bruxelles',
          ),
          isFalse,
        );
        expect(lieuTagueRestaurant('Karreveld', '1080 Molenbeek'), isFalse);
        expect(
          lieuTagueRestaurant(
            'Pont Gray-Couronne',
            'Rue Kerckx 178, 1050 Ixelles',
          ),
          isFalse,
        );
        expect(lieuTagueRestaurant('Smala', null), isFalse);
      },
    );

    test('les adresses écrites autrement', () {
      expect(
        adresseEnEntier('2 Cr Saint-Martin, 69002 Lyon'),
        '2 Cours Saint-Martin, 69002 Lyon',
      );
      expect(
        adresseDansTexte('Halal ✔️ 9b Quai Antoine Riboud, 69002 LYON 📍'),
        '9b Quai Antoine Riboud, 69002 LYON',
      );
      expect(
        adresseDansTexte('Stellar 🪐 45 rue Saint Sebastien 75011 Paris 📍'),
        '45 rue Saint Sebastien, 75011 Paris',
      );
      // Une faute dans la légende (« Ramparts ») : un autre mot de la rue
      // suffit pour reconnaître l'endroit trouvé.
      expect(motsDeLaRue('3 rue des Ramparts d’Ainay, 69002 Lyon'), [
        'ramparts',
        'ainay',
      ]);
    });

    test('les villes : en capitales, entre virgules ; pas une rue', () {
      expect(
        villesDansTexte('SUSHI BAR HALAL SUR BRUXELLES 👀'),
        contains('Bruxelles'),
      );
      expect(villesDansTexte('Wagon, Lille'), contains('Lille'));
      expect(
        villesDansTexte('📍47 Rue de Gand à Lille'),
        isNot(contains('Gand')),
      );
    });
  });

  group('le nom', () {
    test('forte : le même, ou l\'un commence par l\'autre', () {
      expect(
        correspondanceNom('L’ILLUSION', "L'Illusion"),
        Correspondance.forte,
      );
      expect(
        correspondanceNom('Kabuki', 'Kabuki Japanese Kitchen'),
        Correspondance.forte,
      );
      expect(
        correspondanceNom(
          'Les Brigittines',
          "Les Brigittines 'Aux Marches de la Chapelle'",
        ),
        Correspondance.forte,
      );
      expect(correspondanceNom('L’ILLUSION', 'Illusion'), Correspondance.forte);
      expect(
        correspondanceNom('Le Comptoir', 'Comptoir'),
        Correspondance.forte,
      );
      expect(
        correspondanceNom('Nightshop Brussels', 'Nightshop'),
        Correspondance.forte,
      );
    });

    test('forte : le nom avant ce qu\'un annuaire y ajoute', () {
      expect(
        correspondanceNom('Frany', 'FRANY | Brunch & Coffee'),
        Correspondance.forte,
      );
      expect(
        correspondanceNom(
          'CHOUKRAN - Restaurant Marocain, Paris 9',
          'Choukran Club',
        ),
        Correspondance.forte,
      );
    });

    test('forte : le quartier, puis le nom', () {
      expect(
        correspondanceNom('Squadra Cocina', 'Cocina Flagey - Squadra Cocina'),
        Correspondance.forte,
      );
      expect(normaliserNom('SŪN'), 'sun');
    });

    test('forte : un compte collé, jusqu\'à la fin d\'un mot', () {
      expect(
        correspondanceNom('afole', 'A folé Saint Ouen'),
        Correspondance.forte,
      );
      expect(
        correspondanceNom('petitveau athis', 'Petit Veau'),
        Correspondance.forte,
      );
      // Pas au milieu d'un mot.
      expect(correspondanceNom('afol', 'A folé'), Correspondance.aucune);
      expect(
        correspondanceNom('petitve', 'Petit Veau'),
        isNot(Correspondance.forte),
      );
    });

    test('partielle ou aucune', () {
      expect(
        correspondanceNom('Brigittines', 'Aux Brigittines Marché'),
        Correspondance.partielle,
      );
      expect(correspondanceNom('Kabuki', 'Kabul'), Correspondance.aucune);
      expect(
        correspondanceNom('Kabuki', 'Bie Brigitte'),
        Correspondance.aucune,
      );
    });
  });

  group('sans doute possible', () {
    const bruxelles = (latitude: 50.85, longitude: 4.35);

    test('une adresse : de ce nom à moins de 300 m', () {
      final pres = _lieu('Yamato', 50.8501, 4.3502);
      final loin = _lieu('Yamato', 50.86, 4.35);
      expect(
        restaurantCertain(
          'Yamato',
          [loin, pres],
          centre: bruxelles,
          precis: true,
        ),
        pres,
      );
      expect(
        restaurantCertain('Yamato', [loin], centre: bruxelles, precis: true),
        isNull,
      );
    });

    test('une ville : le seul de ce nom, sinon on choisit', () {
      final ici = _lieu('Kabuki', 50.848, 4.353);
      final anvers = _lieu('Kabuki', 51.219, 4.403);
      expect(
        restaurantCertain(
          'Kabuki',
          [anvers, ici],
          centre: bruxelles,
          precis: false,
        ),
        ici,
      );
      final autre = _lieu('Kabuki', 50.83, 4.36);
      expect(
        restaurantCertain(
          'Kabuki',
          [ici, autre],
          centre: bruxelles,
          precis: false,
        ),
        isNull,
      );
    });

    test('un nom seul, ou un nom différent : jamais', () {
      final ici = _lieu('Kabuki', 50.848, 4.353);
      expect(
        restaurantCertain('Kabuki', [ici], centre: null, precis: false),
        isNull,
      );
      expect(
        restaurantCertain('Kabul', [ici], centre: bruxelles, precis: true),
        isNull,
      );
    });

    test('le plus probable : le plus ressemblant, puis le plus près', () {
      final bouillon = _lieu('Bouillon', 50.848, 4.347);
      final bouillonBxl = _lieu('Bouillon Bruxelles', 50.849, 4.350);
      expect(
        restaurantProbable(
          'Bouillon Brussel',
          [bouillon, bouillonBxl],
          centre: null,
          precis: false,
        ),
        bouillonBxl,
      );
      final pres = _lieu('Exki', 50.846, 4.352);
      final loin = _lieu('Exki', 50.830, 4.359);
      expect(
        restaurantProbable(
          'Exki',
          [loin, pres],
          centre: bruxelles,
          precis: false,
        ),
        pres,
      );
      // Une chaîne, sans ville : le plus près d'ici.
      final huggysLiege = _lieu('HUGGYS Liège', 50.64, 5.57);
      final huggysBxl = _lieu(
        'HUGGYS Bruxelles 1 - arrêt Legrand',
        50.82,
        4.37,
      );
      expect(
        restaurantProbable(
          'HUGGYS',
          [huggysLiege, huggysBxl],
          centre: null,
          precis: false,
          ici: bruxelles,
        ),
        huggysBxl,
      );
      // Sans ville : le premier de la recherche.
      final anvers = _lieu('Kabuki', 51.219, 4.403);
      final bxl = _lieu('Kabuki', 50.848, 4.353);
      expect(
        restaurantProbable(
          'Kabuki',
          [anvers, bxl],
          centre: null,
          precis: false,
        ),
        anvers,
      );
    });

    test('le plus probable : jamais un autre nom, ni loin d\'une adresse '
        'connue', () {
      expect(
        restaurantProbable(
          'Kabuki',
          [_lieu('Kabul', 50.85, 4.35)],
          centre: null,
          precis: false,
        ),
        isNull,
      );
      expect(
        restaurantProbable(
          'Illusion',
          [_lieu('Illusion Bar', 50.8563, 4.3537)],
          centre: (latitude: 50.856, longitude: 4.3684),
          precis: true,
        ),
        isNull,
      );
      // Hors de la ville, non plus.
      expect(
        restaurantProbable(
          'Kabuki',
          [_lieu('Kabuki', 51.219, 4.403)],
          centre: bruxelles,
          precis: false,
        ),
        isNull,
      );
    });

    test('la ressemblance de deux noms', () {
      expect(ressemblanceNom('Illusion', 'L’ILLUSION'), 1);
      expect(
        ressemblanceNom('Bouillon Brussel', 'Bouillon Bruxelles'),
        greaterThan(ressemblanceNom('Bouillon Brussel', 'Bouillon')),
      );
      expect(
        ressemblanceNom('Kabuki', 'Kabul'),
        lessThan(ressemblanceSuffisante),
      );
    });

    test('les candidats : le nom d\'abord, puis le plus près', () {
      final kabul = _lieu('Kabul', 50.8500, 4.3500);
      final loin = _lieu('Kabuki', 51.2, 4.4);
      final pres = _lieu('Kabuki', 50.84, 4.35);
      expect(classerCandidats('Kabuki', [kabul, loin, pres], bruxelles), [
        pres,
        loin,
        kabul,
      ]);
    });
  });

  group('le repérage', () {
    test('le lieu tagué situé à son adresse : trouvé', () async {
      final brigittines = _lieu('Les Brigittines', 50.8419, 4.3496);
      final reperage = ReperageRestaurant(
        lieux: _Recherche(
          parNom: {
            'les brigittines': [_lieu('Bie Brigitte', 50.5, 5.5), brigittines],
          },
        ),
        endroits: _Endroits({
          'place de la chapelle 5, 1000 bruxelles': const ZoneCarte(
            sud: 50.834,
            ouest: 4.342,
            nord: 50.850,
            est: 4.358,
          ),
        }),
      );
      final repere = await reperage.reperer(
        _pub(
          '📍 Les Brigittines, Bruxelles',
          lieu: const LieuTague(
            nom: 'Les Brigittines',
            adresse: 'Pl. de la Chapelle 5, 1000 Bruxelles',
            ville: 'Bruxelles',
          ),
        ),
      );
      expect(repere.trouve, brigittines);
      expect(repere.precis, isTrue);
      expect(repere.candidats.first, brigittines);
    });

    test(
      'le compte Instagram du restaurant, situé par sa bio : trouvé',
      () async {
        // « lebistrotans », Rue de l’Yser 390 à Ans : l'annuaire l'appelle
        // « Le Bistrot Ans » ; un autre Bistrot, à Liège, ne l'est pas.
        final bistrotAns = _lieu('Le Bistrot Ans', 50.6603, 5.5163);
        final reperage = ReperageRestaurant(
          lieux: _Recherche(
            parNom: {
              'lebistrotans': [
                _lieu('Le Bistrot', 50.6400, 5.5700),
                bistrotAns,
              ],
            },
          ),
          endroits: _Endroits({
            'rue de l’yser 390, 4430 ans': const ZoneCarte(
              sud: 50.6598,
              ouest: 5.5158,
              nord: 50.6608,
              est: 5.5168,
            ),
          }),
        );
        final repere = await reperage.reperer(
          _pub(
            'Good food and good friends 🤍 #food#halalfood#liege#liegerestaurant',
            url: 'https://www.instagram.com/reel/CvMu0HtNFWQ/',
            lieu: const LieuTague(
              nom: 'lebistrotans',
              adresse: 'Rue de l’Yser 390, 4430 Ans',
              ville: 'Ans',
            ),
          ),
        );
        expect(repere.trouve, bistrotAns);
        expect(repere.precis, isTrue);
        expect(repere.recherche, 'lebistrotans');
      },
    );

    test('un compte et son nom : les mêmes lettres sans les espaces', () {
      expect(
        correspondanceNom('lebistrotans', 'Le Bistrot Ans'),
        Correspondance.forte,
      );
      expect(correspondanceNom('chezleon', 'Chez Léon'), Correspondance.forte);
      expect(
        correspondanceNom('lebistrotans', 'Le Bistrot'),
        isNot(Correspondance.forte),
      );
    });

    test('une adresse ailleurs (une autre rue) ne situe pas', () async {
      final illusion = _lieu('Illusion', 50.8557, 4.3684);
      final reperage = ReperageRestaurant(
        lieux: _Recherche(
          parNom: {
            'l’illusion': [illusion, _lieu('Illusion Bar', 50.85, 4.34)],
          },
        ),
        endroits: _Endroits(
          {
            'chaussée d’haecht 45, 1210 bruxelles': const ZoneCarte(
              sud: 45.018,
              ouest: -77.953,
              nord: 45.034,
              est: -77.937,
            ),
            'bruxelles': const ZoneCarte(
              sud: 50.79,
              ouest: 4.29,
              nord: 50.91,
              est: 4.44,
            ),
          },
          noms: {'chaussée d’haecht 45, 1210 bruxelles': '1210 45'},
        ),
      );
      final repere = await reperage.reperer(
        _pub(
          'Nouveau restaurant à Bruxelles 🦋 Ch.D’Haecht 45, 1210 - L’ILLUSION',
        ),
      );
      // Situé dans la ville seulement : le plus ressemblant, pas « Illusion
      // Bar ».
      expect(repere.precis, isFalse);
      expect(repere.trouve, illusion);
    });

    test('l\'adresse abrégée, en entier, puis le restaurant tout près', () async {
      final illusion = _lieu('Illusion', 50.8557, 4.3684);
      final reperage = ReperageRestaurant(
        lieux: _Recherche(
          parNom: {
            'l’illusion': [_lieu('Illusion Bar', 50.85, 4.34), illusion],
          },
        ),
        endroits: _Endroits(
          {
            'chaussée d’haecht 45, 1210 bruxelles': const ZoneCarte(
              sud: 50.84798,
              ouest: 4.36043,
              nord: 50.86398,
              est: 4.37643,
            ),
          },
          noms: {
            'chaussée d’haecht 45, 1210 bruxelles': 'Chaussée de Haecht 45',
          },
        ),
      );
      final repere = await reperage.reperer(
        _pub(
          'Nouveau restaurant à Bruxelles 🦋 Ch.D’Haecht 45, 1210 - L’ILLUSION',
        ),
      );
      expect(repere.precis, isTrue);
      expect(repere.trouve, illusion);
    });

    test(
      'une ville devinée doit porter son nom (#food n\'est pas une ville)',
      () async {
        final reperage = ReperageRestaurant(
          lieux: _Recherche(
            parNom: {
              'kabuki': [_lieu('Kabuki', 50.848, 4.353)],
            },
          ),
          endroits: _Endroits(
            {'food': const ZoneCarte(sud: 40, ouest: 0, nord: 41, est: 1)},
            noms: {'food': 'Saint-Jean-de-Fos'},
          ),
        );
        final repere = await reperage.reperer(_pub('Restaurant Kabuki #food'));
        expect(repere.centre, isNull);
        // Sans ville, le plus probable quand même : on peut se reprendre.
        expect(repere.trouve?.nom, 'Kabuki');
      },
    );

    test('une ville sous un autre nom : crue seulement près d\'ici', () async {
      ReperageRestaurant reperage() => ReperageRestaurant(
        lieux: _Recherche(parNom: const {}),
        endroits: _Endroits(
          {
            'brussels': const ZoneCarte(
              sud: 50.79,
              ouest: 4.29,
              nord: 50.91,
              est: 4.44,
            ),
          },
          noms: {'brussels': 'Bruxelles'},
        ),
      );
      final pub = _pub('Dining at Brussels\' Oldest Restaurant — Chez Leon');
      final liege = (latitude: 50.63, longitude: 5.57);
      final lisbonne = (latitude: 38.72, longitude: -9.14);
      expect((await reperage().reperer(pub, ici: liege)).centre, isNotNull);
      expect((await reperage().reperer(pub, ici: lisbonne)).centre, isNull);
      expect((await reperage().reperer(pub)).centre, isNull);
    });

    test(
      'les noms l\'un après l\'autre : le premier qui trouve décide',
      () async {
        final recherche = _Recherche(
          parNom: {
            'le comptoir': [_lieu('Le Comptoir', 50.6, 5.5)],
          },
        );
        final repere = await ReperageRestaurant(
          lieux: recherche,
        ).reperer(_pub('Trop bon chez Inconnu Total\nmerci @le_comptoir'));
        expect(recherche.cherches, ['Inconnu Total', 'le comptoir']);
        expect(repere.recherche, 'le comptoir');
        expect(repere.trouve?.nom, 'Le Comptoir');
      },
    );

    test('rien de retenu : une seconde fois avec la ville', () async {
      final gangnam = _lieu('Gangnam', 50.4535, 3.9560);
      final recherche = _Recherche(
        parNom: {
          'gangnam mons': [gangnam],
        },
      );
      final repere = await ReperageRestaurant(
        lieux: recherche,
        endroits: _Endroits({
          'mons': const ZoneCarte(
            sud: 50.40,
            ouest: 3.90,
            nord: 50.50,
            est: 4.0,
          ),
        }),
      ).reperer(_pub('Nouveau restaurant Coréen à Mons : Gangnam 😋'));
      expect(recherche.cherches, containsAll(['Gangnam', 'Gangnam Mons']));
      expect(repere.trouve, gangnam);
    });

    test('une adresse précise, et seulement le compte qui publie : ce qui s\'y '
        'trouve', () async {
      final panda = _lieu('Panda Wok', 50.6500, 5.5550);
      final repere =
          await ReperageRestaurant(
            lieux: _Recherche(
              parNom: {
                'empereur zi': [_lieu('L’Empereur', 50.64, 5.57)],
              },
              proches: [panda],
            ),
            endroits: _Endroits({
              'rue d’ans 103, 4000 liège': const ZoneCarte(
                sud: 50.645,
                ouest: 5.550,
                nord: 50.655,
                est: 5.560,
              ),
            }),
          ).reperer(
            _pub(
              'Le meilleur wok 📍 Rue d’Ans 103, 4000 Liège',
              url: 'https://www.tiktok.com/@empereur_zi/video/1',
            ),
          );
      expect(repere.trouve, isNull);
      expect(repere.candidats.first, panda);
    });

    test('le premier nom trouve : les autres ne sont pas cherchés', () async {
      final recherche = _Recherche(
        parNom: {
          'le comptoir': [_lieu('Le Comptoir', 50.6, 5.5)],
        },
      );
      final repere = await ReperageRestaurant(
        lieux: recherche,
      ).reperer(_pub('Trop bon chez Le Comptoir\nmerci @autre_resto @encore'));
      expect(recherche.cherches, ['Le Comptoir']);
      expect(repere.trouve?.nom, 'Le Comptoir');
    });

    group('l\'IA en dernier recours', () {
      test(
        'rien de retenu : le nom qu\'elle lit, cherché comme les autres',
        () async {
          final panda = _lieu('Panda Wok', 50.65, 5.55);
          final ia = _IA((noms: ['Panda Wok', 'Inconnu Total'], ville: null));
          final repere = await ReperageRestaurant(
            lieux: _Recherche(
              parNom: {
                'panda wok': [panda],
              },
            ),
            ia: ia,
          ).reperer(_pub('📍 Inconnu Total, le panda walk'));
          expect(repere.trouve, panda);
          // Elle sait ce qui a déjà été cherché ; on ne le recherche pas.
          expect(ia.essayes.single, contains('Inconnu Total'));
        },
      );

      test(
        'à une adresse précise : ce qui s\'y trouve lui est donné',
        () async {
          // La vidéo dit « panda walk » : aucune règle ne le lit.
          final panda = _lieu('Panda Wok', 50.6500, 5.5550);
          final ia = _IA((noms: ['Panda Wok'], ville: 'Liège'));
          final repere =
              await ReperageRestaurant(
                lieux: _Recherche(parNom: const {}, proches: [panda]),
                endroits: _Endroits({
                  'rue d’ans 103, 4000 liège': const ZoneCarte(
                    sud: 50.645,
                    ouest: 5.550,
                    nord: 50.655,
                    est: 5.560,
                  ),
                }),
                ia: ia,
              ).reperer(
                _pub(
                  'Un buffet, le panda walk 📍 Rue d’Ans 103, 4000 Liège',
                  url: 'https://www.tiktok.com/@empereur_zi/video/1',
                ),
              );
          expect(ia.aProximite.single, ['Panda Wok']);
          expect(repere.trouve, panda);
        },
      );

      test('un nom qu\'elle donne doit se lire dans la publication', () {
        final pub = lirePartage('https://www.tiktok.com/@koulhalal/video/1')!
            .avec(
              texte: 'La Braza, 222 Rue Des Postes, 59000 Lille #poulet',
              texteParle: 'on a testé le panda walk',
            );
        expect(nomTireDeLaPublication('La Braza', pub, ville: 'Lille'), isTrue);
        expect(nomTireDeLaPublication('Panda Wok', pub), isTrue);
        // La porte à côté, que la publication ne nomme pas.
        expect(nomTireDeLaPublication('Chicken Spot', pub), isFalse);
        expect(
          nomTireDeLaPublication('Restaurant Lille', pub, ville: 'Lille'),
          isTrue,
        );
      });

      test('retenu par les règles : elle n\'est pas appelée', () async {
        final ia = _IA((noms: ['Autre'], ville: null));
        final repere = await ReperageRestaurant(
          lieux: _Recherche(
            parNom: {
              'le comptoir': [_lieu('Le Comptoir', 50.6, 5.5)],
            },
          ),
          ia: ia,
        ).reperer(_pub('Trop bon chez Le Comptoir'));
        expect(repere.trouve?.nom, 'Le Comptoir');
        expect(ia.essayes, isEmpty);
      });

      test('sa ville situe la recherche', () async {
        final mons = _lieu('Gangnam', 50.4535, 3.9560);
        final seoul = _lieu('Gangnam', 37.50, 127.03);
        final repere =
            await ReperageRestaurant(
              lieux: _Recherche(
                parNom: {
                  'gangnam': [seoul, mons],
                },
              ),
              endroits: _Endroits({
                'mons': const ZoneCarte(
                  sud: 50.40,
                  ouest: 3.90,
                  nord: 50.50,
                  est: 4.0,
                ),
              }),
              ia: _IA((noms: ['Gangnam'], ville: 'Mons')),
            ).reperer(
              _pub('Le meilleur coréen').avec(texteParle: 'on est au gangnam'),
            );
        expect(repere.trouve, mons);
      });

      test('indisponible, ou rien à lire : comme sans elle', () async {
        final indisponible = await ReperageRestaurant(
          lieux: _Recherche(parNom: const {}),
          ia: _IA(null),
        ).reperer(_pub('📍 Inconnu'));
        expect(indisponible.recherche, 'Inconnu');
        expect(indisponible.candidats, isEmpty);
        final ia = _IA((noms: ['Bibo'], ville: null));
        await ReperageRestaurant(
          lieux: _Recherche(parNom: const {}),
          ia: ia,
        ).reperer(_pub(null));
        expect(ia.essayes, isEmpty);
      });
    });

    test('rien : le dernier nom reste à chercher', () async {
      final repere = await ReperageRestaurant(
        lieux: _Recherche(parNom: const {}),
      ).reperer(_pub('📍 Inconnu'));
      expect(repere.candidats, isEmpty);
      expect(repere.recherche, 'Inconnu');
    });
  });
}

class _IA implements IdentificationIA {
  _IA(this.lecture);

  final LectureIA? lecture;

  /// Ce qu'on lui a dit avoir déjà cherché, et ce qui est à l'adresse, à
  /// chaque appel.
  final essayes = <List<String>>[];
  final aProximite = <List<String>>[];

  @override
  Future<LectureIA?> identifier(
    PublicationPartagee publication, {
    List<String> dejaEssayes = const [],
    List<String> aProximite = const [],
  }) async {
    essayes.add(dejaEssayes);
    this.aProximite.add(aProximite);
    return lecture;
  }
}

class _Recherche extends RechercheLieuServiceSimule {
  _Recherche({required this.parNom, this.proches = const []});

  final Map<String, List<LieuRestaurant>> parNom;
  final List<LieuRestaurant> proches;
  final cherches = <String>[];

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async => proches;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    cherches.add(texte);
    return parNom[texte.toLowerCase()] ?? const [];
  }
}

class _Endroits implements RechercheEndroitService {
  _Endroits(this.zones, {this.noms = const {}});

  final Map<String, ZoneCarte> zones;
  final Map<String, String> noms;

  @override
  Future<List<EndroitTrouve>> chercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    final cle = texte.toLowerCase();
    final zone = zones[cle];
    if (zone == null) return const [];
    return [EndroitTrouve(nom: noms[cle] ?? texte, zone: zone)];
  }
}
