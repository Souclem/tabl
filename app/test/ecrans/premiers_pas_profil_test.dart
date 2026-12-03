import 'package:app/ecrans/ecran_import_souvenirs.dart';
import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../services/services_simules.dart';

/// Un compte neuf, puis trois repas d'avant ([rempli]).
class _Compte extends SouvenirServiceSimule {
  bool rempli = false;

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async => [
    if (rempli)
      for (final nom in ['Bibo', 'Kumo', 'Àlto'])
        SouvenirFeed(
          id: nom,
          auteurId: 'moi',
          auteurPseudo: 'moi',
          photoUrl: null,
          legende: '',
          restaurantNom: nom,
          ville: 'Liège',
          moment: 'soir',
          dateVisite: DateTime(2026, 5, 2),
          nombreReactions: 0,
          nombreCommentaires: 0,
          estAMoi: true,
          estSouvenir: true,
        ),
  ];

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async => [
    if (rempli)
      for (final nom in ['Bibo', 'Kumo', 'Àlto'])
        VisiteProfil(
          restaurantId: 'r-$nom',
          nom: nom,
          ville: 'Liège',
          latitude: 50.64,
          longitude: 5.57,
          dateVisite: DateTime(2026, 5, 2),
        ),
  ];

  @override
  Future<Set<String>> empreintesImportees() async => const {};
}

class _Abonnements extends AbonnementServiceSimule {
  const _Abonnements();

  @override
  Future<CompteursProfil> compteurs(String profilId) async =>
      (moments: 0, abonnes: 0, abonnements: 0);
}

/// Du vrai temps (les contours des pays se lisent hors de l'interface) et
/// des images.
Future<void> _attendre(WidgetTester tester, {int images = 12}) async {
  for (var i = 0; i < images; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  testWidgets('Fil vide → ses repas d’avant → le palier, puis les bulles d’un '
      'profil rempli', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final compte = _Compte();
    // Les bulles du Fil et du « ciel » sont déjà passées.
    final memoire = MemoirePremiersPasSimulee({
      'moi': {
        'ecran:fil',
        'fil-apercu',
        'fil-barre',
        'relais-profil',
        'imp-astuce',
      },
    });
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(
          souvenirs: compte,
          abonnements: const _Abonnements(),
          tables: TableServiceSimule(),
          rechercheLieu: const RechercheLieuServiceSimule(),
          premiersPas: PremiersPas(memoire),
        ),
        child: MaterialApp(
          theme: TablTheme.charte(),
          home: EcranPrincipal(
            utilisateur: const Utilisateur(
              id: 'moi',
              email: 'moi@exemple.com',
              pseudo: 'moi',
            ),
            ouvrirParcours: (_, _) async => null,
          ),
        ),
      ),
    );
    await _attendre(tester);
    expect(memoire.parCompte['moi'], contains('palier:depart'));

    await tester.tap(find.text('Ajouter mes repas d’avant'));
    await _attendre(tester);
    expect(find.byType(EcranImportSouvenirs), findsOneWidget);

    compte.rempli = true;
    Navigator.of(tester.element(find.byType(EcranImportSouvenirs))).pop(3);
    await _attendre(tester);

    // Le palier d'abord, seul.
    expect(find.text('Votre Top 3 est complet'), findsOneWidget);
    expect(find.byType(TablBulleGuide), findsNothing);

    // Puis la visite d'un profil rempli, jamais celle d'un profil vide.
    await tester.pump(const Duration(seconds: 3));
    await _attendre(tester);
    expect(find.text('Votre Top 3 est complet'), findsNothing);
    expect(find.text('Votre Top 3 vous attend'), findsNothing);
    expect(find.text('Votre couverture'), findsOneWidget);
  });
}
