// Vérification visuelle de la recette sur le simulateur : la pastille
// « Recette » sur la photo d'une publication, la feuille qui la montre, et
// la feuille « La recette » de la création. Aucun service : les composants
// sont purs.
//
//   (cd <dossier des photos> && python3 -m http.server 8799)
//   flutter test integration_test/recette_visuel_test.dart \
//     -d <simulateur> --dart-define-from-file=.env \
//     --dart-define=DOSSIER_CAPTURES=<dossier du Mac>
//
// Les photos viennent de http://127.0.0.1:8799/ (p01.jpg…, v01.jpg… pour les
// visages) ; chaque « CAPTURE:chemin » du journal donne une image PNG.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _serveur = 'http://127.0.0.1:8799';
const _dossierDemande = String.fromEnvironment('DOSSIER_CAPTURES');
String get _dossier =>
    _dossierDemande.isEmpty ? Directory.systemTemp.path : _dossierDemande;

const _texte =
    'Pour 4 : 400 g de spaghetti, 6 tomates bien mûres, 2 gousses d’ail, '
    'du basilic, de l’huile d’olive.\n\n'
    '1. Faire revenir l’ail dans l’huile, sans le colorer.\n'
    '2. Ajouter les tomates coupées, saler, laisser compoter 20 minutes.\n'
    '3. Cuire les pâtes al dente, les mélanger à la sauce, finir au '
    'basilic.';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('recette : pastille, feuille du Feed, feuille de création', (
    tester,
  ) async {
    final cle = GlobalKey();
    final contexteFeed = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        debugShowCheckedModeBanner: false,
        // Au-dessus du Navigator : la feuille ouverte est dans la capture.
        builder: (context, enfant) => RepaintBoundary(key: cle, child: enfant),
        home: Builder(
          builder: (context) => Scaffold(
            key: contexteFeed,
            body: ListView(
              padding: const EdgeInsets.only(top: 70, bottom: 120),
              children: [
                TablPublication(
                  contexte: ContextePublication.feed,
                  auteurPseudo: 'Léa',
                  auteurPhotoUrl: '$_serveur/v03.jpg',
                  dateLisible: 'Hier',
                  photoUrl: '$_serveur/p04.jpg',
                  autresPhotosUrls: const ['$_serveur/p05.jpg'],
                  restaurantNom: 'Chez Léa',
                  lieuPrive: true,
                  emojiEmotion: '😍',
                  legende: '« Les pâtes de ma grand-mère »',
                  choixReactions: const ['😋', '😍', '🔥'],
                  reactionParDefaut: '😍',
                  emojisReactions: const ['😍'],
                  compteReactions: '1',
                  onReagir: (_) {},
                  onCommenter: () {},
                  onOuvrirLieu: () {},
                  onEnregistrer: () {},
                  onVoirRecette: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Future<void> capturer(String nom) async {
      await tester.runAsync(() => Future.delayed(const Duration(seconds: 3)));
      await tester.pumpAndSettle();
      final limite =
          cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final chemin = await tester.runAsync(() async {
        final image = await limite.toImage(pixelRatio: 2);
        final octets = await image.toByteData(format: ui.ImageByteFormat.png);
        final fichier = File('$_dossier/$nom.png');
        await fichier.writeAsBytes(octets!.buffer.asUint8List());
        return fichier.path;
      });
      debugPrint('CAPTURE:$chemin');
    }

    await capturer('recette_pastille');

    TablRecette.ouvrir(
      contexteFeed.currentContext!,
      lieu: 'Chez Léa',
      photosUrls: ['$_serveur/p06.jpg', '$_serveur/p08.jpg'],
      texte: _texte,
    );
    await capturer('recette_feuille_feed');
    Navigator.of(contexteFeed.currentContext!).pop();
    await tester.pumpAndSettle();

    // La création : la feuille sombre, posée sur la photo du moment.
    final controleur = TextEditingController(text: _texte);
    Future<void> creation({List<ImageProvider> photos = const []}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TablTheme.charte(),
          debugShowCheckedModeBanner: false,
          // Au-dessus du Navigator : la visionneuse est dans la capture.
          builder: (context, enfant) =>
              RepaintBoundary(key: cle, child: enfant),
          home: Builder(
            builder: (_) => TablNuit(
              ecranEntier: true,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TablImageReseau('$_serveur/p04.jpg', fit: BoxFit.cover),
                  const ColoredBox(color: TablSurPhoto.voileFeuille),
                  Align(
                    alignment: Alignment.bottomCenter,
                    // Comme dans la feuille modale qui la porte dans l'app.
                    child: Material(
                      type: MaterialType.transparency,
                      child: TablFeuilleRecette(
                        controleur: controleur,
                        longueurMax: 4000,
                        photos: photos,
                        photosMax: 6,
                        onChanged: (_) {},
                        onPrendrePhoto: () {},
                        onChoisirPhoto: () {},
                        onRetirerPhoto: (_) {},
                        onValider: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    await creation();
    await capturer('recette_creation_vide');
    await creation(
      photos: [
        ImageEnCache('$_serveur/p06.jpg'),
        ImageEnCache('$_serveur/p08.jpg'),
      ],
    );
    await capturer('recette_creation_photo');

    // Une photo touchée : en grand, agrandie d'un double toucher.
    await tester.tap(find.bySemanticsLabel('Photo 1 de la recette, en grand'));
    await tester.pumpAndSettle();
    await capturer('recette_visionneuse');
    final centre = tester.getCenter(find.byType(InteractiveViewer).first);
    await tester.tapAt(centre);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(centre);
    await tester.pumpAndSettle();
    await capturer('recette_visionneuse_zoom');
    expect(binding, isNotNull);
  });
}
