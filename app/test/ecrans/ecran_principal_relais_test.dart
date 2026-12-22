import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/ecran_accueil.dart';
import 'package:app/ecrans/ecran_carte.dart';
import 'package:app/ecrans/ecran_feed.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/ecrans/ecran_profil.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/navigation/vers_la_carte.dart';
import '../services/services_simules.dart';

/// Le Fil : ce que le serveur rend change quand [publie] passe à vrai, et
/// [appelsFeed] compte les chargements.
class _FauxSouvenirService extends SouvenirServiceSimule {
  int appelsFeed = 0;
  int appelsProfil = 0;
  bool publie = false;

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async {
    appelsProfil++;
    return const [];
  }

  @override
  Future<List<SouvenirFeed>> feed() async {
    appelsFeed++;
    return [
      if (publie) _moment('2', 'Chez Nouveau'),
      _moment('1', 'Le Comptoir'),
    ];
  }
}

SouvenirFeed _moment(String id, String restaurantNom) => SouvenirFeed(
  id: id,
  photoUrl: null,
  legende: 'Onze petites assiettes.',
  restaurantNom: restaurantNom,
  ville: 'Paris',
  moment: 'soir',
  dateVisite: DateTime(2026, 8, 20),
  auteurPseudo: 'martin',
  nombreReactions: 0,
  nombreCommentaires: 0,
  auteurId: 'martin-id',
);

