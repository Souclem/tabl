import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_image_mock/network_image_mock.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/ecran_carte.dart';
import 'package:app/ecrans/ecran_profil_autre.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

class _FauxSouvenirService extends SouvenirServiceSimule {
  _FauxSouvenirService(this.publications);

  final List<SouvenirFeed> publications;
  final List<String> auteursDemandes = [];

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async {
    auteursDemandes.add(auteurId);
    return publications;
  }

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async => [
    for (final s in publications)
      VisiteProfil(
        restaurantId: 'r-${s.restaurantNom}',
        nom: s.restaurantNom,
        ville: s.ville,
        categories: const [],
        dateVisite: s.dateVisite,
        lieuPersonnel: false,
      ),
  ];

  /// Mes moments où elle est taguée.
  List<SouvenirFeed> mesMomentsAvecElle = const [];

  @override
  Future<List<SouvenirFeed>> mesMomentsAvec(String profilId) async =>
      mesMomentsAvecElle;

  /// Les moments d'autres où elle est taguée, et pour qui on les a lus.
  List<SouvenirFeed> ouElleEstTaguee = const [];
  final List<String> tagsDemandes = [];

  @override
  Future<List<SouvenirFeed>> momentsOuTague(String profilId) async {
    tagsDemandes.add(profilId);
    return ouElleEstTaguee;
  }
}

class _FauxAbonnementService extends AbonnementServiceSimule {
  _FauxAbonnementService({
    required this.estPrive,
    required this.statut,
    this.meSuit = false,
  });

  final bool estPrive;

  /// Emma me suit déjà.
  final bool meSuit;
  StatutAbonnement statut;
  final List<String> suivis = [];
  final List<String> arretes = [];

  /// Je l'ai bloquée.
  bool bloque = false;
  final List<String> bloques = [];
  final List<String> debloques = [];

  @override
  Future<ProfilVisite> profil(String id) async => ProfilVisite(
    id: id,
    pseudo: 'emma',
    estPrive: estPrive,
    statut: statut,
    meSuit: meSuit,
    bloque: bloque,
  );

  @override
  Future<void> bloquer(String profilId) async {
    bloques.add(profilId);
    bloque = true;
    statut = StatutAbonnement.aucun;
  }

  @override
  Future<void> debloquer(String profilId) async {
    debloques.add(profilId);
    bloque = false;
  }

  @override
  Future<CompteursProfil> compteurs(String profilId) async =>
      (moments: 5, abonnes: 40, abonnements: 31);

  @override
  Future<StatutAbonnement> suivre(String suiviId) async {
    suivis.add(suiviId);
    statut = estPrive
        ? StatutAbonnement.demandeEnvoyee
        : StatutAbonnement.abonne;
    return statut;
  }

  @override
  Future<void> arreterDeSuivre(String suiviId) async {
    arretes.add(suiviId);
    statut = StatutAbonnement.aucun;
  }
}

SouvenirFeed _publication(
  String id,
  String restaurant, {
  List<PersonnePresente> presents = const [],
  String auteur = 'emma',
}) => SouvenirFeed(
  id: id,
  presents: presents,
  photoUrl: null,
  legende: 'Très bon.',
  restaurantNom: restaurant,
  ville: 'Liège',
  moment: 'soir',
  dateVisite: DateTime(2026, 9, 12),
  auteurPseudo: auteur,
  auteurId: '$auteur-id',
  nombreReactions: 0,
  nombreCommentaires: 0,
);

/// Ses listes publiques, et celles que j'enregistre.
class _FauxListeService extends ListeServiceSimule {
  final List<String> enregistrees = [];

  @override
  Future<List<ListeRestaurants>> listesDe(String auteurId) async => const [
    ListeRestaurants(
      id: 'l1',
      auteurId: 'emma-id',
      auteurPseudo: 'emma',
      nom: 'Liège, mes préférés',
      publique: true,
      restaurants: [
        RestaurantDeListe(restaurantId: 'r-Bibo', nom: 'Bibo', ville: 'Liège'),
      ],
    ),
  ];

  @override
  Future<void> enregistrer(String listeId, {required bool enregistrer}) async =>
      enregistrees.add(listeId);
}

