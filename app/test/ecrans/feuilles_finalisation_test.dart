import 'dart:async';
import 'dart:convert';

import 'package:app/ecrans/feuille_avec_qui.dart';
import 'package:app/ecrans/feuille_choix_restaurant.dart';
import 'package:app/ecrans/feuille_ou_et_quand.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// La carte native n'existe pas hors d'un appareil : une carte factice.
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart'
    show MapboxMapsFlutterPlatform;
import '../services/services_simules.dart';
import 'carte_factice.dart';

Future<void> _poser(
  WidgetTester tester,
  Widget Function(BuildContext) ouvrir,
) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => ouvrir(context),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    ),
  ),
);

Future<void> _ouvrir(WidgetTester tester) async {
  await tester.tap(find.text('Ouvrir'));
  await tester.pumpAndSettle();
}

void main() {
  const comptoir = LieuRestaurant(
    nom: 'Le Comptoir',
    ville: 'Liège',
    restaurantId: 'r1',
    latitude: 50.6,
    longitude: 5.5,
    categories: ['Italian Restaurant'],
    distanceM: 40,
  );
  const chezZoe = LieuRestaurant(nom: 'Chez Zoé', ville: 'Liège');

  group('Où et quand', () {
    const emma = ProfilPublic(
      id: 'emma',
      pseudo: 'emma',
      statut: StatutAbonnement.abonne,
    );
    const martin = ProfilPublic(
      id: 'martin',
      pseudo: 'martin',
      statut: StatutAbonnement.abonne,
    );

    Future<void> ouvrir(
      WidgetTester tester, {
      required LieuRestaurant? lieu,
      List<List<LieuRestaurant>> proches = const [],
      List<ProfilPublic> suivis = const [],
      RechercheLieuService? recherche,
      void Function(LieuRestaurant?)? surResultat,
    }) async {
      await _poser(tester, (context) {
        ouvrirFeuilleOuEtQuand(
          context,
          lieu: lieu,
          endroits: const [(latitude: 50.6, longitude: 5.5)],
          prochesParEndroit: proches,
          repere: RepereDistance.photo,
          rechercheLieuService: recherche,
          positionService: null,
          personnesSuivies: Future.value(suivis),
        ).then((r) => surResultat?.call(r));
        return const SizedBox();
      });
      await _ouvrir(tester);
    }

    void coche(WidgetTester tester, String titre, bool attendu) => expect(
      tester.getSemantics(find.bySemanticsLabel(titre)),
      isSemantics(isChecked: attendu),
    );

    Future<void> toucher(WidgetTester tester, String texte) async {
      await tester.tap(find.text(texte));
      await tester.pumpAndSettle();
    }

    Future<void> versLaMaison(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel('Pas au restaurant'));
      await tester.pumpAndSettle();
    }

    Future<void> chercher(WidgetTester tester, String texte) async {
      await tester.enterText(find.byType(TextField).first, texte);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    /// Fermer la feuille sans choisir de lieu : toucher à côté.
    Future<void> fermerAcote(WidgetTester tester) async {
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    }

    testWidgets('le restaurant proposé est déjà coché ; pas de « OK », et '
        'fermer sans rien toucher ne change rien', (tester) async {
      var rendu = false;
      LieuRestaurant? resultat;
      await ouvrir(
        tester,
        lieu: comptoir,
        proches: [
          [comptoir, chezZoe],
        ],
        surResultat: (r) {
          rendu = true;
          resultat = r;
        },
      );

      // Pas de question à répondre, ni de bouton pour valider.
      expect(find.textContaining('Étiez-vous'), findsNothing);
      expect(find.text('OK'), findsNothing);
      coche(tester, 'Le Comptoir', true);
      coche(tester, 'Chez Zoé', false);

      await fermerAcote(tester);
      expect(rendu, isTrue);
      expect(resultat, isNull);
    });

    testWidgets('toucher un restaurant le choisit : la feuille se ferme '
        'aussitôt avec lui', (tester) async {
      LieuRestaurant? resultat;
      await ouvrir(
        tester,
        lieu: comptoir,
        proches: [
          [comptoir, chezZoe],
        ],
        surResultat: (r) => resultat = r,
      );

      await toucher(tester, 'Chez Zoé');
      expect(find.text('Où'), findsNothing);
      expect(resultat, chezZoe);
    });

    testWidgets('retoucher celui déjà coché ferme aussi, avec lui', (
      tester,
    ) async {
      LieuRestaurant? resultat;
      await ouvrir(
        tester,
        lieu: comptoir,
        proches: [
          [comptoir, chezZoe],
        ],
        surResultat: (r) => resultat = r,
      );

      await toucher(tester, 'Le Comptoir');
      expect(find.text('Où'), findsNothing);
      expect(resultat, comptoir);
    });

    testWidgets('beaucoup de restaurants : la liste défile', (tester) async {
      await ouvrir(
        tester,
        lieu: null,
        proches: [
          [
            for (var i = 0; i < 20; i++)
              LieuRestaurant(
                nom: 'Resto $i',
                ville: 'Liège',
                restaurantId: 'r$i',
              ),
          ],
        ],
      );

      // Le dernier est plus bas, à atteindre en faisant défiler.
      final ecran = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        tester.getRect(find.text('Resto 19')).top,
        greaterThan(ecran.height),
      );
      // Tirée, la feuille monte d'abord ; puis la liste défile.
      await tester.drag(find.text('Resto 0'), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Resto 2'), const Offset(0, -1500));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Resto 19')).bottom,
        lessThan(ecran.height),
      );
    });

    testWidgets('à mi-hauteur, côté restaurant comme côté maison ; côté '
        'restaurant, on la tire plus haut', (tester) async {
      await ouvrir(
        tester,
        lieu: null,
        proches: [
          [
            for (var i = 0; i < 20; i++)
              LieuRestaurant(
                nom: 'Resto $i',
                ville: 'Liège',
                restaurantId: 'r$i',
              ),
          ],
        ],
      );
      final ecran = tester.view.physicalSize / tester.view.devicePixelRatio;
      double haut() => tester.getTopLeft(find.text('Où')).dy;

      final depart = haut();
      expect(depart, closeTo(ecran.height / 2, 40));
      await versLaMaison(tester);
      expect(haut(), closeTo(depart, 1));
      await versLaMaison(tester);
      expect(haut(), closeTo(depart, 1));

      // Tirée vers le haut, elle monte.
      await tester.drag(find.text('Resto 1'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(haut(), lessThan(depart - 200));
    });

    testWidgets('tirée par sa poignée ou son titre, elle monte jusque sous '
        'l\'heure, et redescend', (tester) async {
      await ouvrir(
        tester,
        lieu: null,
        proches: [
          [
            for (var i = 0; i < 20; i++)
              LieuRestaurant(
                nom: 'Resto $i',
                ville: 'Liège',
                restaurantId: 'r$i',
              ),
          ],
        ],
      );
      final ecran = tester.view.physicalSize / tester.view.devicePixelRatio;
      double haut() => tester.getTopLeft(find.text('Où')).dy;
      final depart = haut();

      await tester.drag(find.text('Où'), const Offset(0, -600));
      await tester.pumpAndSettle();
      // Presque tout l'écran : 92 %, le titre près du haut.
      expect(haut(), lessThan(ecran.height * 0.15));
      expect(haut(), lessThan(depart - 200));

      await tester.drag(find.text('Où'), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(haut(), closeTo(depart, 40));
    });

    testWidgets('le moment du repas ne s\'y choisit plus : il se change en '
        'touchant la date', (tester) async {
      await ouvrir(tester, lieu: comptoir);

      expect(find.text('Où'), findsOneWidget);
      expect(find.text('Déjeuner'), findsNothing);
      expect(find.text('Dîner'), findsNothing);
    });

    testWidgets('la recherche cherche dans la feuille, au fil de la frappe', (
      tester,
    ) async {
      LieuRestaurant? resultat;
      await ouvrir(
        tester,
        lieu: comptoir,
        recherche: _FausseRecherche([chezZoe]),
        surResultat: (r) => resultat = r,
      );

      await chercher(tester, 'zoé');

      // Pas d'autre feuille : on reste dans « Où et quand ».
      expect(find.text('Quel restaurant ?'), findsNothing);
      expect(find.text('Où'), findsOneWidget);
      await toucher(tester, 'Chez Zoé');
      expect(find.text('Où'), findsNothing);
      expect(resultat, chezZoe);
    });

    testWidgets('« Pas dans Tabl ? » en tête, avant les restaurants', (
      tester,
    ) async {
      await ouvrir(
        tester,
        lieu: comptoir,
        proches: [
          [comptoir],
        ],
        recherche: _FausseRecherche([chezZoe]),
      );
      double haut(String texte) => tester.getTopLeft(find.text(texte)).dy;
      expect(haut('Pas dans Tabl ?'), lessThan(haut('Le Comptoir')));

      await chercher(tester, 'zoé');
      expect(haut('Pas dans Tabl ?'), lessThan(haut('Chez Zoé')));
    });

    testWidgets('« Pas dans Tabl ? » : écrit sur place, sans position', (
      tester,
    ) async {
      LieuRestaurant? resultat;
      await ouvrir(
        tester,
        lieu: null,
        recherche: _FausseRecherche(const []),
        surResultat: (r) => resultat = r,
      );

      await chercher(tester, 'Le Truck');
      expect(find.text('Aucun restaurant trouvé.'), findsOneWidget);
      await toucher(tester, 'Pas dans Tabl ?');

      // Le nom cherché est déjà écrit ; l'épingle reste à placer soi-même.
      expect(find.text('Quel restaurant ?'), findsNothing);
      expect(find.text('Placer sur la carte'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Ville'), 'Gand');
      // « Ajouter » : c'est le lieu, la feuille se ferme.
      await toucher(tester, 'Ajouter');
      expect(find.text('Où'), findsNothing);

      final lieu = resultat!;
      expect(lieu.nom, 'Le Truck');
      expect(lieu.ville, 'Gand');
      expect(lieu.estManuel, isTrue);
      expect(lieu.latitude, isNull);
      expect(lieu.longitude, isNull);
    });

    testWidgets('« Pas dans Tabl ? » sans ville : un mot la demande', (
      tester,
    ) async {
      LieuRestaurant? resultat;
      await ouvrir(tester, lieu: null, surResultat: (r) => resultat = r);

      await toucher(tester, 'Pas dans Tabl ?');
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom du restaurant'),
        'Le Truck',
      );
      await toucher(tester, 'Ajouter');

      expect(find.text('Entrez la ville.'), findsOneWidget);
      expect(find.text('Où'), findsOneWidget);
      expect(resultat, isNull);
    });

    testWidgets('« Pas dans Tabl ? » complet mais pas ajouté : fermer la '
        'feuille le garde ; incomplet, il n\'est pas pris', (tester) async {
      LieuRestaurant? resultat;
      await ouvrir(tester, lieu: comptoir, surResultat: (r) => resultat = r);
      await toucher(tester, 'Pas dans Tabl ?');
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom du restaurant'),
        'Le Truck',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Ville'), 'Gand');
      await fermerAcote(tester);
      expect(resultat!.nom, 'Le Truck');
      expect(resultat!.estManuel, isTrue);

      resultat = null;
      await tester.pumpWidget(const SizedBox());
      await ouvrir(tester, lieu: comptoir, surResultat: (r) => resultat = r);
      await toucher(tester, 'Pas dans Tabl ?');
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom du restaurant'),
        'Le Truck',
      );
      await fermerAcote(tester);
      expect(resultat, isNull);
    });

    group('la carte (choisir en touchant)', () {
      setUpAll(() => MapboxMapsFlutterPlatform.instance = CarteFactice());

      Future<void> ouvrirOuEtQuand(
        WidgetTester tester, {
        List<Coordonnees> endroits = const [],
        PositionService? position,
        RechercheLieuService? recherche,
        List<EndroitTrouve> villes = const [],
        ThemeMode mode = ThemeMode.light,
        void Function(LieuRestaurant?)? surResultat,
      }) async {
        await tester.pumpWidget(
          FournisseurServices(
            services: ServicesSimules(
              rechercheEndroit: RechercheEndroitServiceSimule(villes),
            ),
            child: MaterialApp(
              theme: TablTheme.charte(),
              darkTheme: TablTheme.nuit(),
              themeMode: mode,
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: TextButton(
                      onPressed: () => ouvrirFeuilleOuEtQuand(
                        context,
                        lieu: null,
                        endroits: endroits,
                        prochesParEndroit: const [],
                        repere: endroits.isEmpty
                            ? RepereDistance.vous
                            : RepereDistance.photo,
                        rechercheLieuService: recherche,
                        positionService: position,
                      ).then((r) => surResultat?.call(r)),
                      child: const Text('Ouvrir'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Ouvrir'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      Future<void> ouvrirAvecCarte(
        WidgetTester tester, {
        List<Coordonnees> endroits = const [],
        PositionService? position,
        RechercheLieuService? recherche,
        ThemeMode mode = ThemeMode.light,
        void Function(LieuRestaurant?)? surResultat,
      }) async {
        await ouvrirOuEtQuand(
          tester,
          endroits: endroits,
          position: position,
          recherche: recherche,
          mode: mode,
          surResultat: surResultat,
        );
        await tester.tap(find.bySemanticsLabel('Choisir sur la carte'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      TablCarteMapbox carte(WidgetTester tester) =>
          tester.widget<TablCarteMapbox>(find.byType(TablCarteMapbox));

      /// Ce que la carte dessine, lu dans son GeoJSON.
      List<Map<String, dynamic>> dessines(WidgetTester tester) => [
        for (final f
            in (jsonDecode(carte(tester).geojsonLieux) as Map)['features']
                as List)
          ((f as Map)['properties'] as Map).cast<String, dynamic>(),
      ];

      testWidgets('dans la feuille, à la place de la liste : la recherche '
          'reste ; la feuille monte, la carte n\'est créée qu\'ensuite, '
          'puis entre en douceur', (tester) async {
        // Un téléphone, sa barre d'état et son trait du bas.
        tester.view
          ..physicalSize = const Size(402, 874) * 3
          ..devicePixelRatio = 3
          ..padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
        addTearDown(tester.view.reset);
        await ouvrirOuEtQuand(
          tester,
          endroits: const [(latitude: 50.6, longitude: 5.5)],
          recherche: _BaseZone(),
        );
        expect(find.text('Pas dans Tabl ?'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Choisir sur la carte'));
        await tester.pump();
        // En train de monter : le fond de la carte seul.
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(CarteChoixRestaurant), findsOneWidget);
        expect(find.byType(TablCarteMapbox), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        // Posée : la carte, qui entre en douceur.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 300));
        expect(carte(tester).entreeDouce, isTrue);
        // Pas d'autre page : la même feuille, sa recherche au-dessus.
        expect(find.text('Où'), findsOneWidget);
        expect(find.text('Restaurant ou ville'), findsOneWidget);
        expect(find.byType(TablBoutonRetour), findsNothing);
        expect(find.text('Pas dans Tabl ?'), findsNothing);
        expect(
          tester.getSemantics(find.bySemanticsLabel('Choisir sur la carte')),
          isSemantics(isToggled: true),
        );
        // La carte tient sous la recherche, dans la feuille levée : rien
        // ne défile.
        final defilement = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(TablCadreFeuilleCreation),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(defilement.position.maxScrollExtent, 0);
        expect(
          tester.getTopLeft(find.byType(TablCarteMapbox)).dy,
          greaterThan(
            tester.getBottomLeft(find.text('Restaurant ou ville')).dy,
          ),
        );
      });

      testWidgets('retouchée, la carte rend la liste ; écrire aussi', (
        tester,
      ) async {
        await ouvrirAvecCarte(
          tester,
          endroits: const [(latitude: 50.6, longitude: 5.5)],
          recherche: _FausseRecherche([chezZoe]),
        );
        expect(find.byType(TablCarteMapbox), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Choisir sur la carte'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(TablCarteMapbox), findsNothing);
        expect(find.text('Pas dans Tabl ?'), findsOneWidget);
        expect(find.text('Où'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Choisir sur la carte'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(TablCarteMapbox), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'zoé');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(TablCarteMapbox), findsNothing);
        expect(find.text('Chez Zoé'), findsOneWidget);
      });

      testWidgets('une ville cherchée : « Voir sur la carte », la carte '
          's\'y ouvre, de quoi voir ses quartiers', (tester) async {
        final base = _BaseZone();
        await ouvrirOuEtQuand(
          tester,
          endroits: const [(latitude: 50.6, longitude: 5.5)],
          recherche: base,
          villes: const [
            EndroitTrouve(
              nom: 'Gand',
              detail: 'Flandre-Orientale, Belgique',
              zone: ZoneCarte(sud: 51.0, ouest: 3.6, nord: 51.1, est: 3.8),
            ),
          ],
        );
        await tester.enterText(find.byType(TextField).first, 'Gand');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('VOIR SUR LA CARTE'), findsOneWidget);
        expect(find.text('Flandre-Orientale, Belgique'), findsOneWidget);

        await tester.tap(find.text('Gand').last);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(carte(tester).latitudeInitiale, closeTo(51.05, 1e-9));
        expect(carte(tester).longitudeInitiale, closeTo(3.7, 1e-9));
        expect(carte(tester).zoomInitial, 13.5);
        expect(find.text('Où'), findsOneWidget);
      });

      testWidgets('elle part de l\'endroit des photos, tout de suite, et '
          'reste blanche l\'app en sombre', (tester) async {
        await ouvrirAvecCarte(
          tester,
          endroits: const [(latitude: 50.6, longitude: 5.5)],
          mode: ThemeMode.dark,
        );
        expect(carte(tester).latitudeInitiale, 50.6);
        expect(carte(tester).longitudeInitiale, 5.5);
        expect(carte(tester).zoomInitial, 17);
        expect(carte(tester).clair, isTrue);
      });

      testWidgets('sans photo localisée : elle attend là où l\'on est, pas '
          'Bruxelles', (tester) async {
        final position = Completer<Coordonnees?>();
        await ouvrirAvecCarte(tester, position: _PositionLente(position));
        expect(find.byType(TablCarteMapbox), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        position.complete((latitude: 50.6455, longitude: 5.5733));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(carte(tester).latitudeInitiale, 50.6455);
        expect(carte(tester).avecMaPosition, isTrue);
      });

      testWidgets('les lieux de la zone, au cran de zoom : les épars avec '
          'leur nom, les serrés en bulles ; en choisir un le coche', (
        tester,
      ) async {
        final base = _BaseZone();
        LieuRestaurant? resultat;
        await ouvrirAvecCarte(
          tester,
          endroits: const [(latitude: 50.6, longitude: 5.5)],
          recherche: base,
          surResultat: (r) => resultat = r,
        );
        carte(tester).onZoneVisible(50.599, 5.499, 50.601, 5.501, 17.4);
        await tester.pump();
        expect(base.zooms, [17]);
        // La zone regardée, élargie de moitié de chaque côté.
        expect(
          base.zones.single.nord - base.zones.single.sud,
          closeTo(0.004, 1e-9),
        );
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(LinearProgressIndicator), findsNothing);

        final proprietes = dessines(tester);
        expect(proprietes.where((p) => p['repere'] == true), hasLength(1));
        expect(proprietes.where((p) => p['nom'] == 'Bibo'), hasLength(1));
        expect(proprietes.where((p) => p['nombre'] == 12), hasLength(1));

        // Bouger un peu, zoomer sans changer de cran : rien de plus.
        carte(tester).onZoneVisible(50.5992, 5.4992, 50.6012, 5.5012, 17.9);
        await tester.pump(const Duration(milliseconds: 400));
        expect(base.zooms, [17]);
        // Un cran plus près : redemandé.
        carte(tester).onZoneVisible(50.5995, 5.4995, 50.6005, 5.5005, 18.1);
        await tester.pump(const Duration(milliseconds: 400));
        expect(base.zooms, [17, 18]);

        // Le doigt sur Bibo : sa carte, puis « Choisir ce restaurant ».
        carte(tester).onTapLieu(base.bibo.cle);
        await tester.pump();
        expect(find.text('Choisir ce restaurant'), findsOneWidget);
        // Choisi : la carte se ferme, et « Où et quand » avec elle.
        await tester.tap(find.text('Choisir ce restaurant'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(TablCarteMapbox), findsNothing);
        expect(find.text('Où'), findsNothing);
        expect(resultat?.nom, 'Bibo');
      });

      testWidgets('l\'épingle d\'un lieu pas dans Tabl : elle attend là où '
          'l\'on est ; le retour ferme sans rien placer', (tester) async {
        final position = Completer<Coordonnees?>();
        await ouvrirOuEtQuand(tester, position: _PositionLente(position));
        await tester.tap(find.text('Pas dans Tabl ?'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.enterText(find.byType(TextField).first, 'Chez Toni');
        await tester.tap(find.text('Placer sur la carte'));
        await tester.pump(const Duration(milliseconds: 100));
        // La position n'est pas encore là : pas de carte sur Bruxelles.
        expect(find.byType(TablCarteMapbox), findsNothing);

        position.complete((latitude: 50.6455, longitude: 5.5733));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(carte(tester).latitudeInitiale, 50.6455);
        expect(carte(tester).clair, isTrue);
        expect(find.text('Chez Toni'), findsWidgets);

        await tester.tap(find.byType(TablBoutonRetour));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(TablCarteMapbox), findsNothing);
        expect(find.text('Placer sur la carte'), findsOneWidget);

        // Rouverte (la position est connue : tout de suite), « Placer ici ».
        await tester.tap(find.text('Placer sur la carte'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text('Placer ici'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Sur la carte'), findsOneWidget);
      });

      testWidgets('« Quel restaurant ? », onglet Carte : la même carte, '
          'partie des photos', (tester) async {
        final base = _BaseZone();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => choisirRestaurant(
                    context,
                    rechercheLieuService: base,
                    positionService: null,
                    endroits: const [(latitude: 50.6, longitude: 5.5)],
                  ),
                  child: const Text('Ouvrir'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Ouvrir'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text('Carte'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        // Le temps du fondu, le fond seul : la carte, lourde à créer, ne
        // le fige pas.
        expect(find.byType(CarteChoixRestaurant), findsOneWidget);
        expect(find.byType(TablCarteMapbox), findsNothing);
        await tester.pump(const Duration(milliseconds: 400));
        expect(carte(tester).latitudeInitiale, 50.6);
        expect(carte(tester).entreeDouce, isTrue);
        carte(tester).onZoneVisible(50.599, 5.499, 50.601, 5.501, 16.2);
        await tester.pump(const Duration(milliseconds: 400));
        expect(base.zooms, [16]);
        expect(dessines(tester).where((p) => p['nombre'] == 12), hasLength(1));
        // Retour à la liste : en fondu, la carte s'efface.
        await tester.tap(find.text('Liste'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.byType(CarteChoixRestaurant), findsOneWidget);
        expect(find.text('Chercher un restaurant'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(CarteChoixRestaurant), findsNothing);
      });

      testWidgets('de trop loin : « Rapprochez-vous », rien de demandé', (
        tester,
      ) async {
        final base = _BaseZone();
        await ouvrirAvecCarte(
          tester,
          endroits: const [(latitude: 50.6, longitude: 5.5)],
          recherche: base,
        );
        carte(tester).onZoneVisible(50.4, 5.3, 50.8, 5.7, 12.4);
        await tester.pump();
        expect(base.zooms, isEmpty);
        expect(
          find.text('Rapprochez-vous pour voir les restaurants'),
          findsOneWidget,
        );
      });
    });

    group('la maison', () {
      /// Le champ « Chez qui, ou où ? ».
      Finder champ() => find.byType(TextField).first;
      String ecrit(WidgetTester tester) =>
          tester.widget<TextField>(champ()).controller!.text;

      Future<void> ecrire(WidgetTester tester, String texte) async {
        await tester.enterText(champ(), texte);
        await tester.pumpAndSettle();
      }

      testWidgets('bascule la feuille hors des restaurants, et revient', (
        tester,
      ) async {
        await ouvrir(
          tester,
          lieu: comptoir,
          proches: [
            [comptoir],
          ],
        );
        expect(find.text('Chez qui, ou où ?'), findsNothing);

        await versLaMaison(tester);
        expect(find.text('Chez qui, ou où ?'), findsOneWidget);
        expect(find.text('Chez moi'), findsOneWidget);
        expect(find.text('Pique-nique'), findsOneWidget);
        expect(find.text('CHEZ PERSONNE'), findsNothing);
        expect(find.text('Autre'), findsNothing);
        expect(find.text('Le Comptoir'), findsNothing);

        await versLaMaison(tester);
        expect(find.text('Le Comptoir'), findsOneWidget);
      });

      testWidgets('la carte, à côté de la maison, seulement côté '
          'restaurants', (tester) async {
        await ouvrir(
          tester,
          lieu: comptoir,
          proches: [
            [comptoir],
          ],
        );
        expect(find.bySemanticsLabel('Choisir sur la carte'), findsOneWidget);

        await versLaMaison(tester);
        expect(find.bySemanticsLabel('Choisir sur la carte'), findsNothing);

        await versLaMaison(tester);
        expect(find.bySemanticsLabel('Choisir sur la carte'), findsOneWidget);
      });

      testWidgets('« Chez moi » : choisi aussitôt, sans adresse ni '
          'position', (tester) async {
        LieuRestaurant? resultat;
        await ouvrir(tester, lieu: comptoir, surResultat: (r) => resultat = r);

        await versLaMaison(tester);
        await toucher(tester, 'Chez moi');
        expect(find.text('Où'), findsNothing);

        final lieu = resultat!;
        expect(lieu.genre, GenreLieu.domicile);
        expect(lieu.latitude, isNull);
        expect(lieu.longitude, isNull);
        expect(lieu.adresse, isNull);
        expect(lieu.libelle, 'Chez vous');
      });

      testWidgets('un lieu personnel ouvre la feuille côté maison, écrit et '
          'coché', (tester) async {
        await ouvrir(tester, lieu: const LieuRestaurant.domicile());

        expect(ecrit(tester), 'Chez moi');
        expect(
          tester.getSemantics(find.bySemanticsLabel('Chez moi')),
          isSemantics(isSelected: true),
        );
        // Toutes les suggestions restent proposées.
        expect(find.text('Pique-nique'), findsOneWidget);
      });

      testWidgets('toucher une personne : « Chez emma », liée par son '
          'profil, choisi aussitôt', (tester) async {
        LieuRestaurant? resultat;
        await ouvrir(
          tester,
          lieu: null,
          suivis: [martin, emma],
          surResultat: (r) => resultat = r,
        );

        await versLaMaison(tester);
        await tester.tap(find.bySemanticsLabel('Chez emma'));
        await tester.pumpAndSettle();
        expect(find.text('Où'), findsNothing);

        final lieu = resultat!;
        expect(lieu.genre, GenreLieu.chez);
        expect(lieu.hoteId, 'emma');
        expect(lieu.libelle, 'Chez emma');
        expect(lieu.latitude, isNull);
      });

      testWidgets('écrire filtre les suggestions', (tester) async {
        await ouvrir(tester, lieu: null, suivis: [martin, emma]);

        await versLaMaison(tester);
        await ecrire(tester, 'em');
        expect(find.bySemanticsLabel('Chez emma'), findsOneWidget);
        expect(find.bySemanticsLabel('Chez martin'), findsNothing);
        expect(find.text('Chez moi'), findsNothing);
        expect(find.text('Pique-nique'), findsNothing);

        await ecrire(tester, 'pique');
        expect(find.text('Pique-nique'), findsOneWidget);
        expect(find.text('En voyage'), findsNothing);
      });

      testWidgets('« Chez @martin » écrit à la main, puis « OK » du '
          'clavier : lié à son profil, la feuille se ferme', (tester) async {
        LieuRestaurant? resultat;
        await ouvrir(
          tester,
          lieu: null,
          suivis: [martin, emma],
          surResultat: (r) => resultat = r,
        );

        await versLaMaison(tester);
        await ecrire(tester, 'Chez @martin');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Où'), findsNothing);
        expect(resultat!.hoteId, 'martin');
      });

      testWidgets('beaucoup de personnes : tout reste visible', (tester) async {
        await ouvrir(
          tester,
          lieu: null,
          suivis: [
            for (var i = 0; i < 40; i++)
              ProfilPublic(
                id: 'p$i',
                pseudo: 'personne$i',
                statut: StatutAbonnement.abonne,
              ),
          ],
        );
        await versLaMaison(tester);

        // La rangée défile de côté : les suggestions
        // restent à l'écran sans faire défiler la feuille.
        final ecran = tester.view.physicalSize / tester.view.devicePixelRatio;
        for (final texte in ['Pique-nique', 'Une fête']) {
          expect(
            tester.getRect(find.text(texte)).bottom,
            lessThanOrEqualTo(ecran.height),
            reason: texte,
          );
        }
        expect(find.text('Chez moi'), findsOneWidget);
      });

      testWidgets('« Chez Mamie » : quelqu\'un hors Tabl, juste un nom', (
        tester,
      ) async {
        LieuRestaurant? resultat;
        await ouvrir(tester, lieu: null, surResultat: (r) => resultat = r);

        // Écrit, puis la feuille fermée à côté : il est gardé.
        await versLaMaison(tester);
        await ecrire(tester, 'chez Mamie');
        await fermerAcote(tester);

        final lieu = resultat!;
        expect(lieu.nom, 'Chez Mamie');
        expect(lieu.genre, GenreLieu.chez);
        expect(lieu.hoteId, isNull);
      });

      testWidgets('« chez » seul : un mot le demande, la feuille reste', (
        tester,
      ) async {
        LieuRestaurant? resultat;
        await ouvrir(tester, lieu: null, surResultat: (r) => resultat = r);

        await versLaMaison(tester);
        await ecrire(tester, 'chez ');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Donnez-lui un nom.'), findsOneWidget);
        expect(find.text('Où'), findsOneWidget);
        expect(resultat, isNull);

        // Fermée quand même : rien de valable, rien ne change.
        await fermerAcote(tester);
        expect(resultat, isNull);
      });

      testWidgets('toucher « Pique-nique » : choisi aussitôt', (tester) async {
        LieuRestaurant? resultat;
        await ouvrir(tester, lieu: null, surResultat: (r) => resultat = r);

        await versLaMaison(tester);
        await toucher(tester, 'Pique-nique');
        expect(find.text('Où'), findsNothing);

        expect(resultat!.genre, GenreLieu.ailleurs);
        expect(resultat!.nom, 'Pique-nique');
      });

      testWidgets('un autre mot : un lieu sans hôte ni adresse', (
        tester,
      ) async {
        LieuRestaurant? resultat;
        await ouvrir(tester, lieu: null, surResultat: (r) => resultat = r);

        await versLaMaison(tester);
        await ecrire(tester, 'Au bord du lac');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(resultat!.genre, GenreLieu.ailleurs);
        expect(resultat!.nom, 'Au bord du lac');
        expect(resultat!.latitude, isNull);
      });

      testWidgets('vider le champ : on revient au restaurant (rien n\'a '
          'changé)', (tester) async {
        LieuRestaurant? resultat;
        await ouvrir(
          tester,
          lieu: comptoir,
          proches: [
            [comptoir],
          ],
          surResultat: (r) => resultat = r,
        );

        await versLaMaison(tester);
        await ecrire(tester, 'Pique');
        await ecrire(tester, '');
        await fermerAcote(tester);

        expect(resultat, isNull);
      });
    });

    testWidgets('fermée sans rien choisir : null', (tester) async {
      var rendu = false;
      LieuRestaurant? resultat;
      await ouvrir(
        tester,
        lieu: comptoir,
        surResultat: (r) {
          rendu = true;
          resultat = r;
        },
      );

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(rendu, isTrue);
      expect(resultat, isNull);
    });
  });

  group('Avec qui', () {
    final gens = [
      const ProfilPublic(
        id: 'p1',
        pseudo: 'Zoé',
        statut: StatutAbonnement.abonne,
      ),
      const ProfilPublic(
        id: 'p2',
        pseudo: 'Clément',
        statut: StatutAbonnement.abonne,
      ),
      const ProfilPublic(
        id: 'p3',
        pseudo: 'Louis',
        statut: StatutAbonnement.aucun,
        meSuit: true,
      ),
    ];

    testWidgets('toucher une personne la coche aussitôt', (tester) async {
      final recus = <Set<String>>[];
      await _poser(tester, (context) {
        ouvrirFeuilleAvecQui(
          context,
          personnes: gens,
          selection: {'p1'},
          onChange: recus.add,
        );
        return const SizedBox();
      });
      await _ouvrir(tester);

      await tester.tap(find.text('Clément'));
      await tester.pump();
      expect(recus.last, {'p1', 'p2'});
      expect(
        tester.getSemantics(find.bySemanticsLabel('Clément')),
        isSemantics(isChecked: true),
      );

      await tester.tap(find.text('Zoé'));
      await tester.pump();
      expect(recus.last, {'p2'});
    });

    testWidgets('une personne cochée reste à sa place ; elle monte en tête '
        'quand la recherche change, et à la prochaine ouverture', (
      tester,
    ) async {
      var selection = <String>{};
      await _poser(tester, (context) {
        ouvrirFeuilleAvecQui(
          context,
          personnes: gens,
          selection: selection,
          onChange: (s) => selection = s,
        );
        return const SizedBox();
      });
      await _ouvrir(tester);
      double y(String pseudo) => tester.getTopLeft(find.text(pseudo)).dy;

      // Louis, dernier : touché, il ne bouge pas sous le doigt.
      final avant = y('Louis');
      expect(avant, greaterThan(y('Zoé')));
      await tester.tap(find.text('Louis'));
      await tester.pumpAndSettle();
      expect(y('Louis'), avant);
      expect(find.text('AVEC VOUS'), findsNothing);

      // Une recherche, puis effacée : il est en tête, sous « Avec vous ».
      await tester.enterText(find.byType(TextField), 'zo');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.text('AVEC VOUS'), findsOneWidget);
      expect(y('Louis'), lessThan(y('Zoé')));

      // Rouverte : il y est d'emblée.
      Navigator.of(tester.element(find.text('Louis'))).pop();
      await tester.pumpAndSettle();
      await _ouvrir(tester);
      expect(selection, {'p3'});
      expect(find.text('AVEC VOUS'), findsOneWidget);
      expect(y('Louis'), lessThan(y('Zoé')));
    });

    testWidgets('en cherchant, les cochées d\'abord parmi les résultats', (
      tester,
    ) async {
      await _poser(tester, (context) {
        ouvrirFeuilleAvecQui(
          context,
          personnes: gens,
          selection: {'p3'},
          onChange: (_) {},
        );
        return const SizedBox();
      });
      await _ouvrir(tester);
      await tester.enterText(find.byType(TextField), 'o');
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Louis')).dy,
        lessThan(tester.getTopLeft(find.text('Zoé')).dy),
      );
    });

    testWidgets('la recherche filtre sans tenir compte des accents', (
      tester,
    ) async {
      await _poser(tester, (context) {
        ouvrirFeuilleAvecQui(
          context,
          personnes: gens,
          selection: {},
          onChange: (_) {},
        );
        return const SizedBox();
      });
      await _ouvrir(tester);

      await tester.enterText(find.byType(TextField), 'zoe');
      await tester.pump();

      expect(find.text('Zoé'), findsOneWidget);
      expect(find.text('Clément'), findsNothing);

      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pump();
      expect(find.text('Aucune personne trouvée.'), findsOneWidget);
    });

    testWidgets('les personnes récentes passent en tête', (tester) async {
      await _poser(tester, (context) {
        ouvrirFeuilleAvecQui(
          context,
          personnes: gens,
          selection: {},
          recentsIds: const ['p3'],
          onChange: (_) {},
        );
        return const SizedBox();
      });
      await _ouvrir(tester);

      expect(find.text('RÉCEMMENT À TABLE AVEC VOUS'), findsOneWidget);
    });

    testWidgets('au-delà de 20 personnes, rien ne se coche', (tester) async {
      final foule = [
        for (var i = 0; i < 21; i++)
          ProfilPublic(
            id: 'f$i',
            pseudo: 'Convive $i',
            statut: StatutAbonnement.abonne,
          ),
      ];
      final recus = <Set<String>>[];
      await _poser(tester, (context) {
        ouvrirFeuilleAvecQui(
          context,
          personnes: foule,
          selection: {for (var i = 0; i < 20; i++) 'f$i'},
          onChange: recus.add,
        );
        return const SizedBox();
      });
      await _ouvrir(tester);
      expect(find.text('20 au plus'), findsOneWidget);

      await tester.ensureVisible(find.text('Convive 20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Convive 20'));
      await tester.pump();
      expect(recus, isEmpty);

      // En décocher une rend la place.
      await tester.ensureVisible(find.text('Convive 19'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Convive 19'));
      await tester.pump();
      await tester.tap(find.text('Convive 20'));
      await tester.pump();
      expect(recus.last, contains('f20'));
      expect(recus.last, hasLength(20));
    });

    testWidgets('sans personne à taguer, un mot l\'explique', (tester) async {
      await _poser(tester, (context) {
        ouvrirFeuilleAvecQui(
          context,
          personnes: const [],
          selection: {},
          onChange: (_) {},
        );
        return const SizedBox();
      });
      await _ouvrir(tester);

      expect(find.textContaining('suivez des gens'), findsOneWidget);
    });
  });
}

class _FausseRecherche extends RechercheLieuServiceSimule {
  _FausseRecherche(this.lieux);

  final List<LieuRestaurant> lieux;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => [
    for (final l in lieux)
      if (normaliserPourRecherche(
        l.nom,
      ).contains(normaliserPourRecherche(texte)))
        l,
  ];
}

/// Une position qui arrive quand le test le décide.
class _PositionLente implements PositionService {
  _PositionLente(this.reponse);
  final Completer<Coordonnees?> reponse;
  @override
  Future<Coordonnees?> positionActuelle() => reponse.future;
}

/// La base de la carte : Bibo seul, et douze lieux serrés en une bulle.
class _BaseZone extends RechercheLieuServiceSimule {
  final zones = <ZoneCarte>[];
  final zooms = <int>[];
  final bibo = const LieuRestaurant(
    nom: 'Bibo',
    ville: 'Liège',
    restaurantId: 'bibo',
    latitude: 50.6004,
    longitude: 5.5003,
  );

  @override
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom}) async {
    zones.add(zone);
    zooms.add(zoom);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return (
      lieux: [bibo],
      groupes: [(latitude: 50.5996, longitude: 5.4998, nombre: 12)],
    );
  }
}
