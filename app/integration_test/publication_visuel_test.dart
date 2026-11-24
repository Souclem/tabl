// Vérification visuelle d'une publication du Feed sur le simulateur : un
// moment simple, puis le pire cas (10 photos, 10 personnes, 5 impressions,
// beaucoup de j'aime et de commentaires), dans la même bulle blanche.
// Aucun service : le composant est pur.
//
//   (cd <dossier des photos> && python3 -m http.server 8799)
//   flutter test integration_test/publication_visuel_test.dart \
//     -d <simulateur> --dart-define-from-file=.env \
//     --dart-define=DOSSIER_CAPTURES=<dossier du Mac>
//
// Les photos viennent de http://127.0.0.1:8799/ (p01.jpg…, v01.jpg… pour les
// visages) ; chaque « CAPTURE:chemin » du journal donne une image PNG de
// l'écran, écrite par l'app elle-même.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _serveur = 'http://127.0.0.1:8799';

/// Où écrire les captures : un dossier du Mac (le simulateur y a accès),
/// sinon le dossier temporaire de l'app, effacé avec elle.
const _dossierDemande = String.fromEnvironment('DOSSIER_CAPTURES');
String get _dossier =>
    _dossierDemande.isEmpty ? Directory.systemTemp.path : _dossierDemande;
String _photo(int n) => '$_serveur/p${n.toString().padLeft(2, '0')}.jpg';
String _visage(int n) => '$_serveur/v${n.toString().padLeft(2, '0')}.jpg';

const _noms = [
  'Camille',
  'Sarah',
  'Arthur',
  'Hugo',
  'Inès',
  'Maxime',
  'Nathan',
  'Théo',
  'Emma',
  'Chloé',
];

void _rien() {}

TablPublication _simple() => TablPublication(
  contexte: ContextePublication.feed,
  auteurPseudo: 'Inès',
  auteurPhotoUrl: _visage(6),
  dateLisible: '12 novembre',
  photoUrl: _photo(7),
  restaurantNom: 'Le Comptoir',
  ville: 'Liège',
  emojiEmotion: '🙂',
  jaiReagi: false,
  libelleReactions: 'Hugo, Sarah et 1 autre ont aimé',
  bullesReactions: [
    BullePersonne(pseudo: 'Hugo', photoUrl: _visage(5)),
    BullePersonne(pseudo: 'Sarah', photoUrl: _visage(3)),
  ],
  onReagir: _rien,
  onCommenter: _rien,
  onOuvrirLieu: _rien,
  onEnregistrer: _rien,
);

TablPublication _pireCas() => TablPublication(
  contexte: ContextePublication.feed,
  auteurPseudo: 'Léa',
  auteurPhotoUrl: _visage(1),
  dateLisible: '21 novembre',
  photoUrl: _photo(1),
  autresPhotosUrls: [
    for (final n in [12, 11, 10, 9, 8, 2, 6, 5]) _photo(n),
  ],
  restaurantNom: 'Osteria Fratelli',
  ville: 'Liège',
  emojiEmotion: '🤩',
  legende:
      '« Les tagliatelle valaient le détour à elles seules. On a '
      'fini par la crostata, encore tiède, et on est restés jusqu’à la '
      'fermeture. »',
  impressions: const [
    'La cuisine · Exceptionnelle',
    'Service · Exceptionnel',
    'Ambiance · Très bien',
    'Lieu · Très bien',
    'Qualité-prix · Correct',
  ],
  presents: [
    for (var i = 0; i < _noms.length; i++)
      BullePersonne(pseudo: _noms[i], photoUrl: _visage(i + 2)),
  ],
  libellePresents: 'avec Camille, Sarah et 8 autres',
  jaiReagi: true,
  libelleReactions: 'Vous et 47 autres avez aimé',
  bullesReactions: [
    BullePersonne(pseudo: 'Hugo', photoUrl: _visage(5)),
    BullePersonne(pseudo: 'Sarah', photoUrl: _visage(3)),
    BullePersonne(pseudo: 'Camille', photoUrl: _visage(2)),
  ],
  libelleCommentaires: 'Voir les 23 commentaires',
  enregistre: true,
  onReagir: _rien,
  onCommenter: _rien,
  onOuvrirLieu: _rien,
  onEnregistrer: _rien,
);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('publication : simple puis pire cas', (tester) async {
    final cle = GlobalKey();
    final defilement = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        theme: TablTheme.charte(),
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: cle,
          child: Scaffold(
            body: Builder(
              builder: (context) => ListView(
                controller: defilement,
                padding: const EdgeInsets.only(top: 70, bottom: 120),
                children: [_simple(), _pireCas()],
              ),
            ),
          ),
        ),
      ),
    );

    Future<void> capturer(String nom) async {
      // Laisse arriver les photos et les polices.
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

    await capturer('publication_haut');
    defilement.jumpTo(560);
    await capturer('publication_pire_cas');
    defilement.jumpTo(defilement.position.maxScrollExtent);
    await capturer('publication_fin');
    expect(binding, isNotNull);
  });
}
