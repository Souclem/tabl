import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/ecrans/feuille_choix_restaurant.dart';
import 'package:app/ecrans/feuille_publication_partagee.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ignore: depend_on_referenced_packages, implementation_imports
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart'
    show MapboxMapsFlutterPlatform;

import '../services/services_simules.dart';
import 'carte_factice.dart';

const _yamato = LieuRestaurant(
  nom: 'Yamato',
  ville: 'Liège',
  fsqPlaceId: 'fsq-yamato',
  adresse: 'Rue Pont d’Avroy 11',
  latitude: 50.6400,
  longitude: 5.5700,
);
const _comptoir = LieuRestaurant(
  nom: 'Le Comptoir',
  ville: 'Liège',
  restaurantId: 'r-comptoir',
);

/// Un autre Kabuki, et deux au même nom dans une ville.
const _kabukiBruxelles = LieuRestaurant(
  nom: 'Kabuki',
  ville: 'Bruxelles',
  fsqPlaceId: 'fsq-kabuki-bxl',
  latitude: 50.8480,
  longitude: 4.3530,
);
const _kabukiAnvers = LieuRestaurant(
  nom: 'Kabuki',
  ville: 'Anvers',
  fsqPlaceId: 'fsq-kabuki-anvers',
  latitude: 51.2190,
  longitude: 4.4030,
);
const _exkiCentre = LieuRestaurant(
  nom: 'Exki',
  ville: 'Bruxelles',
  fsqPlaceId: 'fsq-exki-1',
  latitude: 50.8460,
  longitude: 4.3520,
);
const _exkiLouise = LieuRestaurant(
  nom: 'Exki',
  ville: 'Bruxelles',
  fsqPlaceId: 'fsq-exki-2',
  latitude: 50.8300,
  longitude: 4.3590,
);

/// Lit [legende] (et [lieu]) ; repère avec la vraie logique sur les
/// fausses recherches ; retient ce qu'on enregistre et ce qu'on retire ;
/// [dejaLa] : il l'était.
class _FauxPartage extends PartageServiceSimule {
  _FauxPartage({
    this.legende,
    this.lieu,
    this.dejaLa = false,
    this.recus = const [],
  });

  final String? legende;
  final LieuTague? lieu;
  final bool dejaLa;
  List<String> recus;
  ReperageRestaurant? reperage;
  final enregistres = <(LieuRestaurant, PublicationPartagee)>[];
  final retires = <String>[];

  @override
  Future<List<String>> prendreRecus() async {
    final r = recus;
    recus = const [];
    return r;
  }

  @override
  Future<PublicationPartagee> lire(PublicationPartagee publication) async =>
      publication.avec(texte: legende, lieu: lieu);

  @override
  Future<RestaurantRepere> reperer(
    PublicationPartagee publication, {
    Coordonnees? ici,
  }) => reperage!.reperer(publication, ici: ici);

  @override
  Future<EnregistrementPartage> enregistrer(
    LieuRestaurant lieu,
    PublicationPartagee publication,
  ) async {
    enregistres.add((lieu, publication));
    return (
      restaurantId: lieu.restaurantId ?? 'r-${lieu.nom}',
      nouveau: !dejaLa,
    );
  }

  @override
  Future<void> retirer(String restaurantId) async => retires.add(restaurantId);
}

/// « Yamato » trouve Yamato, « comptoir » le Comptoir, « Kabuki » et
/// « Exki » leurs deux adresses.
class _FausseRecherche extends RechercheLieuServiceSimule {
  final cherches = <String>[];

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    cherches.add(texte);
    final t = texte.toLowerCase();
    return [
      if (t.contains('yamato')) _yamato,
      if (t.contains('comptoir')) _comptoir,
      if (t.contains('kabuki')) ...[_kabukiAnvers, _kabukiBruxelles],
      if (t.contains('exki')) ...[_exkiLouise, _exkiCentre],
    ];
  }
}

