// Vérification visuelle de la fiche d'un restaurant sur le simulateur : les
// notes qui montent, le prix et les infos, les proches, les publications,
// le classement, le formulaire en deux étapes, les listes, puis la même
// fiche la nuit. Services
// simulés : rien n'est lu ni écrit dans la vraie base.
//
//   (cd <dossier des photos> && python3 -m http.server 8799)
//   flutter test integration_test/fiche_restaurant_visuel_test.dart \
//     -d <simulateur de test>
//
// Les photos viennent de http://127.0.0.1:8799/ (p_comptoir.jpg…, et
// f_mathieu.jpg… pour les visages) ; sans serveur, pas d'image.
// Chaque « CAPTURE:nom » du journal marque le moment d'une capture d'écran.
import 'package:app/ecrans/feuille_restaurant.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/services/services_simules.dart';

const _serveur = 'http://127.0.0.1:8799';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la fiche d\'un restaurant', (tester) async {
    for (final (nom, theme) in [
      ('jour', TablTheme.charte()),
      ('nuit', TablTheme.nuit()),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(nom),
          theme: theme,
          debugShowCheckedModeBanner: false,
          home: FournisseurServices(
            services: ServicesSimules(
              ficheRestaurant: const _Fiche(),
              position: const _Position(),
            ),
            child: FicheRestaurant(
              nom: 'Le Comptoir des Récollets',
              sousTitre: 'Bistronomie · Rue Sœurs-de-Hasque 112, Liège',
              restaurantId: 'r1',
              latitude: 50.64,
              longitude: 5.57,
              souvenirService: _Souvenirs(),
              abonnementService: const _Abonnements(),
              avisService: _Avis(),
              onVoirSurLaCarte: () {},
            ),
          ),
        ),
      );
      // Les notes montent de zéro.
      await _attendre(tester, 0.3);
      await _capture(tester, '$nom-0-chargement', attente: 0.2);
      await _attendre(tester, 4);
      await _capture(tester, '$nom-1-menu');

      // « On y va ? » : à qui, quand.
      await tester.tap(find.text('On y va ?'));
      await _attendre(tester, 1);
      await _capture(tester, '$nom-1a-on-y-va');
      await tester.tap(find.text('nour'));
      await tester.tap(find.text('mathieu'));
      await tester.tap(find.text('Ce week-end'));
      await _attendre(tester, 0.6);
      await _capture(tester, '$nom-1b-on-y-va-choisis');
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await _attendre(tester, 1);

      final page = find.byType(SingleChildScrollView).first;
      Future<void> defiler(double de) async {
        await tester.timedDrag(
          page,
          Offset(0, -de),
          const Duration(milliseconds: 600),
        );
        await _attendre(tester, 0.4);
      }

      void enHaut() => Scrollable.of(
        tester.element(find.byType(TablMenuFiche)),
      ).position.jumpTo(0);

      await defiler(500);
      await _capture(tester, '$nom-2-proches');
      await tester.ensureVisible(find.byType(TablAdresseFiche));
      await _attendre(tester, 0.6);
      await _capture(tester, '$nom-2a-itineraire');
      await tester.tap(
        find.text('En voiture').evaluate().isEmpty
            ? find.byIcon(Icons.directions_car_rounded)
            : find.text('En voiture'),
      );
      await _attendre(tester, 0.5);
      await _capture(tester, '$nom-2b-itineraire-voiture');
      await defiler(560);
      await _capture(tester, '$nom-3-classement-arrive', attente: 0.2);
      await _attendre(tester, 3);
      await _capture(tester, '$nom-3-classement');
      await defiler(900);
      await _capture(tester, '$nom-4-formulaire');
      await tester.tap(find.text('15–25 €').last);
      await tester.tap(find.text('Avec des enfants'));
      await tester.tap(find.text('En amoureux'));
      await _attendre(tester, 0.6);
      await _capture(tester, '$nom-4-formulaire-coche');
      await tester.ensureVisible(find.text('Continuer'));
      await _attendre(tester, 0.5);
      await tester.tap(find.text('Continuer'));
      await _attendre(tester, 1.2);
      await _capture(tester, '$nom-5-cases');
      await tester.tap(find.text('Menu enfant').last);
      await tester.tap(find.text('Cocktails').last);
      await defiler(600);
      await _capture(tester, '$nom-5-cases-bas');
      await tester.ensureVisible(find.text('Envoyer'));
      await _attendre(tester, 0.5);
      await tester.tap(find.text('Envoyer'));
      await _attendre(tester, 0.9);
      await _capture(tester, '$nom-6-merci', attente: 0.2);
      await _attendre(tester, 3);
      await _capture(tester, '$nom-7-replie');
      enHaut();
      await _attendre(tester, 1);
      await defiler(420);
      await _attendre(tester, 2);
      await tester.tap(find.text('Terrasse').first);
      await _attendre(tester, 1.2);
      await _capture(tester, '$nom-8-vu-sur-place');
      // Le formulaire est envoyé : je peux donner mon avis.
      await tester.tap(find.text('Terrasse').last);
      await _attendre(tester, 1.2);
      await _capture(tester, '$nom-8a-avis');
      await tester.tap(find.text('Pas d\u2019accord'));
      await _attendre(tester, 1.2);
      await _capture(tester, '$nom-8b-pas-d-accord');
      Navigator.of(tester.element(find.byType(BottomSheet).last)).pop();
      await _attendre(tester, 1);
      if (nom == 'nuit') break;
      enHaut();
      await _attendre(tester, 1);
      await tester.tap(find.textContaining('Voir les'));
      await _attendre(tester, 1.5);
      await _capture(tester, '$nom-9-ce-qui-ressort');
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await _attendre(tester, 1);
    }
  });
}

