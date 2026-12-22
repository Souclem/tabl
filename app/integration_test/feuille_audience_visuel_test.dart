// Vérification visuelle : la feuille « Qui peut voir ? », « Seulement… »
// choisi, les personnes à cocher comme dans « Avec qui ».
// Services simulés : rien n'est écrit dans la vraie base.
import 'package:app/ecrans/feuille_audience.dart';
import 'package:app/services/services.dart';
import 'package:app/theme/tabl_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final sombre in [false, true]) {
    testWidgets('feuille audience ${sombre ? "sombre" : "claire"}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TablTheme.charte(),
          darkTheme: TablTheme.nuit(),
          themeMode: sombre ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            backgroundColor: Colors.black54,
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => ouvrirFeuilleAudience(
                    context,
                    audienceInitiale: const AudienceSouvenir(
                      mode: ModeAudience.seulement,
                      personneIds: {'p2'},
                    ),
                    abonnementService: _FauxAbonnements(),
                    donnees: Future.value(
                      const DonneesAudience(
                        contexte: ContexteAudience(
                          profilPrive: false,
                          abonnesIds: {},
                          membresParTable: {},
                        ),
                        relations: [
                          ProfilPublic(
                            id: 'p1',
                            pseudo: 'emma',
                            statut: StatutAbonnement.abonne,
                          ),
                          ProfilPublic(
                            id: 'p2',
                            pseudo: 'thomas',
                            statut: StatutAbonnement.abonne,
                          ),
                          ProfilPublic(
                            id: 'p3',
                            pseudo: 'lea.b',
                            statut: StatutAbonnement.aucun,
                            meSuit: true,
                          ),
                        ],
                        tables: [],
                      ),
                    ),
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
      expect(find.text('Qui peut voir ?'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      debugPrint('CAPTURE:feuille-audience-${sombre ? "sombre" : "claire"}');
      await tester.pump(const Duration(seconds: 2));
    });
  }
}

class _FauxAbonnements implements AbonnementService {
  @override
  ProfilVisite? profilDejaVu(String id) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