Future<void> _ouvrir(
  WidgetTester tester, {
  required _FauxAbonnementService abonnements,
  required _FauxSouvenirService souvenirs,
  ListeService? listes,
  RetourService? retour,
}) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await mockNetworkImagesFor(() async {
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(
          carte: const CarteServiceSimule(),
          retour: retour,
        ),
        child: MaterialApp(
          theme: TablTheme.nuit(),
          home: EcranProfilAutre(
            profilId: 'emma-id',
            pseudo: 'emma',
            abonnementService: abonnements,
            souvenirService: souvenirs,
            listeService: listes ?? _FauxListeService(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  });
}

/// Une tuile des Souvenirs, par ce qu'en lit un lecteur d'écran.
Finder _tuile(String restaurant) =>
    find.bySemanticsLabel(RegExp('^$restaurant, '));

void main() {
  testWidgets('profil public : sa couverture, ses chiffres, ses moments', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    final souvenirs = _FauxSouvenirService([
      _publication('1', 'Bibo'),
      _publication('2', 'Le Comptoir'),
    ]);
    await _ouvrir(
      tester,
      abonnements: _FauxAbonnementService(
        estPrive: false,
        statut: StatutAbonnement.aucun,
      ),
      souvenirs: souvenirs,
    );

    expect(souvenirs.auteursDemandes, ['emma-id']);
    expect(find.text('emma'), findsWidgets);
    expect(find.text('TOP 3 RESTAURANTS'), findsOneWidget);
    expect(find.text('40 abonnés', findRichText: true), findsOneWidget);
    expect(find.text('31 abonnements', findRichText: true), findsOneWidget);
    expect(find.text('Suivre'), findsOneWidget);
    // Ce n'est pas mon profil : pas de « Ma carte », mais « Sa carte » et
    // « ⋯ » (signaler, bloquer).
    expect(find.byTooltip('Ma carte'), findsNothing);
    expect(find.byTooltip('Sa carte'), findsOneWidget);
    expect(find.byTooltip('Plus'), findsOneWidget);

    expect(find.byType(TablAlbumMoments), findsOneWidget);
    await mockNetworkImagesFor(() async {
      await tester.ensureVisible(_tuile('Bibo'));
      await tester.tap(_tuile('Bibo'));
      await tester.pumpAndSettle();
    });
    // Ses moments comme dans le Feed : son nom et sa tête sur la photo,
    // « ⋯ » pour le signaler, et Enregistrer.
    final bibo = find.ancestor(
      of: find.text('BIBO'),
      matching: find.byType(TablPublication),
    );
    expect(bibo, findsOneWidget);
    Finder dans(Finder f) => find.descendant(of: bibo, matching: f);
    expect(dans(find.text('emma')), findsOneWidget);
    expect(dans(find.byTooltip('Options')), findsOneWidget);
    expect(dans(find.byTooltip('Enregistrer')), findsOneWidget);

    // Sa tête : on revient sur son profil, on ne l'ouvre pas une
    // seconde fois.
    await mockNetworkImagesFor(() async {
      await tester.tap(dans(find.text('emma')));
      await tester.pumpAndSettle();
    });
    expect(bibo, findsNothing);
    expect(find.byType(TablAlbumMoments), findsOneWidget);
    semantique.dispose();
  });

  testWidgets('Tags : les moments d’autres où elle est taguée, lus à la '
      'première ouverture, la tête de qui les a publiés', (tester) async {
    final semantique = tester.ensureSemantics();
    final souvenirs = _FauxSouvenirService([_publication('1', 'Bibo')])
      ..ouElleEstTaguee = [_publication('t1', 'Kumo', auteur: 'hugo')];
    await _ouvrir(
      tester,
      abonnements: _FauxAbonnementService(
        estPrive: false,
        statut: StatutAbonnement.abonne,
      ),
      souvenirs: souvenirs,
    );
    expect(souvenirs.tagsDemandes, isEmpty);
    expect(_tuile('Kumo'), findsNothing);

    await tester.ensureVisible(find.byTooltip('Tags'));
    await tester.tap(find.byTooltip('Tags'));
    await tester.pumpAndSettle();

    expect(souvenirs.tagsDemandes, ['emma-id']);
    expect(_tuile('Kumo'), findsOneWidget);
    expect(_tuile('Bibo'), findsNothing);
    // La tête de hugo sur sa photo (son initiale, sans photo).
    expect(
      find.descendant(of: _tuile('Kumo'), matching: find.byType(TablAvatar)),
      findsOneWidget,
    );

    // On revient : déjà lus, pas relus.
    await tester.tap(find.byTooltip('Souvenirs'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tags'));
    await tester.pumpAndSettle();
    expect(souvenirs.tagsDemandes, ['emma-id']);
    semantique.dispose();
  });

  testWidgets('Tags : personne ne l’a encore taguée', (tester) async {
    await _ouvrir(
      tester,
      abonnements: _FauxAbonnementService(
        estPrive: false,
        statut: StatutAbonnement.abonne,
      ),
      souvenirs: _FauxSouvenirService([_publication('1', 'Bibo')]),
    );
    await tester.ensureVisible(find.byTooltip('Tags'));
    await tester.tap(find.byTooltip('Tags'));
    await tester.pumpAndSettle();
    expect(find.text('Personne n’a encore tagué emma.'), findsOneWidget);
  });

  testWidgets('ses listes publiques : « Liste de emma », à épingler', (
    tester,
  ) async {
    final listes = _FauxListeService();
    await _ouvrir(
      tester,
      abonnements: _FauxAbonnementService(
        estPrive: false,
        statut: StatutAbonnement.abonne,
      ),
      souvenirs: _FauxSouvenirService([_publication('1', 'Bibo')]),
      listes: listes,
    );
    await tester.ensureVisible(find.byTooltip('Listes'));
    await tester.tap(find.byTooltip('Listes'));
    await tester.pumpAndSettle();

    // Pas de « Nouvelle liste » chez un autre.
    expect(find.text('Nouvelle liste'), findsNothing);
    await tester.tap(find.text('Liège, mes préférés'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Liste de emma'), findsOneWidget);
    expect(find.byTooltip('Plus'), findsNothing);

    await tester.tap(find.byTooltip('Épingler'));
    await tester.pumpAndSettle();
    expect(listes.enregistrees, ['l1']);
    expect(find.byTooltip('Épinglée'), findsOneWidget);
  });

  testWidgets('« Toi & emma » : nos moments à deux, à revoir', (tester) async {
    final semantique = tester.ensureSemantics();
    const moi = PersonnePresente(id: 'moi', pseudo: 'clem', estMoi: true);
    final souvenirs = _FauxSouvenirService([
      _publication('1', 'Bibo', presents: const [moi]),
      _publication('2', 'Le Comptoir'),
    ]);
    await _ouvrir(
      tester,
      abonnements: _FauxAbonnementService(
        estPrive: false,
        statut: StatutAbonnement.abonne,
      ),
      souvenirs: souvenirs,
    );

    expect(find.text('Toi & emma'), findsOneWidget);
    expect(find.textContaining('1 moment ensemble'), findsOneWidget);

    await tester.tap(find.text('Revoir vos moments'));
    await tester.pumpAndSettle();
    expect(find.text('Vos moments à deux'), findsOneWidget);
    expect(_tuile('Bibo'), findsOneWidget);
    expect(_tuile('Le Comptoir'), findsNothing);
    semantique.dispose();
  });

  testWidgets('elle me suit et pas moi : « Suivre en retour »', (tester) async {
    final abonnements = _FauxAbonnementService(
      estPrive: false,
      statut: StatutAbonnement.aucun,
      meSuit: true,
    );
    await _ouvrir(
      tester,
      abonnements: abonnements,
      souvenirs: _FauxSouvenirService(const []),
    );

    expect(find.text('Suivre en retour'), findsOneWidget);
    expect(find.text('Suivre'), findsNothing);

    await tester.tap(find.text('Suivre en retour'));
    await tester.pumpAndSettle();
    expect(abonnements.suivis, ['emma-id']);
    expect(find.text('Abonné'), findsOneWidget);
  });

  testWidgets('« Sa carte » : l\'Explorer, filtré sur cette personne', (
    tester,
  ) async {
    await _ouvrir(
      tester,
      abonnements: _FauxAbonnementService(
        estPrive: false,
        statut: StatutAbonnement.aucun,
      ),
      souvenirs: _FauxSouvenirService([_publication('1', 'Bibo')]),
    );

    await tester.tap(find.byTooltip('Sa carte'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // La carte Mapbox, une vue native, n'existe pas ici.
    tester.takeException();

    final carte = tester.widget<EcranCarte>(find.byType(EcranCarte));
    expect(carte.filtresInitiaux.personnesIds, {'emma-id'});
    expect(carte.personneFiltree?.pseudo, 'emma');
    expect(carte.estOnglet, isFalse);
  });

  testWidgets('profil privé non suivi : rien que l\'en-tête, puis demande', (
    tester,
  ) async {
    final souvenirs = _FauxSouvenirService([_publication('1', 'Bibo')]);
    final abonnements = _FauxAbonnementService(
      estPrive: true,
      statut: StatutAbonnement.aucun,
    );
    await _ouvrir(tester, abonnements: abonnements, souvenirs: souvenirs);

    expect(find.text('Ce profil est privé'), findsOneWidget);
    // Rien à montrer sur une carte.
    expect(find.byTooltip('Sa carte'), findsNothing);
    // Son nombre d'expériences reste visible, comme sur Instagram.
    expect(find.text('5'), findsOneWidget);
    // Ses publications, même si elles arrivaient, ne sont pas montrées.
    expect(find.text('Bibo'), findsNothing);

    await tester.tap(find.text('Suivre'));
    await tester.pumpAndSettle();

    expect(abonnements.suivis, ['emma-id']);
    expect(find.text('Demande envoyée'), findsOneWidget);
    expect(find.text('Ce profil est privé'), findsOneWidget);
  });

  testWidgets('profil privé suivi : visible ; ne plus suivre le recache', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    final souvenirs = _FauxSouvenirService([_publication('1', 'Bibo')]);
    final abonnements = _FauxAbonnementService(
      estPrive: true,
      statut: StatutAbonnement.abonne,
    );
    await _ouvrir(tester, abonnements: abonnements, souvenirs: souvenirs);

    expect(_tuile('Bibo'), findsOneWidget);

    await tester.tap(find.text('Abonné'));
    await tester.pumpAndSettle();
    expect(find.text('Ne plus suivre emma ?'), findsOneWidget);
    await tester.tap(find.text('Ne plus suivre'));
    await tester.pumpAndSettle();

    expect(abonnements.arretes, ['emma-id']);
    expect(find.text('Ce profil est privé'), findsOneWidget);
    expect(_tuile('Bibo'), findsNothing);
    expect(find.text('Suivre'), findsOneWidget);
    semantique.dispose();
  });

  testWidgets('« ⋯ » → Bloquer : après confirmation, plus rien d\'elle', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    final souvenirs = _FauxSouvenirService([_publication('1', 'Bibo')]);
    final abonnements = _FauxAbonnementService(
      estPrive: false,
      statut: StatutAbonnement.abonne,
    );
    await _ouvrir(tester, abonnements: abonnements, souvenirs: souvenirs);
    expect(_tuile('Bibo'), findsOneWidget);

    await tester.tap(find.byTooltip('Plus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bloquer'));
    await tester.pumpAndSettle();
    expect(find.text('Bloquer emma ?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(TablDialogue),
        matching: find.text('Bloquer'),
      ),
    );
    await tester.pumpAndSettle();

    expect(abonnements.bloques, ['emma-id']);
    expect(find.text('Compte bloqué'), findsOneWidget);
    expect(_tuile('Bibo'), findsNothing);
    expect(find.text('Suivre'), findsNothing);
    expect(find.text('Débloquer'), findsOneWidget);
    semantique.dispose();
  });

  testWidgets('compte bloqué : « Débloquer » rend ses moments', (tester) async {
    final semantique = tester.ensureSemantics();
    final souvenirs = _FauxSouvenirService([_publication('1', 'Bibo')]);
    final abonnements = _FauxAbonnementService(
      estPrive: false,
      statut: StatutAbonnement.aucun,
    )..bloque = true;
    await _ouvrir(tester, abonnements: abonnements, souvenirs: souvenirs);
    expect(find.text('Compte bloqué'), findsOneWidget);
    expect(_tuile('Bibo'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Débloquer'));
    await tester.pumpAndSettle();
    expect(find.text('Débloquer emma ?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(TablDialogue),
        matching: find.text('Débloquer'),
      ),
    );
    await tester.pumpAndSettle();

    expect(abonnements.debloques, ['emma-id']);
    expect(_tuile('Bibo'), findsOneWidget);
    expect(find.text('Suivre'), findsOneWidget);
    semantique.dispose();
  });

  testWidgets('« ⋯ » → Signaler : le motif part à l\'équipe', (tester) async {
    final retour = RetourServiceSimule();
    await _ouvrir(
      tester,
      abonnements: _FauxAbonnementService(
        estPrive: true,
        statut: StatutAbonnement.aucun,
      ),
      souvenirs: _FauxSouvenirService(const []),
      retour: retour,
    );

    await tester.tap(find.byTooltip('Plus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Signaler'));
    await tester.pumpAndSettle();
    expect(find.text('Signaler ce compte'), findsOneWidget);
    await tester.tap(find.text('Spam ou arnaque'));
    await tester.pumpAndSettle();

    expect(retour.envoyes.single.type, TypeRetour.signalement);
    expect(retour.envoyes.single.texte, contains('Compte emma (emma-id)'));
    expect(retour.envoyes.single.texte, contains('Spam ou arnaque'));
    expect(find.text('Merci, l’équipe va regarder.'), findsOneWidget);
  });
}
