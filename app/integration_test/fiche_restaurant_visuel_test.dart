// Vérification visuelle de la fiche d'un restaurant sur le simulateur : le
// menu et toutes ses notes, les publications, les habitués, les infos, la
// liste de « Ce qui ressort », puis la même fiche la nuit. Services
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
          home: FicheRestaurant(
            nom: 'Le Comptoir des Récollets',
            sousTitre: 'Bistronomie · Rue Sœurs-de-Hasque 112, Liège',
            restaurantId: 'r1',
            latitude: 50.64,
            longitude: 5.57,
            souvenirService: _Souvenirs(),
            abonnementService: const AbonnementServiceSimule(),
            tableService: _Tables(),
            avisService: _Avis(),
            onVoirSurLaCarte: () {},
          ),
        ),
      );
      await _attendre(tester, 5);
      await _capture(tester, '$nom-1-menu');
      if (nom == 'nuit') break;

      final liste = find.byType(ListView).first;
      await tester.drag(liste, const Offset(0, -560));
      await _attendre(tester, 1.5);
      await _capture(tester, '$nom-2-publications');
      await tester.drag(liste, const Offset(0, -560));
      await _attendre(tester, 1.5);
      await _capture(tester, '$nom-3-habitues');
      await tester.drag(liste, const Offset(0, -900));
      await _attendre(tester, 1.5);
      await _capture(tester, '$nom-4-infos');

      await tester.drag(liste, const Offset(0, 3000));
      await _attendre(tester, 1);
      await tester.tap(find.textContaining('Voir les'));
      await _attendre(tester, 1.5);
      await _capture(tester, '$nom-5-ce-qui-ressort');
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await _attendre(tester, 1);
    }
  });
}

/// Marque une capture, puis laisse 2,5 s à la capture d'écran.
Future<void> _capture(WidgetTester tester, String nom) async {
  debugPrint('CAPTURE:$nom');
  await _attendre(tester, 2.5);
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

class _Tables extends TableServiceSimule {
  @override
  Future<List<ResumeTable>> mesTables() async => const [
    ResumeTable(
      id: 't1',
      nom: 'Les mardis',
      emoji: '🍝',
      nombreMembres: 4,
      etatTexte: '',
      actionRequise: false,
    ),
    ResumeTable(
      id: 't2',
      nom: 'Les cousins',
      emoji: '🥂',
      nombreMembres: 6,
      etatTexte: '',
      actionRequise: false,
    ),
  ];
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
