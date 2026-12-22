// Vérification visuelle : les filtres de l'Explorer (2026-12-07). Chaque
// choix s'applique aussitôt, « Des proches » en photos (plusieurs à la
// fois), plus de « Une Table » ni de « Mon histoire », et le code couleur
// de la carte en bas. Aucun service : rien n'est lu ni écrit dans la
// vraie base.
//
//   flutter test integration_test/filtres_explorer_visuel_test.dart \
//     -d <simulateur> --dart-define-from-file=.env
//
// Chaque « CAPTURE:nom » du journal : une capture d'écran du simulateur.
import 'package:app/ecrans/feuille_filtres_explorer.dart';
import 'package:app/services/services.dart';
import 'package:app/theme/tabl_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _serveur = 'http://127.0.0.1:8799';

ProfilPublic _proche(String id, String pseudo, int photo) => ProfilPublic(
  id: id,
  pseudo: pseudo,
  photoUrl: '$_serveur/v${photo.toString().padLeft(2, '0')}.jpg',
  statut: StatutAbonnement.abonne,
);

final _proches = [
  _proche('emma', 'emma', 1),
  _proche('thomas', 'thomas', 2),
  _proche('lea', 'lea.b', 3),
  _proche('hugo', 'hugo', 4),
  _proche('zoe', 'zoé', 5),
  _proche('nina', 'nina_m', 6),
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final sombre in [false, true]) {
    final suffixe = sombre ? 'sombre' : 'claire';
    testWidgets('filtres de l’Explorer, $suffixe', (tester) async {
      final appliques = <FiltresCarte>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: TablTheme.charte(),
          darkTheme: TablTheme.nuit(),
          themeMode: sombre ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => ouvrirFiltresExplorer(
                    context,
                    filtres: const FiltresCarte(),
                    personnes: _proches,
                    compter: (f) async =>
                        12 - f.personnesIds.length * 3 - f.nombreActifs,
                    onChanger: appliques.add,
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
      expect(find.text('Une Table'), findsNothing);
      expect(find.text('Mon histoire'), findsNothing);

      // Le code couleur, en bas.
      await tester.ensureVisible(find.text('Vous y êtes allé'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      debugPrint('CAPTURE:filtres-legende-$suffixe');
      await tester.pump(const Duration(seconds: 2));

      // Un interrupteur : appliqué sans rien valider.
      await tester.tap(find.text('Coups de cœur'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(appliques.last.coupsDeCoeur, isTrue);

      // « Des proches » : deux choisis, en photos.
      await tester.ensureVisible(find.text('Des proches'));
      await tester.tap(find.text('Des proches'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('emma').last);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.bySemanticsLabel('lea.b').last);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(appliques.last.personnesIds, {'emma', 'lea'});
      // Le temps que les photos arrivent.
      await tester.pump(const Duration(seconds: 3));
      debugPrint('CAPTURE:filtres-proches-$suffixe');
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
