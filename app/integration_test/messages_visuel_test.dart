import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Les messages et les boîtes de l'app, sur un vrai écran : chaque
// « CAPTURE:nom » est le moment d'une capture d'écran.

Future<void> _pause(WidgetTester t, String nom) async {
  await t.pumpAndSettle();
  debugPrint('CAPTURE:$nom');
  await Future<void>.delayed(const Duration(seconds: 2));
}

/// Un écran rempli, pour voir le message posé sur du contenu.
class _Ecran extends StatelessWidget {
  const _Ecran({required this.surContexte});

  final void Function(BuildContext) surContexte;

  @override
  Widget build(BuildContext context) {
    surContexte(context);
    final c = TablCouleurs.of(context);
    return Scaffold(
      backgroundColor: c.fond,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 70, 16, 16),
        children: [
          Text('Fil', style: c.titreEcran),
          for (final nom in ['Bibo', 'Le Comptoir', 'Chez Paul'])
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: TablCartePleine(
                child: SizedBox(
                  height: 180,
                  child: Center(child: Text(nom, style: c.nom)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('messages et confirmations', (tester) async {
    late BuildContext ecran;
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: _Ecran(surContexte: (c) => ecran = c),
      ),
    );
    await tester.pumpAndSettle();

    afficherMessage(ecran, 'Moment supprimé.');
    await _pause(tester, 'messages_1_confirmation');

    afficherErreur(ecran);
    await _pause(tester, 'messages_2_erreur');

    demanderConfirmation(
      ecran,
      titre: 'Supprimer ce moment ?',
      texte:
          'Il disparaîtra de votre profil, avec ses photos, ses réactions '
          'et ses commentaires. C\'est définitif.',
      action: 'Supprimer',
      destructive: true,
    );
    await _pause(tester, 'messages_3_confirmation_destructive');
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    demanderConfirmation(
      ecran,
      titre: 'Rendre votre profil public ?',
      texte: 'Tous les utilisateurs de Tabl pourront voir vos moments.',
      action: 'Rendre public',
    );
    await _pause(tester, 'messages_4_confirmation');
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    // Dans la caméra : la nuit.
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: TablNuit(
          ecranEntier: true,
          child: Builder(
            builder: (context) {
              ecran = context;
              return const ColoredBox(color: Colors.black);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    afficherMessage(
      ecran,
      'Photo supprimée',
      action: (libelle: 'Annuler', onPresse: () {}),
    );
    await _pause(tester, 'messages_5_nuit_action');
  });
}
