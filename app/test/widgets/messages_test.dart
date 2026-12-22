import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BuildContext ecran;

  Future<void> demarrer(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              ecran = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
  }

  group('message furtif', () {
    testWidgets('en haut de l’écran, puis il repart seul', (tester) async {
      await demarrer(tester);
      afficherMessage(ecran, 'Moment supprimé.');
      await tester.pumpAndSettle();

      expect(find.text('Moment supprimé.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Moment supprimé.')).dy,
        lessThan(200),
      );
      expect(find.byIcon(Icons.error_outline_rounded), findsNothing);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Moment supprimé.'), findsNothing);
    });

    testWidgets('un nouveau message remplace le précédent', (tester) async {
      await demarrer(tester);
      afficherMessage(ecran, 'Compte bloqué.');
      await tester.pumpAndSettle();
      afficherMessage(ecran, 'Compte débloqué.');
      await tester.pumpAndSettle();

      expect(find.text('Compte bloqué.'), findsNothing);
      expect(find.text('Compte débloqué.'), findsOneWidget);
    });

    testWidgets('une page ou un voile qui s’ouvre ne le fait pas rejouer', (
      tester,
    ) async {
      await demarrer(tester);
      afficherMessage(ecran, 'Votre Top 3 est complet');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 2500));
      final voile = OverlayEntry(builder: (_) => const SizedBox());
      addTearDown(voile.dispose);
      Overlay.of(ecran, rootOverlay: true).insert(voile);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('Votre Top 3 est complet'), findsNothing);
      voile.remove();
    });

    testWidgets('un toucher le ferme', (tester) async {
      await demarrer(tester);
      afficherMessage(ecran, 'Flash auto');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Flash auto'));
      await tester.pumpAndSettle();
      expect(find.text('Flash auto'), findsNothing);
    });

    testWidgets('une erreur : son signe, et l’erreur générique par '
        'défaut', (tester) async {
      await demarrer(tester);
      afficherErreur(ecran);
      await tester.pumpAndSettle();

      expect(find.text(messageErreurGenerique), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      expect(messageErreurGenerique, endsWith('Réessayez.'));
    });

    testWidgets('sans réseau, l’erreur générique le dit', (tester) async {
      final absent = ValueNotifier(true);
      reseauAbsent = absent;
      addTearDown(() => reseauAbsent = null);
      await demarrer(tester);
      afficherErreur(ecran);
      await tester.pumpAndSettle();
      expect(find.text('Aucune connexion internet'), findsOneWidget);
      absent.value = false;
      expect(messageErreurGenerique, endsWith('Réessayez.'));
    });

    testWidgets('au-dessus d’une feuille ouverte', (tester) async {
      await demarrer(tester);
      showModalBottomSheet<void>(
        context: ecran,
        builder: (feuille) => SizedBox(
          height: 300,
          child: TextButton(
            onPressed: () => afficherMessage(feuille, 'Brouillon supprimé.'),
            child: const Text('Supprimer'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();

      // Touchable : il n'est pas sous le voile de la feuille.
      expect(find.text('Brouillon supprimé.').hitTestable(), findsOneWidget);
    });

    testWidgets('une action : la toucher la fait, et ferme le message', (
      tester,
    ) async {
      await demarrer(tester);
      var annule = 0;
      afficherMessage(
        ecran,
        'Photo supprimée',
        action: (libelle: 'Annuler', onPresse: () => annule++),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      expect(annule, 1);
      expect(find.text('Photo supprimée'), findsNothing);
    });
  });

  group('confirmation', () {
    testWidgets('l’action rend vrai, en rouge, au-dessus du refus', (
      tester,
    ) async {
      bool? reponse;
      await demarrer(tester);
      demanderConfirmation(
        ecran,
        titre: 'Supprimer ce moment ?',
        texte: 'C’est définitif.',
        action: 'Supprimer',
        destructive: true,
      ).then((r) => reponse = r);
      await tester.pumpAndSettle();

      expect(find.text('Supprimer ce moment ?'), findsOneWidget);
      expect(find.text('C’est définitif.'), findsOneWidget);
      final c = TablCouleurs.of(ecran);
      final action = tester.widget<Text>(find.text('Supprimer'));
      expect(action.style?.color, c.erreur);
      expect(
        tester.getCenter(find.text('Supprimer')).dy,
        lessThan(tester.getCenter(find.text('Annuler')).dy),
      );

      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      expect(reponse, isTrue);
      expect(find.byType(TablDialogue), findsNothing);
    });

    testWidgets('le refus, ou toucher à côté, rend faux', (tester) async {
      bool? reponse;
      await demarrer(tester);
      demanderConfirmation(
        ecran,
        titre: 'Abandonner les modifications ?',
        action: 'Abandonner',
        annuler: 'Continuer',
      ).then((r) => reponse = r);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(reponse, isFalse);

      reponse = null;
      demanderConfirmation(
        ecran,
        titre: 'Abandonner les modifications ?',
        action: 'Abandonner',
      ).then((r) => reponse = r);
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(reponse, isFalse);
    });

    testWidgets('une action pas encore permise ne fait rien', (tester) async {
      await demarrer(tester);
      var propose = 0;
      ouvrirDialogue<void>(
        ecran,
        builder: (_) => TablDialogue(
          titre: 'Proposer un restaurant',
          contenu: const Text('champs'),
          actions: [
            (
              libelle: 'Proposer',
              onPresse: null,
              style: StyleAction.principale,
            ),
            (
              libelle: 'Annuler',
              onPresse: () => propose++,
              style: StyleAction.refus,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Proposer'));
      await tester.pumpAndSettle();
      expect(find.byType(TablDialogue), findsOneWidget);
      expect(propose, 0);
    });
  });
}
