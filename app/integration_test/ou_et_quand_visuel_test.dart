import 'package:app/ecrans/feuille_ou_et_quand.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// La feuille « Où et quand », côté maison, et la grille d'un profil, sur un
// vrai écran : chaque « CAPTURE:nom » est le moment d'une capture.

Future<void> _pause(WidgetTester t, String nom) async {
  await t.pumpAndSettle();
  debugPrint('CAPTURE:$nom');
  await Future<void>.delayed(const Duration(seconds: 2));
}

const _suivis = [
  ProfilPublic(id: 'm', pseudo: 'martin', statut: StatutAbonnement.abonne),
  ProfilPublic(id: 'e', pseudo: 'emma', statut: StatutAbonnement.abonne),
  ProfilPublic(id: 'v', pseudo: 'victor', statut: StatutAbonnement.abonne),
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la maison : un champ, des suggestions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => ouvrirFeuilleOuEtQuand(
                  context,
                  lieu: null,
                  moment: 'soir',
                  endroits: const [],
                  prochesParEndroit: const [],
                  repere: RepereDistance.photo,
                  rechercheLieuService: null,
                  positionService: null,
                  personnesSuivies: Future.value(_suivis),
                ),
                child: const Text('Ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Pas au restaurant'));
    await _pause(tester, 'maison_1_vide');

    await tester.enterText(find.byType(TextField).first, 'pi');
    await _pause(tester, 'maison_2_filtre');

    // Une suggestion touchée : c'est le lieu, la feuille se ferme.
    await tester.tap(find.text('Pique-nique'));
    await _pause(tester, 'maison_3_choisi');
  });

  testWidgets('la grille : le signe « plusieurs photos »', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
              TablAlbumMoments(
                periodes: const [],
                onPeriodeEnHaut: (_) {},
                tuiles: [
                  for (var i = 0; i < 9; i++)
                    TuileMoment(
                      photoUrl: null,
                      libelle: 'Moment $i',
                      plusieursPhotos: i.isEven,
                      onPresse: () {},
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await _pause(tester, 'grille_1_signes');
  });
}
