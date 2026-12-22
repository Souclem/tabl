import 'package:app/ecrans/premiers_pas.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../services/services_simules.dart';

/// Un profil vide réduit à ses deux cibles : le Top 3, et le bouton qui
/// ajoute des souvenirs.
class _Profil extends StatefulWidget {
  const _Profil({required this.onAjouter});

  final VoidCallback onAjouter;

  @override
  State<_Profil> createState() => _ProfilState();
}

class _ProfilState extends State<_Profil> with PremiersPasDeLEcran<_Profil> {
  @override
  EcranGuide get ecranGuide => EcranGuide.profil;

  @override
  SituationGuide? get situationGuide =>
      const SituationGuide(moments: 0, souvenirs: 0, abonnements: 0);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: [
          const TablCible(
            id: 'top3',
            child: SizedBox(width: 240, height: 120, child: Text('Top 3')),
          ),
          const SizedBox(height: 300),
          TablCible(
            id: 'ajouter-souvenir',
            child: TextButton(
              onPressed: widget.onAjouter,
              child: const Text('Ajouter'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// L'Explorer réduit à son « + ».
class _Explorer extends StatefulWidget {
  const _Explorer();

  @override
  State<_Explorer> createState() => _ExplorerState();
}

class _ExplorerState extends State<_Explorer>
    with PremiersPasDeLEcran<_Explorer> {
  @override
  EcranGuide get ecranGuide => EcranGuide.explorer;

  @override
  SituationGuide? get situationGuide => const SituationGuide(
    moments: 3,
    souvenirs: 3,
    abonnements: 2,
    adressesDesAbonnements: true,
  );

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Align(
      alignment: Alignment.bottomCenter,
      child: TablCible(
        id: 'publier-barre',
        child: SizedBox(width: 60, height: 60, child: Text('+')),
      ),
    ),
  );
}

/// Quelques images : la bulle attend que sa cible soit posée, puis
/// apparaît.
Future<void> _attendre(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  late MemoirePremiersPasSimulee memoire;
  late PremiersPas premiersPas;
  late int ajouts;

  Future<void> ouvrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(premiersPas: premiersPas),
        child: MaterialApp(
          theme: TablTheme.charte(),
          home: _Profil(onAjouter: () => ajouts++),
        ),
      ),
    );
    await premiersPas.demarrer('moi');
    await _attendre(tester);
  }

  setUp(() {
    memoire = MemoirePremiersPasSimulee();
    premiersPas = PremiersPas(memoire);
    ajouts = 0;
  });

  testWidgets('la visite s’ouvre, « Suivant » passe à la bulle suivante', (
    tester,
  ) async {
    await ouvrir(tester);
    expect(find.text('Votre Top 3 vous attend'), findsOneWidget);
    expect(find.text('PREMIERS PAS · 2/7'), findsOneWidget);
    await tester.tap(find.text('Suivant'));
    await _attendre(tester);
    expect(find.text('Vos repas d’avant'), findsOneWidget);
    // Une bulle « Touchez » : pas de « Suivant », l'indice.
    expect(find.text('Suivant'), findsNothing);
    expect(find.text('Touchez'), findsOneWidget);
    expect(memoire.parCompte['moi'], contains('pro-objectif'));
  });

  testWidgets('le doigt traverse le voile sur la cible, pas ailleurs', (
    tester,
  ) async {
    await ouvrir(tester);
    await tester.tap(find.text('Suivant'));
    await _attendre(tester);

    // Ailleurs : le voile retient le doigt, la bulle reste.
    await tester.tapAt(const Offset(20, 820));
    await _attendre(tester);
    expect(find.text('Vos repas d’avant'), findsOneWidget);
    expect(ajouts, 0);

    // Sur la cible : le bouton reçoit le toucher, la visite se ferme.
    await tester.tap(find.text('Ajouter'), warnIfMissed: false);
    await _attendre(tester);
    expect(ajouts, 1);
    expect(find.text('Vos repas d’avant'), findsNothing);
    expect(premiersPas.visite, isNull);
    expect(memoire.parCompte['moi'], contains('pro-importer'));
  });

  testWidgets('« Passer » ferme la visite et retient ses bulles', (
    tester,
  ) async {
    await ouvrir(tester);
    await tester.tap(find.text('Passer'));
    await _attendre(tester);
    expect(find.text('Votre Top 3 vous attend'), findsNothing);
    expect(
      memoire.parCompte['moi'],
      containsAll(['pro-objectif', 'pro-importer']),
    );
  });

  testWidgets('la dernière bulle du fil : « Vos premiers pas sont faits »', (
    tester,
  ) async {
    // Tout est vu, sauf le « + » : la bulle 7/7, seule.
    memoire.parCompte['moi'] = {
      'relais:du',
      for (final c in chapitresGuide)
        for (final e in c.etapes) e.id,
      for (final e in EcranGuide.values) 'ecran:${e.name}',
      'relais-profil',
      'relais-retour',
      'relais-personnes',
      'relais-explorer',
    };
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(premiersPas: premiersPas),
        child: MaterialApp(theme: TablTheme.charte(), home: const _Explorer()),
      ),
    );
    await premiersPas.demarrer('moi');
    await _attendre(tester);
    expect(find.text('Votre prochain repas'), findsOneWidget);
    await tester.tap(find.text('Compris'));
    await _attendre(tester);
    expect(find.text('Votre prochain repas'), findsNothing);
    expect(find.text('Vos premiers pas sont faits'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('sans FournisseurServices ni compte, rien ne s’ouvre', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        home: _Profil(onAjouter: () {}),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Votre Top 3 vous attend'), findsNothing);
  });
}
