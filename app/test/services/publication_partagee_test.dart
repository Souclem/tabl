import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('lirePartage', () {
    test('le lien seul, et sa plateforme', () {
      final cas = {
        'https://www.tiktok.com/@bibo/video/7300000000000000000':
            PlateformePublication.tiktok,
        'https://vm.tiktok.com/ZGJabc123/': PlateformePublication.tiktok,
        'https://www.instagram.com/reel/C9xYz/?igsh=abc':
            PlateformePublication.instagram,
        'https://www.facebook.com/share/r/1AbC/':
            PlateformePublication.facebook,
        'https://fb.watch/abc/': PlateformePublication.facebook,
        'https://youtube.com/shorts/AbC_123?si=x':
            PlateformePublication.youtube,
        'https://youtu.be/AbC_123': PlateformePublication.youtube,
        'https://www.snapchat.com/spotlight/W7_EDlXW':
            PlateformePublication.snapchat,
        'https://maps.app.goo.gl/AbCdEf': PlateformePublication.googleMaps,
        'https://www.google.com/maps/place/Le+Comptoir/@50.6,5.5,17z':
            PlateformePublication.googleMaps,
        'https://pin.it/abc': PlateformePublication.pinterest,
        'https://x.com/bibo/status/1': PlateformePublication.x,
        'https://www.threads.net/@bibo/post/abc': PlateformePublication.threads,
        'https://www.lesoir.be/article': PlateformePublication.autre,
      };
      for (final MapEntry(key: lien, value: plateforme) in cas.entries) {
        final p = lirePartage(lien);
        expect(p?.url, lien, reason: lien);
        expect(p?.plateforme, plateforme, reason: lien);
        expect(p?.texte, isNull, reason: lien);
      }
    });

    test('une recherche Google n\'est pas Google Maps', () {
      expect(
        lirePartage('https://www.google.com/search?q=ramen')?.plateforme,
        PlateformePublication.autre,
      );
    });

    test('du texte autour : le lien, puis le reste', () {
      final p = lirePartage(
        'Regarde ce TikTok ! https://vm.tiktok.com/ZGJabc123/. Trop bon',
      );
      expect(p?.url, 'https://vm.tiktok.com/ZGJabc123/');
      expect(p?.texte, 'Regarde ce TikTok ! Trop bon');
    });

    test('un lien http devient https', () {
      expect(
        lirePartage('http://www.tiktok.com/@a/video/1')?.url,
        'https://www.tiktok.com/@a/video/1',
      );
    });

    test('rien d\'utilisable : null', () {
      expect(lirePartage('Pas de lien ici'), isNull);
      expect(lirePartage('javascript:alert(1)'), isNull);
      expect(lirePartage(''), isNull);
      expect(
        lirePartage(
          'https://www.tiktok.com/${'a' * longueurMaxLienPublication}',
        ),
        isNull,
      );
    });
  });

  group('pistesRestaurant', () {
    test('l\'épingle : le nom, puis le nom et la ville', () {
      expect(
        pistesRestaurant(
          texte:
              'Le meilleur ramen de la ville 🍜\n📍 Yamato, Liège\n#ramen #liege',
        ),
        ['Yamato', 'Yamato Liège'],
      );
    });

    test('l\'épingle collée, avec un tiret', () {
      expect(pistesRestaurant(texte: '📍Le Comptoir - Paris 11'), [
        'Le Comptoir',
        'Le Comptoir Paris 11',
      ]);
    });

    test('l\'épingle sur un compte : le nom, puis sans la ville', () {
      expect(pistesRestaurant(texte: '📍 @le_comptoir.liege'), [
        'le comptoir liege',
        'le comptoir',
      ]);
    });

    test(
      '« Chez Leon », l\'enseigne ; « chez Léon », le nom puis l\'enseigne',
      () {
        expect(
          pistesRestaurant(
            texte:
                'Dining at Brussels\' Oldest Restaurant Since 1893 — Chez Leon 🍽️',
          ).first,
          'Chez Leon',
        );
        expect(pistesRestaurant(texte: 'Dîner chez Léon hier'), [
          'Léon',
          'Chez Léon',
        ]);
      },
    );

    test('le titre « Instagram » envoyé par Safari ne compte pas', () {
      final p = lirePartage(
        'Instagram\nhttps://www.instagram.com/bouillonbruxelles/',
      )!;
      expect(p.texte, isNull);
      expect(pistesRestaurant(texte: p.texte, url: p.url), [
        'bouillonbruxelles',
      ]);
    });

    test('la page d\'un restaurant : son nom, d\'après le lien', () {
      expect(pistesRestaurant(url: 'https://www.facebook.com/ChezLeon1893/'), [
        'Chez Leon',
      ]);
      expect(
        pistesRestaurant(url: 'https://www.instagram.com/bouillonbruxelles/'),
        ['bouillonbruxelles'],
      );
      expect(
        pistesRestaurant(url: 'https://www.instagram.com/le_comptoir.liege/'),
        ['le comptoir liege'],
      );
      // Une publication : rien dans le lien.
      expect(
        nomDeLaPage(Uri.parse('https://www.instagram.com/p/AbC123/')),
        isNull,
      );
      expect(
        nomDeLaPage(Uri.parse('https://www.facebook.com/watch/?v=1')),
        isNull,
      );
      expect(nomDeLaPage(Uri.parse('https://www.tiktok.com/@carlo')), isNull);
      // Le texte d'abord, quand il y en a.
      expect(
        pistesRestaurant(
          texte: 'Bouillon Brussel',
          url: 'https://www.instagram.com/bouillonbruxelles/',
        ),
        ['Bouillon Brussel'],
      );
    });

    test('la ville au bout de la première ligne n\'est pas le nom ; le '
        'genre devant, au cas où', () {
      expect(pistesRestaurant(texte: 'Brunch Cliff à Bruxelles'), [
        'Brunch Cliff',
        'Cliff',
      ]);
    });

    test('« chez » suivi d\'un nom', () {
      expect(
        pistesRestaurant(texte: 'On a testé les pâtes chez Mamma Roma hier'),
        ['Mamma Roma'],
      );
      expect(pistesRestaurant(texte: 'Dîner chez Le Petit Bouchon de Liège'), [
        'Le Petit Bouchon de Liège',
      ]);
    });

    test('« chez moi » n\'est pas un restaurant', () {
      expect(pistesRestaurant(texte: 'Recette facile chez moi'), [
        'Recette facile chez moi',
      ]);
    });

    test('« le restaurant Zeyya », « check out Nightshop », les capitales', () {
      expect(
        pistesRestaurant(
          texte: 'Je viens de découvrir le nouveau restaurant Zeyya  au cœur',
        ),
        ['Zeyya'],
      );
      expect(
        pistesRestaurant(texte: 'Restaurant Kabuki dans le centre. #sushis'),
        ['Kabuki', 'Restaurant Kabuki'],
      );
      expect(
        pistesRestaurant(
          texte: 'great wine selection, check out Nightshop Brussels. We paid',
        ),
        ['Nightshop Brussels'],
      );
      expect(
        pistesRestaurant(
          texte:
              'Nouveau restaurant à Bruxelles 🦋 Ch.D’Haecht 45, 1210 - '
              'L’ILLUSION #BXL #food',
        ),
        contains('L’ILLUSION'),
      );
    });

    test('les comptes mentionnés, lisibles', () {
      expect(
        pistesRestaurant(texte: 'Merci @bistrot_du_coin pour l\'accueil'),
        ['bistrot du coin'],
      );
    });

    test('rien de tout ça : la première ligne, sans dièses ni émojis', () {
      expect(
        pistesRestaurant(texte: '🍕 Pizza Bella Napoli #pizza\nTrop bon'),
        ['Pizza Bella Napoli'],
      );
    });

    test('Google Maps : le nom est dans le lien', () {
      expect(
        pistesRestaurant(
          url:
              'https://www.google.com/maps/place/Caf%C3%A9+Lequet/@50.63,5.57,17z',
        ),
        ['Café Lequet'],
      );
      expect(
        pistesRestaurant(
          url: 'https://maps.google.com/?q=Le+Comptoir+Li%C3%A8ge',
        ),
        ['Le Comptoir Liège'],
      );
    });

    test('sans doublons, huit au plus, jamais trop longues', () {
      final pistes = pistesRestaurant(
        texte:
            '📍 Yamato, Liège\nchez Yamato\n@yamato @a_b_c @d_e_f @g_h_i ${'x' * 100}',
      );
      expect(pistes.length, lessThanOrEqualTo(nombreMaxPistes));
      expect(pistes.map((p) => p.toLowerCase()).toSet().length, pistes.length);
      expect(pistes.first, 'Yamato');
      expect(pistesRestaurant(texte: 'y' * 200).single.length, 60);
    });

    test('rien du tout : aucune piste', () {
      expect(pistesRestaurant(), isEmpty);
      expect(pistesRestaurant(texte: '#food #yum'), isEmpty);
    });
  });

  // Des règles nées du banc de vraies publications
  // (test/services/partages_reels_test.dart).
  group('ce que dit la vidéo', () {
    test('les noms annoncés, même sans majuscule', () {
      expect(
        nomsDitsAVoixHaute(
          'Bon les gars, aujourd\'hui on t\'emmène chez umami, 1 adresse '
          'tenue par Yann',
        ),
        ['Umami'],
      );
      expect(
        nomsDitsAVoixHaute(
          'le tout nouveau restaurant et ça s\'appelle brut !',
        ),
        ['Brut'],
      );
      expect(
        nomsDitsAVoixHaute(
          'un bon brunch direction la table rustique à XL on a pris',
        ),
        ['La Table Rustique'],
      );
      expect(
        nomsDitsAVoixHaute('on se retrouve chez au Chicago brunch, ils ont'),
        ['Chicago Brunch'],
      );
      expect(nomsDitsAVoixHaute('on a testé Kumo le nouveau resto asiatique'), [
        'Kumo',
      ]);
      expect(nomsDitsAVoixHaute('je vous emmène chez Casa dans le 8e'), [
        'Casa',
      ]);
    });

    test('ce qui n\'est pas un nom : rien', () {
      expect(nomsDitsAVoixHaute('pas de terrasse chez tes potes'), isEmpty);
      expect(
        nomsDitsAVoixHaute('on a testé ces gnocchis de carottes'),
        isEmpty,
      );
      expect(
        nomsDitsAVoixHaute('je te fais découvert 1 petite cantine'),
        isEmpty,
      );
      expect(nomsDitsAVoixHaute('on mange chez moi ce soir'), isEmpty);
      expect(
        nomsDitsAVoixHaute('viens découvrir l\'un des plus beaux bars'),
        isEmpty,
      );
      expect(nomsDitsAVoixHaute('j\'ai goûté plein de choses'), isEmpty);
    });

    test('le genre de l\'endroit avant son nom tombe', () {
      expect(
        nomsDitsAVoixHaute('viens découvrir le restaurant le thème, une'),
        ['Le Thème'],
      );
      expect(nomsDitsAVoixHaute('il s\'agit du fidèle, un bar'), ['Fidèle']);
    });

    test('après ce que la légende dit le plus sûrement', () {
      expect(
        pistesRestaurant(
          texte: '📍 Le Comptoir, Liège',
          url: 'https://www.tiktok.com/@yum.liege/video/1',
          parle: 'on t\'emmène chez umami',
        ),
        ['Le Comptoir', 'Le Comptoir Liège', 'Umami'],
      );
      // Sans légende : la vidéo seule.
      expect(
        pistesRestaurant(
          url: 'https://www.tiktok.com/@yum.liege/video/1',
          parle: 'ça s\'appelle brut !',
        ),
        ['Brut'],
      );
    });

    test('« chez Casa dans le 8e » : Casa, sans le « da » de « dans »', () {
      expect(
        pistesRestaurant(texte: 'Dîner chez Casa dans le 8e'),
        contains('Casa'),
      );
      expect(
        pistesRestaurant(texte: 'Dîner chez Casa dans le 8e'),
        isNot(contains('Casa da')),
      );
      expect(
        pistesRestaurant(texte: 'Dîner chez Casa da Pino ce soir'),
        contains('Casa da Pino'),
      );
    });
  });

  group('pistesRestaurant, lot du 2026-12-09', () {
    test('le nom devant l\'épingle, pas la phrase qui suit', () {
      final pistes = pistesRestaurant(
        texte:
            'Nouveau resto à tester sur PARIS ! 😍Secret Garden📍, enfin un '
            'resto Instagramable BEAU et BON !',
      );
      expect(pistes.first, 'Secret Garden');
      expect(pistes, isNot(contains('BEAU')));
      expect(pistes, isNot(contains('Instagramable')));
    });

    test('le même mot-dièse, seul et suivi de la ville : l\'enseigne', () {
      expect(
        pistesRestaurant(
          texte:
              'Si tu aimes la fête #mistinguett '
              '#mistinguettparis',
        ),
        contains('Mistinguett'),
      );
      // Un genre n'est pas une enseigne.
      expect(
        pistesRestaurant(texte: 'Trop bon #halalfood #halalfoodlille'),
        isNot(contains('Halalfood')),
      );
    });

    test('« notre nouveau resto » : le compte qui publie, même créateur', () {
      expect(
        pistesRestaurant(
          texte: 'Un tour dans notre nouveau resto à Paris',
          url: 'https://www.tiktok.com/@afole_food/video/1',
        ),
        contains('afole'),
      );
    });

    test('« @restaurant.elpuerto » : sans le genre devant', () {
      expect(
        pistesRestaurant(
          texte: '@restaurant.elpuerto - 228 Rue des Postes, 59000 Lille',
        ),
        contains('elpuerto'),
      );
    });

    test('une rue sans numéro n\'est pas un nom', () {
      final pistes = pistesRestaurant(
        texte: 'Chasse ma brune 🍹 📍Rue des Compagnons, 7000 Mons',
      );
      expect(pistes.first, 'Chasse ma brune');
      expect(pistes, everyElement(isNot(startsWith('Rue'))));
    });

    test('le compte qui publie, sauf un créateur', () {
      expect(
        compteDuPublieur('https://www.tiktok.com/@petitveau.athismons/video/1'),
        'petitveau athis',
      );
      expect(
        compteDuPublieur('https://www.tiktok.com/@yum.liege/video/1'),
        isNull,
      );
      expect(compteDuPublieur('https://www.instagram.com/reel/abc/'), isNull);
    });

    test('les noms d\'un compte Instagram, sauf un créateur', () {
      expect(pistesDuCompte('huggys.burgers', 'HUGGYS - Burgers cuisinés'), [
        'HUGGYS',
        'huggys burgers',
      ]);
      expect(pistesDuCompte('ciao.brussels', 'Ciao.Brussels'), ['Ciao']);
      // Le pseudo, les mêmes lettres : une fois.
      expect(pistesDuCompte('themerode.brussels', 'TheMerode'), ['The Merode']);
      expect(pistesDuCompte('restaurantcosmos', 'cosmosrestaurant'), [
        'cosmos',
      ]);
      expect(pistesDuCompte('bistra.noisette', null), ['bistra noisette']);
      expect(
        pistesDuCompte('food_is_my_bestff', 'Anthony - Foodblogger'),
        isEmpty,
      );
    });

    test('les villes d\'un compte', () {
      expect(villesDuCompte('danieli.liege', 'DANIELI'), ['Liege']);
      expect(villesDuCompte('perbaccogent', 'PERBACCO'), ['Gent']);
      expect(villesDuCompte('frank.brussels', 'Frank. Brunch Brussels'), [
        'Brussels',
      ]);
      expect(villesDuCompte('arno_ristorante_ghent', 'ARNO ristorante Ghent'), [
        'Ghent',
      ]);
      // Trop court devant : pas une ville collée.
      expect(villesDuCompte('sergent', null), isEmpty);
      expect(villesDuCompte('chez.leon.belgique', null), isEmpty);
    });

    test('ce que l\'IA reçoit : la publication, rien de plus', () {
      final pub = lirePartage('https://www.tiktok.com/@resto.bxl/video/1')!
          .avec(
            texte: 'x' * 5000,
            texteParle: 'on a testé',
            lieu: const LieuTague(nom: 'Bibo', adresse: 'Rue du Pont 16'),
          );
      final corps = corpsIdentification(pub, dejaEssayes: ['Bibo']);
      expect(corps['plateforme'], 'tiktok');
      expect(corps['compte'], 'resto.bxl');
      expect(corps['lieu'], 'Bibo, Rue du Pont 16');
      expect((corps['texte']! as String).length, 4000);
      expect(corps['parle'], 'on a testé');
      expect(corps['dejaEssayes'], ['Bibo']);
      expect(corps.containsKey('nomCompte'), isFalse);
    });

    test('ce que l\'IA répond, lu prudemment', () {
      final lue = lectureDepuis({
        'noms': ['Panda Wok', ' ', 'X'],
        'ville': 'Liège',
      })!;
      expect(lue.noms, ['Panda Wok']);
      expect(lue.ville, 'Liège');
      final vide = lectureDepuis({'noms': [], 'ville': null})!;
      expect(vide.noms, isEmpty);
      expect(vide.ville, isNull);
      expect(lectureDepuis({'erreur': 'limite atteinte'}), isNull);
      expect(lectureDepuis('pas du JSON'), isNull);
    });

    test('la ville au bout d\'un compte', () {
      expect(villeAuBoutDuCompte('gratin.bxl'), 'Bruxelles');
      expect(villeAuBoutDuCompte('chez_leon_paris'), 'Paris');
      expect(villeAuBoutDuCompte('ozashi.be'), isNull);
      expect(villeAuBoutDuCompte('poz'), isNull);
    });
  });

  group('pistesRestaurant, d\'après de vraies publications', () {
    test('une adresse n\'est pas un nom', () {
      expect(estAdresse('Rue des colonies 8'), isTrue);
      expect(estAdresse('78 Bis rue de l’hôpital militaire'), isTrue);
      expect(estAdresse('Pl. des Franchises 5'), isTrue);
      expect(estAdresse('Le Comptoir'), isFalse);
      expect(estAdresse('Rue 66'), isTrue);
      expect(
        pistesRestaurant(texte: '📍 Rue des colonies 8, Bruxelles'),
        isNot(contains('Rue des colonies 8')),
      );
    });

    test('le nom collé à l\'épingle, pas la phrase qui suit', () {
      expect(
        pistesRestaurant(texte: 'Smala📍est l’une des adresses de Liège').first,
        'Smala',
      );
      expect(
        pistesRestaurant(texte: 'MR NAAN : 📍Rue Jules Cralle 366, 4030 Liège'),
        contains('MR NAAN'),
      );
      // Une ligne d'une liste, loin de l'épingle : pas le nom.
      final magari = pistesRestaurant(
        texte:
            'J’ai découvert Magari à Marcinelle.\n'
            '✔️ Parking Privé  📍Rue du Basson 100, 6001 Marcinelle',
      );
      expect(magari.first, 'Magari');
      expect(magari, isNot(contains('6001 Marcinelle')));
      expect(
        pistesRestaurant(texte: '📍 À sa tête, la cheffe Marina'),
        isNot(contains('À sa tête')),
      );
    });

    test(
      '« on a testé Umami », « vous présentez Litani », « … : Delissif »',
      () {
        expect(pistesRestaurant(texte: 'On a testé Umami hier').first, 'Umami');
        expect(
          pistesRestaurant(
            texte: 'Hello 👋 Laissez moi vous présentez Litani, un nouveau…',
          ).first,
          'Litani',
        );
        expect(
          pistesRestaurant(texte: 'Bonne adresse brunch à Liège : Delissif 🥞'),
          contains('Delissif'),
        );
        // Au milieu d'une ligne qui continue : pas le nom.
        expect(
          pistesRestaurant(
            texte:
                'On t’emmène chez Pocha.\n'
                '🚈 Métro : République Beaux-Arts (ligne 1)',
          ).first,
          'Pocha',
        );
      },
    );

    test('les comptes cités : sans la ville ni le domaine au bout', () {
      expect(
        pistesRestaurant(texte: 'So pretty @pozbrussels'),
        contains('poz'),
      );
      expect(pistesRestaurant(texte: 'Wow @Ozashi.be'), contains('Ozashi'));
      expect(
        pistesRestaurant(texte: 'C’est chez @Mr Naan liège qu’on trouve ça'),
        contains('Mr Naan'),
      );
      // Un compte (avec un point) n'a pas d'espace : la suite n'en est pas.
      final bloomy = pistesRestaurant(
        texte: 'Nouveau restaurant @bloomy.restaurant Instagram : OnlyFood',
      );
      expect(bloomy, contains('bloomy'));
      expect(bloomy, isNot(contains('bloomy.restaurant Instagram')));
      // Un lien sans « https:// » n'est pas un compte.
      expect(
        pistesRestaurant(texte: 'Infos : lilleaddict.fr/adresse/pocha'),
        isNot(contains('lilleaddict')),
      );
    });

    test('un nom que reprend un mot-dièse ; pas un endroit', () {
      expect(
        pistesRestaurant(
          texte: 'Le meilleur grill, LA MAISON DU GRILL #lamaisondugrill',
        ).first,
        'LA MAISON DU GRILL',
      );
      expect(
        pistesRestaurant(texte: 'Des naan burgers #naan'),
        isNot(contains('naan burgers')),
      );
      final ichiban = pistesRestaurant(
        texte:
            'Nouveauté à Marcinelle : ICHIBAN SUSHI & GRILL 🍣 vous propose '
            'une formule #Restaurant #Marcinelle',
      );
      expect(ichiban.first, 'ICHIBAN SUSHI & GRILL');
      expect(ichiban, isNot(contains('Marcinelle')));
    });

    test('l\'auteur d\'un TikTok : jamais un créateur, oui un restaurant', () {
      expect(
        pistesRestaurant(
          texte: 'Instagram : OnlyFoodLyon 📸 Bloomy',
          url: 'https://www.tiktok.com/@onlyfoodlyon/video/1',
        ),
        isNot(contains('OnlyFoodLyon')),
      );
      expect(
        pistesRestaurant(
          texte: 'MyKoffee, le lieu idéal pour un brunch',
          url: 'https://www.tiktok.com/@my.koffee/video/1',
        ).first,
        'MyKoffee',
      );
      expect(
        pistesRestaurant(
          texte: 'Notre nouveau burger est là #jefeburger',
          url: 'https://www.tiktok.com/@jefeburger/video/1',
        ),
        contains('jefeburger'),
      );
    });

    test('la première ligne : ses premiers morceaux, sans bruit', () {
      expect(
        pistesRestaurant(texte: '‼️NEW NEW‼️ Avenida turnhoutsebaan‼️ Wow'),
        contains('Avenida turnhoutsebaan'),
      );
      expect(
        pistesRestaurant(texte: 'SUSHI BAR HALAL SUR BRUXELLES 👀 @Ozashi.be'),
        ['Ozashi', 'Ozashi be'],
      );
      expect(
        pistesRestaurant(
          texte: 'Adresse FOOD ultra GOOD à Liège. Le Bistrot Mentin',
        ),
        ['Le Bistrot Mentin'],
      );
      expect(pistesRestaurant(texte: 'Pizza Bella Napoli Trop bon'), [
        'Pizza Bella Napoli',
      ]);
    });
  });

  group('lecture d\'une publication', () {
    test('oEmbed : les Shorts YouTube ; plus TikTok, qui n\'y donne plus '
        'la légende', () {
      final tiktok = lirePartage('https://www.tiktok.com/@a/video/1')!;
      expect(urlOEmbed(tiktok), isNull);
      final short = lirePartage('https://youtube.com/shorts/AbC_1?si=x')!;
      expect(urlOEmbed(short), contains('watch%3Fv%3DAbC_1'));
      expect(
        urlOEmbed(lirePartage('https://www.instagram.com/reel/x/')!),
        isNull,
      );
    });

    test('la légende d\'une réponse oEmbed', () {
      expect(
        texteDepuisOEmbed('{"title":"📍 Yamato, Liège","author_name":"bibo"}'),
        '📍 Yamato, Liège',
      );
      expect(texteDepuisOEmbed('{"title":"  "}'), isNull);
      expect(texteDepuisOEmbed('pas du json'), isNull);
      expect(texteDepuisOEmbed('[1]'), isNull);
    });

    test('les balises d\'une page, entités décodées', () {
      expect(
        texteDepuisPage(
          '<head><meta property="og:title" content="Bibo"/>'
          '<meta property="og:description" content="bibo on Instagram: &quot;📍 Le Comptoir&#x27;s&quot; &amp; co"/></head>',
        ),
        'bibo on Instagram: "📍 Le Comptoir\'s" & co',
      );
      expect(
        texteDepuisPage('<meta content="Seul titre" property="og:title">'),
        'Seul titre',
      );
      expect(texteDepuisPage('<html></html>'), isNull);
    });

    group('Instagram : le compte qui publie', () {
      // Comme les vraies pages, vues sans compte (2026-12-08).
      const reel =
          '<meta property="og:type" content="article" />'
          '<meta property="og:title" content="&#064;lebistrotans sur Instagram: '
          '&quot;Good food and good friends &#x1f90d; #food#liege&quot;" />'
          '<meta property="og:url" content="https://www.instagram.com/'
          'lebistrotans/reel/CvMu0HtNFWQ/" />';
      String profil({String nom = '', String bio = ''}) =>
          '<meta property="og:type" content="profile" />'
          '<meta property="og:title" content="$nom (&#064;lebistrotans) '
          '&#x2022; Photos et vid&#xe9;os Instagram" />'
          '<meta content="13K&#xa0;followers, 375&#xa0;suivi(e)s, '
          '141&#xa0;publications - &#064;lebistrotans sur Instagram&#xa0;: '
          '&#xab;&#xa0;$bio&#xa0;&#xbb;" name="description" />';
      const bio =
          '&#x1f37d;&#xfe0f; D&#xe9;jeuner, d&#xee;ner et amiti&#xe9; '
          '&#x1f4cd; Rue de l&#x2019;Yser 390, 4430 Ans  '
          'R&#xe9;servation :0496345155';

      test('le compte : dans la page de la publication, ou dans le lien', () {
        expect(compteInstagram(reel), 'lebistrotans');
        expect(
          compteInstagram(
            '',
            url: 'https://www.instagram.com/bouillonbruxelles/',
          ),
          'bouillonbruxelles',
        );
        expect(
          compteInstagram(
            '',
            url: 'https://www.instagram.com/reel/CvMu0HtNFWQ/',
          ),
          isNull,
        );
        expect(estPageDeCompte(reel), isFalse);
        expect(estPageDeCompte(profil()), isTrue);
      });

      test('une adresse dans sa bio : le compte est le lieu', () {
        final lieu = lieuDuCompteInstagram(profil(bio: bio), 'lebistrotans')!;
        // Sans nom affiché : le pseudo, que l'annuaire retrouve.
        expect(lieu.nom, 'lebistrotans');
        expect(lieu.adresse, 'Rue de l’Yser 390, 4430 Ans');
        expect(lieu.ville, 'Ans');
        expect(
          lieuDuCompteInstagram(
            profil(nom: 'Le Bistrot', bio: bio),
            'lebistrotans',
          )!.nom,
          'Le Bistrot',
        );
      });

      test('en anglais aussi', () {
        const page =
            '<meta property="og:title" content="Chez Léon (&#064;chezleon) '
            '&#x2022; Instagram photos and videos" />'
            '<meta name="description" content="2,000 followers - '
            '&#064;chezleon on Instagram: &quot;Moules-frites '
            '&#x1f4cd; Rue des Bouchers 18, 1000 Bruxelles&quot;" />';
        final lieu = lieuDuCompteInstagram(page, 'chezleon')!;
        expect(lieu.nom, 'Chez Léon');
        expect(lieu.adresse, 'Rue des Bouchers 18, 1000 Bruxelles');
      });

      test('le nom affiché du compte, même sur une publication', () {
        const publication =
            '<meta name="twitter:title" content="Grande Piazza '
            '(&#064;grande_piazza) &#x2022; Instagram photos and videos" />'
            '<meta property="og:url" content="https://www.instagram.com/'
            'grande_piazza/p/DXGv3BODCBT/" />';
        expect(compteInstagram(publication), 'grande_piazza');
        expect(
          nomDuCompteInstagram(publication, 'grande_piazza'),
          'Grande Piazza',
        );
        expect(nomDuCompteInstagram(reel, 'lebistrotans'), isNull);
      });

      test('pas d’adresse avec un numéro, ou un créateur : pas un lieu', () {
        expect(
          lieuDuCompteInstagram(
            profil(bio: 'Déjeuner et dîner &#x1f4cd; Liège'),
            'lebistrotans',
          ),
          isNull,
        );
        expect(lieuDuCompteInstagram(profil(), 'lebistrotans'), isNull);
        expect(
          lieuDuCompteInstagram(
            profil(bio: bio).replaceAll('lebistrotans', 'yum.liege'),
            'yum.liege',
          ),
          isNull,
        );
      });
    });

    test('sans compte : ni « Connectez-vous », ni le nom de la plateforme', () {
      expect(texteDepuisPage('<title>Snapchat</title>'), isNull);
      expect(texteDepuisPage('<title>Instagram</title>'), isNull);
      expect(
        texteDepuisPage(
          '<meta property="og:title" content="Connectez-vous ou inscrivez-vous '
          'pour voir le contenu" /><meta property="og:description" '
          'content="Acc&#xe9;dez aux publications, aux photos et plus encore '
          'sur Facebook." />',
        ),
        isNull,
      );
    });

    test('un profil Instagram : son nom, pas ses abonnés', () {
      expect(
        texteDepuisPage(
          '<meta property="og:title" content="Bouillon Brussel '
          '(&#064;bouillonbruxelles) &#x2022; Photos et vid&#xe9;os Instagram" />'
          '<meta property="og:description" content="11K followers, 554 suivis, '
          '597 publications - Voir les photos et vid&#xe9;os Instagram de '
          'Bouillon Brussel (&#064;bouillonbruxelles)" />',
        ),
        'Bouillon Brussel',
      );
    });

    test('TikTok : le lieu tagué en tête, puis la légende', () {
      const page =
          '<script>{"itemInfo":{"desc":"Les Brigittines \\u002F centre #food\\n"'
          ',"poi":{"id":"1","name":"Les Brigittines","address":"Pl. de la '
          'Chapelle 5, 1000 Brussels, Belgium","province":"","city":"Arr. '
          'Brussels","extra":{"a":"}"}},"x":1}}</script>';
      expect(
        texteDepuisTiktok(page),
        '📍 Les Brigittines, Brussels\nLes Brigittines / centre #food',
      );
    });

    test('TikTok : une région n\'est pas un lieu', () {
      const page =
          '{"desc":"Restaurant Zeyya","poi":{"name":"Arrondissement of '
          'Brussels-Capital","address":"Brussels-Capital Region, Belgium",'
          '"city":""}}';
      expect(texteDepuisTiktok(page), 'Restaurant Zeyya');
      expect(texteDepuisTiktok('<html></html>'), isNull);
    });

    test('Instagram : la légende sans les compteurs', () {
      expect(
        legendeSansCompteurs(
          '1,234 likes, 56 comments - bibo on June 1, 2024: "📍 Yamato, Liège ramen". ',
        ),
        '📍 Yamato, Liège ramen',
      );
      expect(
        legendeSansCompteurs(
          '1 234 J’aime, 56 commentaires - bibo le 1 juin 2024 : « 📍 Yamato »',
        ),
        '📍 Yamato',
      );
      expect(
        legendeSansCompteurs(
          '4,785 likes, 79 comments - kaitlyn le August 26, 2015',
        ),
        isNull,
      );
      expect(legendeSansCompteurs('Un titre ordinaire'), 'Un titre ordinaire');
    });

    group('TikTok : ce que dit la vidéo', () {
      // Comme la vraie page d'une vidéo (2026-12-09) : une traduction (MT)
      // et la transcription de TikTok, dans la langue de la vidéo (ASR).
      const page =
          '<script id="__UNIVERSAL_DATA_FOR_REHYDRATION__">{"itemStruct":'
          '{"desc":"CASA","video":{"subtitleInfos":['
          '{"LanguageCodeName":"eng-US","Url":"https://v16-webapp.tiktokcdn-eu.com/en","Format":"webvtt","Source":"MT"},'
          '{"LanguageCodeName":"fra-FR","Url":"https://v16-webapp.tiktokcdn-eu.com/fr?a=1","Format":"webvtt","Source":"ASR"}'
          ']}}}</script>';

      test('la transcription de TikTok, pas une traduction', () {
        expect(
          urlTexteParleTiktok(page),
          'https://v16-webapp.tiktokcdn-eu.com/fr?a=1',
        );
        expect(urlTexteParleTiktok(page.replaceAll('"ASR"', '"MT"')), isNull);
        expect(urlTexteParleTiktok('<html></html>'), isNull);
      });

      test('un lien qui emmène ailleurs que chez TikTok : rien', () {
        expect(
          urlTexteParleTiktok(
            page.replaceAll('v16-webapp.tiktokcdn-eu.com', 'exemple.com'),
          ),
          isNull,
        );
        expect(
          urlTexteParleTiktok(
            page.replaceAll('https://v16-webapp', 'http://v16-webapp'),
          ),
          isNull,
        );
      });

      test('le texte d\'une transcription, sans minutages ni balises', () {
        expect(
          texteDepuisWebVtt(
            'WEBVTT\nKind: captions\n\n'
            '1\n00:00:00.040 --> 00:00:00.920\nComment c\'est bon !\n\n'
            'NOTE une note\n\n'
            '00:00:00.960 --> 00:00:02.800\n<c>À Lyon</c>, on &amp; vous\n\n'
            '00:00:02.800 --> 00:00:03.000\n<c>À Lyon</c>, on &amp; vous\n\n'
            '00:00:07.880 --> 00:00:09.320\nje vous emmène chez Casa\n',
          ),
          'Comment c\'est bon ! À Lyon, on & vous je vous emmène chez Casa',
        );
        expect(texteDepuisWebVtt('WEBVTT\n\n'), isNull);
        expect(
          texteDepuisWebVtt('WEBVTT\n\n00:00 --> 00:01\n${'a' * 9000}')!.length,
          longueurMaxTexteParle,
        );
      });
    });

    test('les liens courts qu\'on suit', () {
      expect(estLienCourt(Uri.parse('https://vm.tiktok.com/x')), isTrue);
      expect(estLienCourt(Uri.parse('https://maps.app.goo.gl/x')), isTrue);
      expect(
        estLienCourt(Uri.parse('https://www.tiktok.com/@a/video/1')),
        isFalse,
      );
    });
  });

  test('les libellés', () {
    expect(
      titrePublicationPartagee(PlateformePublication.tiktok),
      'Depuis TikTok',
    );
    expect(
      titrePublicationPartagee(PlateformePublication.autre),
      'Depuis une publication',
    );
    expect(
      libelleVoirPublication(PlateformePublication.youtube),
      'Voir sur YouTube',
    );
    expect(
      libelleVoirPublication(PlateformePublication.autre),
      'Voir la publication',
    );
    expect(
      messagePublicationEnregistree(nouveau: false),
      'Déjà dans vos enregistrements.',
    );
    for (final p in PlateformePublication.values) {
      expect(PlateformePublication.depuisBase(p.valeur), p);
      expect(p.valeur.length, lessThanOrEqualTo(20));
    }
  });
}