void main() {
  late _FauxSouvenirService souvenirs;
  ResultatCloche? resultatDuParcours;
  var parcoursOuverts = 0;

  setUp(() {
    souvenirs = _FauxSouvenirService();
    resultatDuParcours = null;
    parcoursOuverts = 0;
  });

  /// L'écran principal dont le parcours de création rend [resultatDuParcours].
  Future<void> demarrer(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(souvenirs: souvenirs),
        child: MaterialApp(
          home: EcranPrincipal(
            utilisateur: const Utilisateur(
              id: 'moi',
              email: 'moi@exemple.com',
              pseudo: 'moi',
            ),
            ouvrirParcours: (_, _) async {
              parcoursOuverts++;
              return resultatDuParcours;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('le profil ne se charge qu’une fois ouvert', (tester) async {
    await demarrer(tester);
    expect(souvenirs.appelsFeed, 1);
    expect(souvenirs.appelsProfil, 0);
    expect(find.byType(EcranProfil), findsNothing);

    await tester.tap(find.bySemanticsLabel('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(EcranProfil), findsOneWidget);
    expect(souvenirs.appelsProfil, 1);
  });

  group('brouillon ouvert', () {
    late Directory racine;
    late BrouillonsLocaux brouillons;

    setUp(() {
      racine = Directory.systemTemp.createTempSync('principal_brouillons');
      brouillons = BrouillonsLocaux(racine);
    });
    tearDown(() => racine.deleteSync(recursive: true));

    Future<void> lancer(WidgetTester tester) async {
      await tester.pumpWidget(
        FournisseurServices(
          services: ServicesSimules(
            souvenirs: souvenirs,
            envois: EnvoiPublicationsSimule(brouillons),
          ),
          child: MaterialApp(
            home: EcranPrincipal(
              utilisateur: const Utilisateur(
                id: 'moi',
                email: 'moi@exemple.com',
                pseudo: 'moi',
              ),
              ouvrirParcours: (_, _) async {
                parcoursOuverts++;
                return null;
              },
            ),
          ),
        ),
      );
      // Les brouillons se lisent sur le disque : du vrai temps.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<Brouillon> unBrouillon(WidgetTester tester) async =>
        (await tester.runAsync(
          () => brouillons.ajouterPhoto(
            octets: Uint8List.fromList([1, 2, 3]),
            priseLe: DateTime(2026, 11, 17, 12),
          ),
        ))!;

    testWidgets('fermée en plein parcours, l\'app s\'ouvre sur ce '
        'brouillon', (tester) async {
      final b = await unBrouillon(tester);
      await tester.runAsync(
        () => brouillons.marquerOuvert(b.id, EtapeCreation.finalisation),
      );
      await lancer(tester);
      expect(parcoursOuverts, 1);
    });

    testWidgets('sinon elle s\'ouvre normalement ; un point sur « + » dit '
        'qu\'un brouillon attend', (tester) async {
      await unBrouillon(tester);
      final semantique = tester.ensureSemantics();
      await lancer(tester);
      expect(parcoursOuverts, 0);
      expect(
        find.bySemanticsLabel('Publier un moment, un brouillon à terminer'),
        findsOneWidget,
      );
      semantique.dispose();
    });
  });

  int ongletAffiche(WidgetTester tester) => tester
      .widget<TablOngletsGlissants>(find.byType(TablOngletsGlissants))
      .index;

  Future<void> aller(WidgetTester tester, String libelle) async {
    await tester.tap(find.bySemanticsLabel(libelle));
    await tester.pumpAndSettle();
  }

  /// Publie depuis le profil, pour que le retour au Fil se voie.
  Future<void> publierDepuisLeProfil(
    WidgetTester tester,
    ResultatCloche? resultat,
  ) async {
    await demarrer(tester);
    await aller(tester, 'Profil');
    expect(ongletAffiche(tester), TablOnglet.profil.index);
    resultatDuParcours = resultat;
    await aller(tester, 'Publier un moment');
    expect(parcoursOuverts, 1);
  }

  for (final issue in [IssueCloche.publie, IssueCloche.dejaPublie]) {
    testWidgets('$issue : retour au Fil rafraîchi, le nouveau moment en haut, '
        'sans message', (tester) async {
      await demarrer(tester);
      expect(find.text('Chez Nouveau'), findsNothing);
      await aller(tester, 'Profil');
      souvenirs.publie = true;
      resultatDuParcours = ResultatCloche(issue);

      await aller(tester, 'Publier un moment');

      expect(ongletAffiche(tester), TablOnglet.feed.index);
      expect(souvenirs.appelsFeed, 2);
      expect(find.byType(EcranFeed), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      final nouveau = tester.getTopLeft(find.text('CHEZ NOUVEAU')).dy;
      final ancien = tester.getTopLeft(find.text('LE COMPTOIR')).dy;
      expect(nouveau, lessThan(ancien));
    });
  }

  testWidgets('publié, mais des Tables en échec : le Fil, et un message '
      'discret (jamais un succès sans réserve)', (tester) async {
    await publierDepuisLeProfil(
      tester,
      const ResultatCloche(IssueCloche.publie, tablesEnEchec: ['t1', 't2']),
    );

    expect(ongletAffiche(tester), TablOnglet.feed.index);
    expect(souvenirs.appelsFeed, 2);
    expect(
      find.text('Publié, mais impossible de le partager avec 2 Tables.'),
      findsOneWidget,
    );
  });

  testWidgets('Modifier : on reste où l\'on est, rien ne bouge', (
    tester,
  ) async {
    await publierDepuisLeProfil(
      tester,
      const ResultatCloche(IssueCloche.modifier),
    );

    expect(ongletAffiche(tester), TablOnglet.profil.index);
    expect(souvenirs.appelsFeed, 1);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('parcours quitté avant la cloche : rien ne bouge', (
    tester,
  ) async {
    await publierDepuisLeProfil(tester, null);

    expect(ongletAffiche(tester), TablOnglet.profil.index);
    expect(souvenirs.appelsFeed, 1);
    expect(find.byType(SnackBar), findsNothing);
  });

  final gardes = {
    IssueCloche.annule:
        'Publication annulée. Votre moment est gardé sur ce téléphone.',
    IssueCloche.brouillonGarde: 'Votre moment est gardé sur ce téléphone.',
    IssueCloche.enAttente: 'Votre moment sera envoyé dès que possible.',
  };
  for (final entree in gardes.entries) {
    testWidgets('${entree.key} : le Fil n\'est pas rechargé, un message dit '
        'où est le moment', (tester) async {
      await publierDepuisLeProfil(tester, ResultatCloche(entree.key));

      expect(ongletAffiche(tester), TablOnglet.profil.index);
      expect(souvenirs.appelsFeed, 1);
      expect(find.text(entree.value), findsOneWidget);
    });
  }

  testWidgets('« Voir sur la carte » d\'une page ouverte par-dessus : elle '
      'se referme et l\'onglet Carte montre ce qui est demandé', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final navigateur = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(souvenirs: souvenirs),
        versLaCarte: VersLaCarte(),
        child: MaterialApp(
          navigatorKey: navigateur,
          home: const EcranPrincipal(
            utilisateur: Utilisateur(
              id: 'moi',
              email: 'moi@exemple.com',
              pseudo: 'moi',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Une liste, ouverte par-dessus les onglets.
    const demande = DemandeCarte(
      filtres: FiltresCarte(
        liste: (nom: 'Dimanche en famille', restaurantsIds: ['bibo']),
      ),
    );
    navigateur.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => ouvrirLaCarte(context, demande),
            child: const Text('Voir sur la carte'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir sur la carte'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // La carte Mapbox, une vue native, n'existe pas ici.
    tester.takeException();

    expect(find.text('Voir sur la carte'), findsNothing);
    final carte = tester.widget<EcranCarte>(find.byType(EcranCarte));
    expect(carte.estOnglet, isTrue);
    expect(identical(carte.demande, demande), isTrue);
    expect(
      tester
          .widget<TablOngletsGlissants>(find.byType(TablOngletsGlissants))
          .index,
      TablOnglet.carte.index,
    );
  });

  testWidgets('la session prend fin ailleurs : retour à l\'accueil', (
    tester,
  ) async {
    final auth = _AuthSessionPerdue();
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(souvenirs: souvenirs, auth: auth),
        child: const MaterialApp(
          home: EcranPrincipal(
            utilisateur: Utilisateur(
              id: 'moi',
              email: 'moi@exemple.com',
              pseudo: 'moi',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EcranAccueil), findsNothing);

    auth.perdre();
    await tester.pumpAndSettle();
    expect(find.byType(EcranPrincipal), findsNothing);
    expect(find.byType(EcranAccueil), findsOneWidget);
    expect(
      find.text('Votre session a pris fin. Reconnectez-vous.'),
      findsOneWidget,
    );
  });
}

class _AuthSessionPerdue extends AuthServiceSimule {
  final _perdue = StreamController<void>.broadcast();

  void perdre() => _perdue.add(null);

  @override
  Stream<void> get sessionPerdue => _perdue.stream;
}
