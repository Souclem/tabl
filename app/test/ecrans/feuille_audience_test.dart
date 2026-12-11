import 'package:app/ecrans/feuille_audience.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../services/services_simules.dart';

const _gens = [
  ProfilPublic(id: 'p1', pseudo: 'emma', statut: StatutAbonnement.abonne),
  ProfilPublic(id: 'p2', pseudo: 'thomas', statut: StatutAbonnement.abonne),
  ProfilPublic(
    id: 'p3',
    pseudo: 'léa',
    statut: StatutAbonnement.aucun,
    meSuit: true,
  ),
];

/// Ouvre la feuille ; [rendu] reçoit ce qu'elle rend.
Future<void> _ouvrir(
  WidgetTester tester, {
  AudienceSouvenir initiale = AudienceSouvenir.toutLeMonde,
  Set<String> tagues = const {},
  required void Function(AudienceSouvenir?) rendu,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: TablTheme.charte(),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => ouvrirFeuilleAudience(
                context,
                audienceInitiale: initiale,
                abonnementService: AbonnementServiceSimule(),
                amisTaguesIds: tagues,
                donnees: Future.value(
                  DonneesAudience(
                    contexte: const ContexteAudience(
                      profilPrive: true,
                      abonnesIds: {'p1', 'p2'},
                      membresParTable: {},
                    ),
                    relations: _gens,
                    tables: [
                      ResumeTable(
                        id: 't1',
                        nom: 'Les copains',
                        nombreMembres: 3,
                        etatTexte: '',
                        actionRequise: false,
                      ),
                    ],
                  ),
                ),
              ).then(rendu),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Ouvrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('trois choix, rien d\'autre : ni Tables, ni « Visible par… »', (
    tester,
  ) async {
    await _ouvrir(tester, rendu: (_) {});

    expect(find.text('Qui peut voir ?'), findsOneWidget);
    expect(find.text('Tout le monde'), findsOneWidget);
    expect(find.text('Seulement…'), findsOneWidget);
    expect(find.text('Tout le monde sauf…'), findsOneWidget);
    expect(find.text('Les copains'), findsNothing);
    expect(find.textContaining('Tables'), findsNothing);
    expect(find.textContaining('Visible par'), findsNothing);
    expect(find.textContaining('qui vous suivent'), findsNothing);
    // « Tout le monde » : pas de personnes à choisir.
    expect(find.byType(TablAvatar), findsNothing);
  });

  testWidgets('« Seulement… » : les personnes avec leur photo et une '
      'recherche ; « Enregistrer » rend celles cochées', (tester) async {
    AudienceSouvenir? audience;
    await _ouvrir(tester, rendu: (a) => audience = a);

    await tester.tap(find.text('Seulement…'));
    await tester.pumpAndSettle();
    expect(find.text('Des personnes'), findsNWidgets(2));
    expect(find.byType(TablAvatar), findsNWidgets(3));
    expect(find.text('Chercher une personne'), findsOneWidget);

    // Personne de coché : on ne peut pas encore enregistrer.
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Qui peut voir ?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'lea');
    await tester.pumpAndSettle();
    expect(find.text('emma'), findsNothing);
    await tester.tap(find.text('léa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(audience!.mode, ModeAudience.seulement);
    expect(audience!.personneIds, {'p3'});
  });

  testWidgets('« Tout le monde sauf… » repart d\'une liste vide, et les '
      'exclus montent en tête à la réouverture', (tester) async {
    AudienceSouvenir? audience;
    await _ouvrir(
      tester,
      initiale: const AudienceSouvenir(
        mode: ModeAudience.sauf,
        personneIds: {'p2'},
      ),
      rendu: (a) => audience = a,
    );

    expect(find.text('NE VERRONT PAS'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('thomas')).dy,
      lessThan(tester.getTopLeft(find.text('emma')).dy),
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(audience!.mode, ModeAudience.sauf);
    expect(audience!.personneIds, {'p2'});
  });

  testWidgets('une personne identifiée voit toujours : ni à cocher ni à '
      'exclure, d\'un mode à l\'autre', (tester) async {
    AudienceSouvenir? audience;
    await _ouvrir(
      tester,
      initiale: const AudienceSouvenir(
        mode: ModeAudience.seulement,
        personneIds: {'p1'},
      ),
      tagues: {'p2'},
      rendu: (a) => audience = a,
    );

    expect(find.textContaining('ne verra pas'), findsNothing);
    expect(find.text('Identifié · voit le moment'), findsOneWidget);
    // La toucher ne la retire pas de ceux qui voient.
    await tester.tap(find.text('thomas'));
    await tester.pumpAndSettle();

    // « Tout le monde sauf… » : elle ne s'exclut pas.
    await tester.tap(find.text('Tout le monde sauf…'));
    await tester.pumpAndSettle();
    expect(find.text('Identifié · voit le moment'), findsOneWidget);
    await tester.tap(find.text('thomas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(audience!.mode, ModeAudience.sauf);
    expect(audience!.personneIds, isEmpty);
  });

  testWidgets('« Seulement… » avec la seule personne identifiée : '
      'enregistrable', (tester) async {
    AudienceSouvenir? audience;
    await _ouvrir(
      tester,
      initiale: AudienceSouvenir.toutLeMonde,
      tagues: {'p2'},
      rendu: (a) => audience = a,
    );
    await tester.tap(find.text('Seulement…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(audience!.mode, ModeAudience.seulement);
  });
}
