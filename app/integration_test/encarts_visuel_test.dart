// Vérification visuelle des encarts du Fil sur le simulateur : un Fil de
// quinze moments où chaque statistique a de quoi dire (deux au plus
// s'affichent, différentes chaque jour), chacune capturée quand elle
// arrive ; puis les cinq formes de la maquette, seules.
//
//   (cd <dossier des photos> && python3 -m http.server 8799)
//   flutter test integration_test/encarts_visuel_test.dart -d <simulateur>
//
//     --dart-define=DOSSIER_CAPTURES=<dossier du Mac>
//
// Chaque « CAPTURE:chemin » est une image PNG écrite par l'app elle-même :
// la demande de position du système, qui s'ouvre par-dessus au premier
// lancement, n'y figure pas. Jamais sur le simulateur où l'on se sert de
// l'app : le test la réinstalle, sa session et ses brouillons partent.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/ecrans/ecran_principal.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/services/services_simules.dart';

const _serveur = 'http://127.0.0.1:8799';

/// Où écrire les captures : un dossier du Mac (le simulateur y a accès),
/// sinon le dossier temporaire de l'app, effacé avec elle.
const _dossierDemande = String.fromEnvironment('DOSSIER_CAPTURES');
String get _dossier =>
    _dossierDemande.isEmpty ? Directory.systemTemp.path : _dossierDemande;

class _FauxAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Fil extends SouvenirServiceSimule {
  const _Fil();

  @override
  Future<List<SouvenirFeed>> feed() async {
    final maintenant = DateTime.now();
    const photos = ['p01', 'p02', 'selfie'];
    // (qui, où, dans quelle ville, il y a combien de jours, combientième
    // fois)
    const repas = [
      ('Léa', 'Kumo', 'Liège', 1, 1),
      ('Victor', 'Bistrot Nord', 'Gand', 1, 1),
      ('Tom', 'Le Comptoir', 'Liège', 2, 1),
      ('Léa', 'Bibo', 'Liège', 2, 1),
      ('Julie', 'Racines', 'Liège', 3, 2),
      ('Hugo', 'Forno Rosso', 'Liège', 3, 1),
      ('Léa', 'Le Comptoir', 'Liège', 4, 1),
      ('Inès', 'Le Comptoir', 'Liège', 6, 1),
      ('Tom', 'Osteria Bella', 'Liège', 9, 1),
      ('Hugo', 'Bouchéry', 'Liège', 12, 1),
      ('Inès', 'Lobito de Mar', 'Liège', 15, 1),
      ('Tom', 'Le Coupe Gorge', 'Liège', 18, 1),
      ('Hugo', 'Café Lomi', 'Liège', 21, 1),
      ('Inès', 'Mokka', 'Liège', 24, 1),
      ('Hugo', 'Arlecchino', 'Liège', 28, 1),
    ];
    return [
      for (final (i, (qui, ou, ville, jours, rang)) in repas.indexed)
        SouvenirFeed(
          id: 'm$i',
          auteurId: '$qui-id',
          auteurPseudo: qui,
          auteurPhotoUrl: '$_serveur/selfie.jpg',
          photoUrl: '$_serveur/${photos[i % photos.length]}.jpg',
          legende: 'Une belle table.',
          restaurantNom: ou,
          ville: ville,
          categories: const ['Restaurant'],
          restaurantId: 'r-$ou',
          moment: 'soir',
          dateVisite: maintenant.subtract(Duration(days: jours)),
          emotion: Emotion.coupDeCoeur,
          rangVisite: rang,
          nombreReactions: 0,
          nombreCommentaires: 0,
        ),
    ];
  }

  /// Victor a déjà mangé à Liège et à Paris ; moi, nulle part.
  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async => [
    if (auteurId == 'Victor-id') ...[
      VisiteProfil(
        nom: 'Bistrot Nord',
        ville: 'Gand',
        dateVisite: DateTime.now().subtract(const Duration(days: 1)),
      ),
      for (final (i, ville) in [
        'Liège',
        'Paris',
        'Namur',
        'Bruxelles',
        'Lyon',
        'Maastricht',
      ].indexed)
        VisiteProfil(
          nom: 'Ailleurs $i',
          ville: ville,
          dateVisite: DateTime(2026, 3 + i),
        ),
    ],
  ];
}

