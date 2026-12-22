// De bout en bout : une publication TikTok partagée vers Tabl (2026-12-07).
//
// Le test réinstalle l'app (le groupe d'apps repart vide) : pendant qu'il
// attend, on range le lien là où l'extension de partage (ios/Partage/) le
// range, par le simulateur lui-même :
//
//   until C=$(xcrun simctl get_app_container <simulateur> be.tabl.app \
//       group.be.tabl.app 2>/dev/null); do sleep 1; done
//   xcrun simctl spawn <simulateur> defaults write \
//     "$C/Library/Preferences/group.be.tabl.app" partages_en_attente \
//     -array "Regarde https://www.tiktok.com/@carlo.de.pascale/video/7411803559487917344"
//
//   flutter test integration_test/partage_visuel_test.dart -d <simulateur> \
//     --dart-define-from-file=.env
//
// Le vrai canal natif (`PartagesTabl`) le rend une fois, la vraie page
// TikTok est lue sur internet (son lieu tagué : Les Brigittines, avec son
// adresse), l'adresse est située par le vrai géocodage de Mapbox, et le
// restaurant, sans doute possible, est enregistré d'office. La recherche
// et l'enregistrement sont simulés : rien n'est lu ni écrit dans la vraie
// base.
//
// Chaque « CAPTURE:nom » du journal : une capture d'écran du simulateur.
import 'package:app/config_mapbox.dart';
import 'package:app/ecrans/feuille_publication_partagee.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/theme/tabl_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test/services/services_simules.dart';

const _brigittines = LieuRestaurant(
  nom: 'Les Brigittines',
  ville: 'Bruxelles',
  fsqPlaceId: 'fsq-brigittines',
  adresse: 'Place de la Chapelle 5',
  latitude: 50.8419,
  longitude: 4.3496,
);

/// Le vrai canal et la vraie lecture ; l'enregistrement, retenu ici.
class _PartageReel extends PartageServiceSimule {
  _PartageReel(this._reel, this._reperage);

  final PartageService _reel;
  final ReperageRestaurant _reperage;
  final enregistres = <(LieuRestaurant, PublicationPartagee)>[];

  @override
  Future<List<String>> prendreRecus() => _reel.prendreRecus();

  @override
  Future<PublicationPartagee> lire(PublicationPartagee publication) =>
      _reel.lire(publication);

  @override
  Future<RestaurantRepere> reperer(
    PublicationPartagee publication, {
    Coordonnees? ici,
  }) => _reperage.reperer(publication, ici: ici);

  @override
  Future<EnregistrementPartage> enregistrer(
    LieuRestaurant lieu,
    PublicationPartagee publication,
  ) async {
    enregistres.add((lieu, publication));
    return (restaurantId: 'r-brigittines', nouveau: true);
  }
}

class _Recherche extends RechercheLieuServiceSimule {
  final cherches = <String>[];

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async {
    cherches.add(texte);
    return texte.toLowerCase().contains('brigittines')
        ? const [_brigittines]
        : const [];
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('un TikTok partagé : reçu, lu, trouvé, enregistré', (
    tester,
  ) async {
    final recherche = _Recherche();
    final reperage = ReperageRestaurant(
      lieux: recherche,
      endroits: RechercheEndroitMapbox(ConfigMapbox.token),
    );
    // Jamais appelé ici : le client ne sert qu'à enregistrer.
    final client = SupabaseClient('https://exemple.invalid', 'x');
    final partage = _PartageReel(
      PartageServiceSupabase(
        client,
        reperage: reperage,
        restaurants: annuaireRestaurants(client, SourceAnnuaire.foursquare),
      ),
      reperage,
    );

    var recus = <String>[];
    for (var i = 0; i < 120 && recus.isEmpty; i++) {
      recus = await partage.prendreRecus();
      if (recus.isEmpty) await Future<void>.delayed(const Duration(seconds: 1));
    }
    expect(recus, hasLength(1), reason: 'le lien rangé pendant le test');
    expect(recus.single, contains('7411803559487917344'));
    expect(await partage.prendreRecus(), isEmpty, reason: 'pris une fois');

    await tester.pumpWidget(
      FournisseurServices(
        services: ServicesSimules(partage: partage, rechercheLieu: recherche),
        child: MaterialApp(
          theme: TablTheme.charte(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => ouvrirPublicationPartagee(
                    context,
                    lirePartage(recus.single)!,
                  ),
                  child: const Text('Ouvrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pump();
    // La page TikTok et le géocodage, sur internet.
    for (var i = 0; i < 60 && partage.enregistres.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.pumpAndSettle();
    expect(find.text('Depuis TikTok'), findsOneWidget);
    expect(recherche.cherches.first, 'Les Brigittines');
    // Sans rien toucher : situé à son adresse, trouvé, enregistré.
    final (lieu, publication) = partage.enregistres.single;
    expect(lieu.nom, 'Les Brigittines');
    expect(publication.plateforme, PlateformePublication.tiktok);
    expect(publication.url, contains('7411803559487917344'));
    expect(publication.lieu?.adresse, contains('1000'));
    expect(find.text('Ajouté à vos enregistrements.'), findsOneWidget);
    expect(find.text('Voir la fiche'), findsOneWidget);
    expect(find.text('Ce n’est pas le bon restaurant'), findsOneWidget);
    debugPrint('CAPTURE:partage-trouve-d-office');
    await tester.pump(const Duration(seconds: 2));
  });
}