/// Marque une capture, puis laisse [attente] secondes à la capture d'écran.
Future<void> _capture(
  WidgetTester tester,
  String nom, {
  double attente = 2.5,
}) async {
  debugPrint('CAPTURE:$nom');
  await _attendre(tester, attente);
}

Future<void> _attendre(WidgetTester tester, double secondes) async {
  final fin = DateTime.now().add(
    Duration(milliseconds: (secondes * 1000).round()),
  );
  while (DateTime.now().isBefore(fin)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

SouvenirFeed _moment(
  String id,
  String auteur,
  DateTime date, {
  Emotion emotion = Emotion.coupDeCoeur,
  String? photo,
  Map<String, int> notes = const {},
}) {
  final moi = auteur == 'me';
  return SouvenirFeed(
    id: id,
    photoUrl: photo == null ? null : '$_serveur/p_$photo.jpg',
    legende: null,
    restaurantNom: 'Le Comptoir des Récollets',
    ville: 'Liège',
    moment: 'soir',
    dateVisite: date,
    auteurPseudo: moi
        ? 'clement'
        : '${auteur[0].toUpperCase()}${auteur.substring(1)}',
    auteurId: auteur,
    auteurPhotoUrl: '$_serveur/f_$auteur.jpg',
    nombreReactions: 0,
    nombreCommentaires: 0,
    emotion: emotion,
    estAMoi: moi,
    notes: notes,
    restaurantId: 'r1',
  );
}

class _Souvenirs extends SouvenirServiceSimule {
  @override
  Future<List<SouvenirFeed>> souvenirsDuRestaurant(String restaurantId) async =>
      [
        _moment(
          '1',
          'victor',
          DateTime(2026, 11, 21),
          emotion: Emotion.inoubliable,
          photo: 'comptoir',
          notes: {
            'cuisine': 5,
            'ambiance': 4,
            'service': 5,
            'lieu': 4,
            'qualite_prix': 4,
            'plat:Parking': 2,
          },
        ),
        _moment('moi1', 'me', DateTime(2026, 11, 13)),
        _moment(
          '2',
          'mathieu',
          DateTime(2026, 11, 5),
          photo: 'p2',
          notes: {
            'cuisine': 5,
            'service': 4,
            'ambiance': 3,
            'plat:Côte de porc': 5,
          },
        ),
        _moment(
          '3',
          'julie',
          DateTime(2026, 10, 5),
          photo: 'p1',
          notes: {
            'cuisine': 5,
            'lieu': 4,
            'qualite_prix': 5,
            'plat:Dessert au sarrasin': 5,
          },
        ),
        _moment(
          '4',
          'nour',
          DateTime(2026, 9, 5),
          photo: 'table',
          notes: {'service': 5, 'ambiance': 4, 'plat:Ris de veau': 5},
        ),
        _moment(
          '5',
          'mathieu',
          DateTime(2026, 6, 10),
          emotion: Emotion.satisfait,
          photo: 'p3',
          notes: {'plat:Asperges de Malines': 4},
        ),
        _moment(
          '6',
          'thomas',
          DateTime(2026, 4, 12),
          emotion: Emotion.satisfait,
          photo: 'salle',
          notes: {'plat:Vins nature': 4},
        ),
        _moment('moi2', 'me', DateTime(2026, 2, 10)),
        _moment(
          '7',
          'sarah',
          DateTime(2025, 11, 2),
          notes: {'plat:Côtes de porc': 4},
        ),
        _moment('moi3', 'me', DateTime(2025, 10, 1)),
        _moment(
          '8',
          'basile',
          DateTime(2025, 9, 2),
          notes: {'plat:Dessert au sarrasin': 4},
        ),
        for (var i = 0; i < 5; i++)
          _moment('m$i', 'mathieu', DateTime(2024 + i ~/ 3, 3 + i, 1)),
        _moment('n1', 'nour', DateTime(2024, 3, 1)),
        _moment('n2', 'nour', DateTime(2025, 2, 1)),
        _moment('t1', 'thomas', DateTime(2025, 6, 1)),
      ];
}

class _Fiche extends FicheRestaurantServiceSimule {
  const _Fiche();

  @override
  Future<Decouverte?> decouverte(String restaurantId) async => const Decouverte(
    annee: 2025,
    mois: 2,
    personneId: 'nour',
    pseudo: 'nour',
  );

  /// Assez pour les deux badges : dans les 10 % les mieux notés (le plus
  /// large), et ses habitués y reviennent.
  @override
  Future<List<ChiffresRestaurant>> restaurantsDeMesAbonnements() async => [
    const ChiffresRestaurant(
      restaurantId: 'r1',
      venus: 7,
      revenus: 3,
      ressentis: ['🤩', '🤩', '😍', '🤩'],
    ),
    for (var i = 0; i < 3; i++)
      ChiffresRestaurant(
        restaurantId: 'mieux$i',
        venus: 4,
        revenus: 0,
        ressentis: const ['🤩', '🤩', '🤩'],
      ),
    for (var i = 0; i < 36; i++)
      ChiffresRestaurant(
        restaurantId: 'autre$i',
        venus: 4,
        revenus: i == 0 ? 1 : 0,
        ressentis: const ['🙂', '😍', '🙂'],
      ),
  ];

  @override
  Future<ComptesInfos> infos(String restaurantId) async => const ComptesInfos(
    cases: {
      InfoRestaurant.terrasse: CompteInfo(oui: 22, sur: 30),
      InfoRestaurant.enfantsBienvenus: CompteInfo(oui: 14, sur: 30),
      InfoRestaurant.entreeSansMarche: CompteInfo(oui: 12, sur: 26),
      InfoRestaurant.vegetarien: CompteInfo(oui: 9, sur: 30),
      InfoRestaurant.halal: CompteInfo(oui: 12, sur: 30),
      InfoRestaurant.carteDesVins: CompteInfo(oui: 18, sur: 30),
      InfoRestaurant.cocktails: CompteInfo(oui: 2, sur: 30),
    },
    prix: {1: 2, 2: 9, 3: 4},
  );

  @override
  Future<List<PlaceRestaurant>> classement(String restaurantId) async => const [
    PlaceRestaurant(
      personneId: 'mathieu',
      moi: false,
      rang: 65,
      jusqua: 70,
      total: 48210,
    ),
    PlaceRestaurant(
      personneId: 'nour',
      moi: false,
      rang: 650,
      jusqua: 900,
      total: 48210,
    ),
    PlaceRestaurant(
      personneId: 'me',
      moi: true,
      rang: 1204,
      jusqua: 2200,
      total: 48210,
    ),
    PlaceRestaurant(
      personneId: 'thomas',
      moi: false,
      rang: 4200,
      jusqua: 8200,
      total: 48210,
    ),
    PlaceRestaurant(
      personneId: 'victor',
      moi: false,
      rang: 14200,
      jusqua: 48210,
      total: 48210,
    ),
  ];
}

/// Trois comptes que je suis ; nour et thomas me suivent aussi.
class _Abonnements extends AbonnementServiceSimule {
  const _Abonnements();

  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async {
    ProfilPublic p(String pseudo, {bool meSuit = false}) => ProfilPublic(
      id: pseudo,
      pseudo: pseudo,
      statut: StatutAbonnement.abonne,
      meSuit: meSuit,
      photoUrl: '$_serveur/f_$pseudo.jpg',
    );
    return (
      abonnes: const <ProfilPublic>[],
      abonnements: [
        p('mathieu'),
        p('nour', meSuit: true),
        p('thomas', meSuit: true),
        p('julie'),
        p('sarah'),
      ],
    );
  }
}

/// À un peu plus d'un kilomètre du restaurant.
class _Position implements PositionService {
  const _Position();

  @override
  Future<Coordonnees?> positionActuelle() async =>
      (latitude: 50.6305, longitude: 5.5620);
}

class _Avis implements AvisService {
  @override
  Future<void> demander({
    required String restaurantId,
    required List<String> destinataireIds,
    required String message,
  }) async {}

  @override
  Future<void> repondre(
    String demandeId,
    ReponseAvis reponse, {
    String? mot,
  }) async {}
}