/// Écrit l'écran en PNG, puis « CAPTURE:chemin ».
Future<void> _capturer(WidgetTester tester, GlobalKey cle, String nom) async {
  final limite =
      cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final chemin = await tester.runAsync(() async {
    final image = await limite.toImage(pixelRatio: 3);
    final octets = await image.toByteData(format: ui.ImageByteFormat.png);
    final fichier = File('$_dossier/$nom.png');
    await fichier.writeAsBytes(octets!.buffer.asUint8List());
    return fichier.path;
  });
  debugPrint('CAPTURE:$chemin');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('les encarts du Fil', (tester) async {
    final cle = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: cle,
        child: FournisseurServices(
          services: ServicesSimules(
            auth: _FauxAuthService(),
            souvenirs: const _Fil(),
          ),
          child: MaterialApp(
            theme: TablTheme.charte(),
            debugShowCheckedModeBanner: false,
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
      ),
    );
    await tester.pumpAndSettle();

    final liste = find.byType(Scrollable).first;
    final formes = {
      'podium': find.byType(TablEncartPodium),
      'ville': find.byType(TablEncartVille),
      'liste': find.byType(TablEncartListe),
      'chiffre': find.byType(TablEncartChiffre),
      'astuce': find.byType(TablEncartAstuce),
    };
    // Deux statistiques au plus par Fil, différentes chaque jour : on
    // capture celles qui sont là.
    for (final MapEntry(key: nom, value: cible) in formes.entries) {
      try {
        await tester.scrollUntilVisible(
          cible,
          300,
          scrollable: liste,
          maxScrolls: 60,
        );
      } catch (_) {
        debugPrint('PAS DANS CE FIL : $nom');
        await tester.drag(liste, const Offset(0, 20000));
        await tester.pumpAndSettle();
        continue;
      }
      unawaited(
        Scrollable.ensureVisible(tester.element(cible), alignment: 0.3),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
      await tester.pumpAndSettle();
      await _capturer(tester, cle, 'fil_$nom');
      // Retour en haut pour la suivante.
      await tester.drag(liste, const Offset(0, 20000));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('les cinq formes', (tester) async {
    final cle = GlobalKey();
    const photo = '$_serveur/p01.jpg';
    const visage = '$_serveur/selfie.jpg';
    await tester.pumpWidget(
      RepaintBoundary(
        key: cle,
        child: MaterialApp(
          theme: TablTheme.charte(),
          debugShowCheckedModeBanner: false,
          home: Builder(
            builder: (context) => Scaffold(
              backgroundColor: TablCouleurs.of(context).fond,
              body: ListView(
                padding: const EdgeInsets.only(top: 60),
                children: [
                  TablEncartPodium(
                    etiquette: 'Top 3 du Fil',
                    coin: 'Décembre',
                    titre: 'Où sont allés ceux que vous suivez ce mois-ci',
                    marches: const [
                      MarchePodium(nom: 'Le Pot d’Or', detail: '4 personnes'),
                      MarchePodium(nom: 'Kumo', detail: '3 personnes'),
                      MarchePodium(nom: 'Racines', detail: '2 personnes'),
                    ],
                    onFermer: () {},
                  ),
                  TablEncartVille(
                    pseudo: 'Victor',
                    photoPersonne: visage,
                    etiquette: 'Nouvelle ville · Victor',
                    coin: 'N°7',
                    numero: '7',
                    ville: 'Gand',
                    legende: '7ᵉ ville sur la carte de Victor',
                    photoLieu: photo,
                    nomLieu: 'Bistrot Nord',
                    detailLieu: 'Sa première adresse à Gand · 😍',
                    libelleAction: 'Voir',
                    onAction: () {},
                    onFermer: () {},
                  ),
                  TablEncartListe(
                    etiquette: 'À tester',
                    coin: '2 avis min.',
                    titre: 'Adoré par ceux que vous suivez.',
                    titreAccent: 'Jamais par vous.',
                    texte:
                        'Au moins deux personnes que vous suivez l’ont '
                        'adoré. Vous n’y êtes jamais allé.',
                    lignes: [
                      for (final (nom, n, e, ok) in const [
                        ('Racines', 3, '🤩', false),
                        ('Le Pot d’Or', 3, '😍', true),
                        ('Toshi', 2, '😍', false),
                      ])
                        LigneEncartListe(
                          photoUrl: photo,
                          nom: nom,
                          detail: '$n avis',
                          emoji: e,
                          enregistre: ok,
                          onEnregistrer: () {},
                        ),
                    ],
                    onFermer: () {},
                  ),
                  TablEncartChiffre(
                    pseudo: 'Julie',
                    photoPersonne: visage,
                    etiquette: 'Julie y retourne',
                    coin: 'déc.',
                    chiffre: '2',
                    exposant: 'e',
                    mots: 'fois chez\nKumo',
                    photo: photo,
                    texte: 'Hier · 😍 J’adore',
                    libelleAction: 'Voir',
                    onAction: () {},
                    onFermer: () {},
                  ),
                  TablEncartAstuce(
                    etiquette: 'Astuce',
                    emoji: '✨',
                    titre: 'Vos adresses, dans le ciel',
                    texte:
                        'Dans Explorer, la Constellation fait une étoile de '
                        'chaque restaurant où vous êtes allé.',
                    libelleAction: 'Voir ma Constellation',
                    onAction: () {},
                    onFermer: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
    await tester.pumpAndSettle();
    final liste = find.byType(Scrollable).first;
    for (var i = 0; i < 4; i++) {
      await _capturer(tester, cle, 'formes_${i + 1}');
      await tester.drag(liste, const Offset(0, -700));
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future.delayed(const Duration(seconds: 1)));
      await tester.pumpAndSettle();
    }
  });
}