/// Situe une adresse (Liège, Yamato) ou une ville (Bruxelles).
class _FauxEndroits implements RechercheEndroitService {
  @override
  Future<List<EndroitTrouve>> chercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    final t = texte.toLowerCase();
    if (t.contains('avroy')) {
      return const [
        EndroitTrouve(
          nom: 'Rue Pont d’Avroy 11',
          zone: ZoneCarte(sud: 50.632, ouest: 5.562, nord: 50.648, est: 5.578),
        ),
      ];
    }
    if (t.contains('bruxelles')) {
      return const [
        EndroitTrouve(
          nom: 'Bruxelles',
          zone: ZoneCarte(sud: 50.79, ouest: 4.30, nord: 50.91, est: 4.44),
        ),
      ];
    }
    return const [];
  }
}

const _lienTiktok = 'https://www.tiktok.com/@bibo/video/7300000000000000000';

Future<void> _ouvrir(
  WidgetTester tester,
  _FauxPartage partage,
  _FausseRecherche recherche, {
  String lien = _lienTiktok,
}) async {
  partage.reperage = ReperageRestaurant(
    lieux: recherche,
    endroits: _FauxEndroits(),
  );
  await tester.pumpWidget(
    FournisseurServices(
      services: ServicesSimules(partage: partage, rechercheLieu: recherche),
      child: MaterialApp(
        theme: TablTheme.charte(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () =>
                    ouvrirPublicationPartagee(context, lirePartage(lien)!),
                child: const Text('Partager'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Partager'));
  await tester.pump();
  // La lecture, puis la recherche attendue un quart de seconde.
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => MapboxMapsFlutterPlatform.instance = CarteFactice());

  testWidgets('la légende dit le restaurant : on tombe dessus, il est '
      'enregistré avec le lien', (tester) async {
    final partage = _FauxPartage(
      legende: 'Le meilleur ramen 🍜\n📍 Yamato, Liège',
    );
    final recherche = _FausseRecherche();
    await _ouvrir(tester, partage, recherche);

    expect(find.text('Depuis TikTok'), findsOneWidget);
    expect(find.textContaining('Le meilleur ramen'), findsOneWidget);
    expect(recherche.cherches.first, 'Yamato');
    final (lieu, publication) = partage.enregistres.single;
    expect(lieu.nom, 'Yamato');
    expect(publication.url, _lienTiktok);
    expect(publication.plateforme, PlateformePublication.tiktok);
    expect(find.text('Voir la fiche'), findsOneWidget);
    expect(find.text('Ajouté à vos enregistrements.'), findsOneWidget);

    await tester.tap(find.text('Voir la fiche'));
    await tester.pumpAndSettle();
    expect(find.text('Depuis TikTok'), findsNothing);
  });

  testWidgets('la première piste ne trouve rien : la suivante tombe dessus, '
      'et reste dans le champ pour se reprendre', (tester) async {
    final recherche = _FausseRecherche();
    final partage = _FauxPartage(
      legende: 'Trop bon chez Inconnu Total\nmerci @le_comptoir',
    );
    await _ouvrir(tester, partage, recherche);
    expect(recherche.cherches, ['Inconnu Total', 'le comptoir']);
    expect(partage.enregistres.single.$1.nom, 'Le Comptoir');

    await tester.tap(find.text('Ce n’est pas le bon restaurant'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'le comptoir',
    );
  });

  testWidgets('déjà enregistré : on le dit, le premier lien reste', (
    tester,
  ) async {
    final partage = _FauxPartage(legende: '📍 Yamato', dejaLa: true);
    await _ouvrir(tester, partage, _FausseRecherche());
    expect(find.text('Déjà dans vos enregistrements.'), findsOneWidget);
  });

  testWidgets('rien de lisible (Snapchat…) : on cherche à la main', (
    tester,
  ) async {
    final partage = _FauxPartage();
    final recherche = _FausseRecherche();
    await _ouvrir(
      tester,
      partage,
      recherche,
      lien: 'https://www.snapchat.com/spotlight/W7_EDlXW',
    );
    expect(find.text('Depuis Snapchat'), findsOneWidget);
    expect(
      find.text('Cherchez le restaurant de la publication.'),
      findsOneWidget,
    );
    expect(recherche.cherches, isEmpty);

    await tester.enterText(find.byType(TextField), 'comptoir');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Le Comptoir'));
    await tester.pumpAndSettle();
    expect(partage.enregistres.single.$1.restaurantId, 'r-comptoir');
    expect(
      partage.enregistres.single.$2.plateforme,
      PlateformePublication.snapchat,
    );
  });

  testWidgets('rien trouvé : on le dit, et on peut chercher autrement', (
    tester,
  ) async {
    await _ouvrir(
      tester,
      _FauxPartage(legende: '📍 Inconnu du tout'),
      _FausseRecherche(),
    );
    expect(
      find.text('Aucun restaurant à ce nom. Essayez autrement.'),
      findsOneWidget,
    );
  });

  testWidgets('fermée sans choisir : rien n\'est enregistré', (tester) async {
    final partage = _FauxPartage();
    await _ouvrir(
      tester,
      partage,
      _FausseRecherche(),
      lien: 'https://www.snapchat.com/spotlight/W7_EDlXW',
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Depuis Snapchat'), findsNothing);
    expect(partage.enregistres, isEmpty);
  });

  testWidgets('un partage reçu ouvre la feuille au démarrage, une seule fois', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final partage = _FauxPartage(
      legende: '📍 Yamato',
      recus: ['Regarde ! $_lienTiktok'],
    );
    final recherche = _FausseRecherche();
    partage.reperage = ReperageRestaurant(lieux: recherche);
    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(partage: partage, rechercheLieu: recherche),
        child: const MaterialApp(
          home: EcranPrincipal(
            utilisateur: Utilisateur(
              id: 'moi',
              email: 'moi@exemple.com',
              pseudo: 'moi',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Depuis TikTok'), findsOneWidget);
    expect(partage.enregistres, hasLength(1));
    await tester.tap(find.text('Voir la fiche'));
    await tester.pumpAndSettle();

    // De retour dans l'app : rien de neuf, pas de nouvelle feuille.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Depuis TikTok'), findsNothing);
  });

  group('trouvé sans doute possible', () {
    testWidgets('le lieu tagué a une adresse : enregistré d\'office, on voit '
        'lequel', (tester) async {
      final partage = _FauxPartage(
        legende: '📍 Yamato, Liège\nLe meilleur ramen',
        lieu: const LieuTague(
          nom: 'Yamato',
          adresse: 'Rue Pont d’Avroy 11, 4000 Liège, Belgique',
          ville: 'Liège',
        ),
      );
      await _ouvrir(tester, partage, _FausseRecherche());

      expect(partage.enregistres.single.$1.nom, 'Yamato');
      expect(partage.enregistres.single.$2.url, _lienTiktok);
      expect(find.text('Voir la fiche'), findsOneWidget);
      expect(find.text('Ajouté à vos enregistrements.'), findsOneWidget);
      expect(find.text('Ce n’est pas le bon restaurant'), findsOneWidget);
      // Pas de liste à choisir.
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Carte'), findsNothing);
    });

    testWidgets('« Ce n\'est pas le bon restaurant » : retiré, on choisit', (
      tester,
    ) async {
      final partage = _FauxPartage(
        lieu: const LieuTague(
          nom: 'Yamato',
          adresse: 'Rue Pont d’Avroy 11, 4000 Liège',
          ville: 'Liège',
        ),
      );
      await _ouvrir(tester, partage, _FausseRecherche());
      await tester.tap(find.text('Ce n’est pas le bon restaurant'));
      await tester.pumpAndSettle();

      expect(partage.retires, ['r-Yamato']);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Carte'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'comptoir');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Le Comptoir'));
      await tester.pumpAndSettle();
      expect(partage.enregistres.last.$1.restaurantId, 'r-comptoir');
      expect(find.text('Ajouté à vos enregistrements.'), findsOneWidget);
    });

    testWidgets('il y était déjà : on le dit, et se reprendre ne le retire '
        'pas', (tester) async {
      final partage = _FauxPartage(
        dejaLa: true,
        lieu: const LieuTague(
          nom: 'Yamato',
          adresse: 'Rue Pont d’Avroy 11, 4000 Liège',
        ),
      );
      await _ouvrir(tester, partage, _FausseRecherche());
      expect(find.text('Déjà dans vos enregistrements.'), findsOneWidget);
      await tester.tap(find.text('Ce n’est pas le bon restaurant'));
      await tester.pumpAndSettle();
      expect(partage.retires, isEmpty);
    });

    testWidgets('une ville et un seul de ce nom : lui, d\'office', (
      tester,
    ) async {
      final partage = _FauxPartage(
        legende: 'Restaurant Kabuki dans le centre de Bruxelles. #sushis',
      );
      await _ouvrir(tester, partage, _FausseRecherche());
      expect(partage.enregistres.single.$1.fsqPlaceId, 'fsq-kabuki-bxl');
      expect(find.text('Voir la fiche'), findsOneWidget);
    });
  });

  testWidgets('deux de ce nom dans la ville : le plus près du centre, '
      'd\'office ; l\'autre si ce n\'est pas lui', (tester) async {
    final partage = _FauxPartage(legende: '📍 Exki, Bruxelles');
    await _ouvrir(tester, partage, _FausseRecherche());
    // L'Exki du centre (50.846) plutôt que celui de Louise (50.830).
    expect(partage.enregistres.single.$1.fsqPlaceId, 'fsq-exki-1');

    await tester.tap(find.text('Ce n’est pas le bon restaurant'));
    await tester.pumpAndSettle();
    expect(partage.retires, hasLength(1));
    // Le mauvais en dernier.
    await tester.tap(find.byType(TablLigneSuggestionLieu).first);
    await tester.pumpAndSettle();
    expect(partage.enregistres.last.$1.fsqPlaceId, 'fsq-exki-2');
  });

  testWidgets('la carte, comme à la création : sur la ville, ses quartiers', (
    tester,
  ) async {
    final partage = _FauxPartage(legende: '📍 Exki, Bruxelles');
    await _ouvrir(tester, partage, _FausseRecherche());
    await tester.tap(find.text('Ce n’est pas le bon restaurant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carte'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(CarteChoixRestaurant), findsOneWidget);
    final carte = tester.widget<TablCarteMapbox>(find.byType(TablCarteMapbox));
    expect(carte.latitudeInitiale, closeTo(50.85, 0.001));
    expect(carte.zoomInitial, 14);
    await tester.tap(find.text('Liste'));
    await tester.pumpAndSettle();
    expect(find.byType(TablLigneSuggestionLieu), findsNWidgets(2));
  });

  testWidgets('un nom seul : le premier de la recherche, et l\'autre Kabuki '
      'si ce n\'est pas lui', (tester) async {
    final partage = _FauxPartage(legende: 'Restaurant Kabuki, trop bon');
    await _ouvrir(tester, partage, _FausseRecherche());
    expect(partage.enregistres.single.$1.fsqPlaceId, 'fsq-kabuki-anvers');
    await tester.tap(find.text('Ce n’est pas le bon restaurant'));
    await tester.pumpAndSettle();
    expect(find.byType(TablLigneSuggestionLieu), findsNWidgets(2));
  });

  testWidgets('l\'adresse est connue et rien n\'y est : on choisit, sans '
      'rien enregistrer', (tester) async {
    final partage = _FauxPartage(
      lieu: const LieuTague(
        nom: 'Le Comptoir',
        adresse: 'Rue Pont d’Avroy 11, 4000 Liège',
        ville: 'Liège',
      ),
    );
    await _ouvrir(tester, partage, _FausseRecherche());
    expect(partage.enregistres, isEmpty);
    expect(find.byType(TablLigneSuggestionLieu), findsOneWidget);
    expect(find.text('Carte'), findsOneWidget);
  });
}
