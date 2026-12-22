// Vérification visuelle du Fil sur le simulateur, à comparer à la maquette
// « Fil 14 » : le haut (« Tabl. », la cloche et son nombre), une
// publication (ressenti, lieu, réactions par émoji, signet, dernier
// commentaire) et la barre de navigation ; puis le choix des émojis, une
// réaction posée et le détail des notes. Ensuite, le profil : une photo de
// la grille ouvre ses moments comme dans le Fil, et on revient en
// glissant vers la droite (capturé à mi-chemin).
//
//   (cd <dossier des photos> && python3 -m http.server 8799)
//   flutter test integration_test/fil_visuel_test.dart -d <simulateur>
//
// À chaque « CAPTURE:nom », le Mac prend l'écran
// (`xcrun simctl io <simulateur> screenshot`). Jamais sur le simulateur où
// l'on se sert de l'app : le test la réinstalle, sa session et ses
// brouillons partent.
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/services/services_simules.dart';

const _serveur = 'http://127.0.0.1:8799';

class _FauxAbonnementService extends AbonnementServiceSimule {
  const _FauxAbonnementService();
}

class _FauxAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Quatre notifications pas encore vues : « 4 » sur la cloche.
class _Notifications extends NotificationServiceSimule {
  const _Notifications();

  @override
  Future<({List<NotificationTabl> notifications, DateTime? vuesLe})>
  mesNotifications() async => (
    notifications: [
      for (final qui in ['Tom', 'Léa', 'Hugo', 'Inès'])
        NotificationTabl(
          type: TypeNotification.reaction,
          acteur: (id: qui, pseudo: qui, photoUrl: null),
          creeLe: DateTime.now(),
          souvenirId: 'kumo',
          restaurantNom: 'Kumo',
        ),
    ],
    vuesLe: null,
  );
}

class _Fil extends SouvenirServiceSimule {
  const _Fil();

  /// Mes moments, sur mon profil.
  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async => [
    if (auteurId == 'moi')
      for (final (i, (nom, photo)) in [
        ('Kumo', 'p01'),
        ('Bibo', 'p02'),
        ('Forno Rosso', 'selfie'),
      ].indexed)
        SouvenirFeed(
          id: 'mien-$i',
          auteurId: 'moi',
          auteurPseudo: 'moi',
          estAMoi: true,
          photoUrl: '$_serveur/$photo.jpg',
          legende: 'Une belle soirée.',
          restaurantNom: nom,
          ville: 'Liège',
          categories: const ['Restaurant'],
          restaurantId: 'r-$i',
          moment: 'soir',
          dateVisite: DateTime(2026, 11 - i, 10),
          emotion: Emotion.coupDeCoeur,
          rangVisite: 1,
          nombreReactions: 3 - i,
          reactionsParEmoji: {'😍': 3 - i},
          nombreCommentaires: 0,
        ),
  ];

  @override
  Future<List<SouvenirFeed>> feed() async => [
    SouvenirFeed(
      id: 'kumo',
      auteurId: 'julie-id',
      auteurPseudo: 'Julie',
      auteurPhotoUrl: '$_serveur/selfie.jpg',
      photoUrl: '$_serveur/p01.jpg',
      legende:
          'Omakase au comptoir, douze temps. Le toro aburi valait à lui seul '
          'le détour.',
      restaurantNom: 'Kumo',
      ville: 'Châtelain',
      categories: const ['Japanese Restaurant'],
      restaurantId: 'r-kumo',
      moment: 'soir',
      dateVisite: DateTime(2026, 11, 14),
      emotion: Emotion.coupDeCoeur,
      rangVisite: 1,
      notes: const {'cuisine': 5, 'service': 4, 'ambiance': 5},
      nombreReactions: 12,
      reactionsParEmoji: const {'😋': 5, '😍': 4, '🔥': 3},
      nombreCommentaires: 6,
      derniersCommentaires: [
        Commentaire(
          id: 'c1',
          texte: 'On cale une date en décembre ?',
          creeLe: DateTime(2026, 11, 15),
          auteurPseudo: 'Tom',
          estLeMien: false,
        ),
      ],
      presents: const [PersonnePresente(id: 'tom', pseudo: 'Tom')],
    ),
    SouvenirFeed(
      id: 'bibo',
      auteurId: 'leo-id',
      auteurPseudo: 'Léo',
      photoUrl: '$_serveur/p02.jpg',
      legende: 'Le meilleur cappuccino du quartier.',
      restaurantNom: 'Bibo',
      ville: 'Liège',
      categories: const ['Café'],
      restaurantId: 'r-bibo',
      moment: 'matin',
      dateVisite: DateTime(2026, 10, 3),
      emotion: Emotion.satisfait,
      rangVisite: 3,
      nombreReactions: 0,
      nombreCommentaires: 0,
    ),
  ];
}

Widget _app() => FournisseurServices(
  services: ServicesSimules(
    auth: _FauxAuthService(),
    abonnements: const _FauxAbonnementService(),
    souvenirs: const _Fil(),
    notifications: const _Notifications(),
  ),
  child: MaterialApp(
    theme: TablTheme.charte(),
    debugShowCheckedModeBanner: false,
    home: EcranPrincipal(
      utilisateur: const Utilisateur(
        id: 'moi',
        email: 'moi@exemple.com',
        pseudo: 'moi',
      ),
      ouvrirParcours: (_, _) async => null,
    ),
  ),
);

/// Laisse arriver les photos et les polices, puis demande la capture.
Future<void> _capture(WidgetTester tester, String nom) async {
  await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
  await tester.pumpAndSettle();
  debugPrint('CAPTURE:$nom');
  await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('le profil : une photo ouvre ses moments comme dans le Fil', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Profil'));
    await tester.pumpAndSettle();
    await _capture(tester, 'profil_1_grille');

    await tester.tap(find.bySemanticsLabel(RegExp('^Bibo, ')));
    await tester.pumpAndSettle();
    await _capture(tester, 'profil_2_moments');

    // À mi-chemin : le profil réapparaît dessous.
    final geste = await tester.startGesture(const Offset(120, 450));
    for (var i = 0; i < 10; i++) {
      await geste.moveBy(const Offset(16, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    debugPrint('CAPTURE:profil_3_glisse');
    await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
    for (var i = 0; i < 10; i++) {
      await geste.moveBy(const Offset(16, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await geste.up();
    await tester.pumpAndSettle();
    await _capture(tester, 'profil_4_retour');
    expect(find.text('Une belle soirée.'), findsNothing);
  });

  testWidgets('le Fil, comme la maquette', (tester) async {
    await tester.pumpWidget(_app());
    Future<void> capture(String nom) => _capture(tester, nom);

    await tester.pumpAndSettle();
    await capture('fil_1_haut');

    await tester.longPress(find.byType(TablReactionsPublication).first);
    await tester.pumpAndSettle();
    await capture('fil_2_choix_emojis');

    await tester.tap(find.bySemanticsLabel('Réagir avec 🔥'));
    await tester.pumpAndSettle();
    await capture('fil_3_reaction_posee');

    await tester.tap(find.byType(TablSceauRessenti).first);
    await tester.pumpAndSettle();
    await capture('fil_4_detail_notes');
    await tester.tap(find.byType(TablSceauRessenti).first);
    await tester.pumpAndSettle();

    await tester.drag(
      find.byType(TablReactionsPublication).first,
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
    await capture('fil_5_defile');
  });
}
