import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/ecrans/ecran_camera.dart';
import 'package:app/ecrans/ecran_finalisation.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

const _comptoir = LieuRestaurant(
  fsqPlaceId: 'fsq-comptoir',
  nom: 'Le Comptoir',
  ville: 'Liège',
  latitude: 50.6327,
  longitude: 5.5799,
);

class _FauxSouvenirService implements SouvenirService {
  @override
  Future<void> retirerMonNomDuLieu(String restaurantId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FauxAbonnementService implements AbonnementService {
  @override
  ProfilVisite? profilDejaVu(String id) => null;

  @override
  Future<bool> monProfilEstPrive() async => false;
  @override
  Future<Set<String>> mesAbonnesIds() async => {};
  @override
  Future<List<ProfilPublic>> mesRelations() async => const [
    ProfilPublic(id: 'u1', pseudo: 'lea', statut: StatutAbonnement.abonne),
    ProfilPublic(id: 'u2', pseudo: 'marc', statut: StatutAbonnement.abonne),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FausseRechercheLieu implements RechercheLieuService {
  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async => [_comptoir];
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _PositionFixe implements PositionService {
  @override
  Future<Coordonnees?> positionActuelle() async =>
      (latitude: 50.63, longitude: 5.57);
}

class _FauxEnvois implements EnvoiPublications {
  _FauxEnvois(this.brouillons);
  @override
  final BrouillonsLocaux brouillons;
  @override
  Future<ResultatEnvoi> envoyer(
    String brouillonId, {
    void Function(int envoyees, int total)? surProgression,
  }) async {
    await Future<void>.delayed(const Duration(seconds: 6));
    return const ResultatEnvoi(StatutEnvoi.publie);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<Uint8List> _image(int i) async {
  const fonds = [0xFFC8553D, 0xFF588157, 0xFFE9B44C, 0xFF3D5A80, 0xFF8E5572];
  final enregistreur = ui.PictureRecorder();
  final toile = ui.Canvas(enregistreur);
  toile.drawRect(
    const Rect.fromLTWH(0, 0, 900, 1200),
    Paint()..color = Color(fonds[i % fonds.length]),
  );
  toile.drawCircle(
    const Offset(450, 600),
    300,
    Paint()..color = const Color(0xFFF5EFE6),
  );
  toile.drawCircle(
    const Offset(450, 600),
    190,
    Paint()..color = Color(fonds[(i + 2) % fonds.length]),
  );
  final image = await enregistreur.endRecording().toImage(900, 1200);
  final octets = await image.toByteData(format: ui.ImageByteFormat.png);
  return octets!.buffer.asUint8List();
}

/// Une caméra dont le viseur montre une vraie photo de table (servie par
/// le Mac sur le port 8799, sinon une image dessinée) : l'écran se juge
/// sur une image, pas sur du noir. Trois objectifs, comme un iPhone ; en
/// selfie, une autre image (claire : les boutons sans fond doivent s'y
/// lire aussi).
class _CameraSurPhoto extends FausseCamera {
  _CameraSurPhoto({
    required this.viseur,
    required this.viseurSelfie,
    super.octetsPhoto,
    super.maintenant,
  }) : super(
         objectifsDisponibles: const {
           ObjectifCamera.principal,
           ObjectifCamera.grandAngle,
           ObjectifCamera.selfie,
         },
       );

  final Uint8List viseur;
  final Uint8List viseurSelfie;

  @override
  Widget apercu() => Image.memory(
    objectif == ObjectifCamera.selfie ? viseurSelfie : viseur,
    fit: BoxFit.cover,
  );
}

Future<Uint8List?> _photoDuMac(String nom) async {
  try {
    final client = HttpClient();
    final reponse = await (await client.getUrl(
      Uri.parse('http://localhost:8799/$nom'),
    )).close();
    final octets = await reponse.fold<List<int>>([], (a, b) => a..addAll(b));
    client.close();
    return reponse.statusCode == 200 ? Uint8List.fromList(octets) : null;
  } catch (_) {
    return null;
  }
}

Future<void> _pause(WidgetTester t, String nom) async {
  await t.pump(const Duration(milliseconds: 500));
  debugPrint('CAPTURE:$nom');
  await Future<void>.delayed(const Duration(seconds: 2));
}

Future<void> _attendre(WidgetTester t, {int tours = 20}) async {
  for (var i = 0; i < tours; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('création sur un seul écran : import, éventail, loupe, cloche', (
    tester,
  ) async {
    final racine = Directory.systemTemp.createTempSync('creation_import');
    final maintenant = DateTime.now();
    final brouillons = BrouillonsLocaux(racine, maintenant: () => maintenant);
    final envois = _FauxEnvois(brouillons);
    final photos = <Uint8List>[];
    Uint8List? viseur;
    Uint8List? viseurSelfie;
    await tester.runAsync(() async {
      for (var i = 0; i < 4; i++) {
        photos.add(await _photoDuMac('p0${i + 2}.jpg') ?? await _image(i));
      }
      viseur = await _photoDuMac('p01.jpg') ?? await _image(5);
      viseurSelfie = await _photoDuMac('selfie.jpg') ?? await _image(2);
    });
    final camera = _CameraSurPhoto(
      viseur: viseur!,
      viseurSelfie: viseurSelfie!,
      octetsPhoto: _png,
      maintenant: () => maintenant,
    );

    final cle = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: cle,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => EcranFinalisation(
                      souvenirService: _FauxSouvenirService(),
                      abonnementService: _FauxAbonnementService(),
                      brouillons: brouillons,
                      envois: envois,
                      rechercheLieuService: _FausseRechercheLieu(),
                      positionService: _PositionFixe(),
                      maintenant: () => maintenant,
                      camera: (pieces, brouillons, brouillon, surBrouillon) =>
                          EcranCamera(
                            camera: camera,
                            brouillons: brouillons,
                            brouillon: brouillon,
                            pieces: pieces,
                            surBrouillon: surBrouillon,
                            positionService: _PositionFixe(),
                            maintenant: () => maintenant,
                            choisirPhotos: (_) async => photos,
                          ),
                    ),
                  ),
                ),
                child: const Text('Fil'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Fil'));
    await _attendre(tester, tours: 40);
    await _pause(tester, 'creation_1_camera');

    // Le grand angle, puis le selfie (ni sélecteur ni flash), puis retour.
    await tester.tap(find.text('0,5'));
    await _attendre(tester, tours: 20);
    expect(camera.objectif, ObjectifCamera.grandAngle);
    await _pause(tester, 'creation_1b_grand_angle');
    await tester.tap(find.byTooltip('Retourner la caméra'));
    await _attendre(tester, tours: 20);
    expect(camera.objectif, ObjectifCamera.selfie);
    expect(find.text('0,5'), findsNothing);
    await _pause(tester, 'creation_1c_selfie');
    await tester.tap(find.byTooltip('Retourner la caméra'));
    await _attendre(tester, tours: 20);
    expect(camera.objectif, ObjectifCamera.principal);

    await tester.tap(find.byTooltip('Vos photos'));
    await _attendre(tester, tours: 80);
    await _pause(tester, 'creation_2_pile');

    await tester.tap(find.byType(PilePhotosCamera));
    await _attendre(tester, tours: 30);
    await _pause(tester, 'creation_3_eventail');

    await tester.tapAt(const Offset(20, 120));
    await _attendre(tester, tours: 20);

    // Le doigt posé sur les emojis, puis glissé : celui dessous grossit et
    // dit son nom ; relâcher le choisit.
    final depart = tester.getCenter(find.text('😕'));
    final arrivee = tester.getCenter(find.text('🤩'));
    final doigt = await tester.startGesture(depart);
    await _attendre(tester, tours: 4);
    for (var pas = 1; pas <= 8; pas++) {
      await doigt.moveTo(Offset.lerp(depart, arrivee, pas / 8)!);
      await _attendre(tester, tours: 1);
    }
    await _attendre(tester, tours: 6);
    await _pause(tester, 'creation_4_loupe');
    await doigt.up();
    await _attendre(tester, tours: 10);
    await _pause(tester, 'creation_4b_choisi');

    await tester.tap(find.text('Ajouter un mot').first);
    await _attendre(tester, tours: 20);
    await tester.enterText(find.byType(TextField), 'Le meilleur risotto');
    await _attendre(tester, tours: 10);
    await _pause(tester, 'creation_5_mot');
    await tester.tapAt(const Offset(200, 60));
    await _attendre(tester, tours: 20);

    await tester.tap(find.text('Ce qui ressort'));
    await _attendre(tester, tours: 20);
    await tester.tap(find.byKey(const ValueKey('etoile-ambiance-4')));
    await _attendre(tester, tours: 10);
    await _pause(tester, 'creation_6_ce_qui_ressort');
    await tester.tapAt(const Offset(200, 60));
    await _attendre(tester, tours: 20);

    await tester.tap(find.text('Avec qui'));
    await _attendre(tester, tours: 20);
    await tester.tap(find.text('lea'));
    await _attendre(tester, tours: 10);
    await _pause(tester, 'creation_7_avec_qui');
    await tester.tap(find.text('OK'));
    await _attendre(tester, tours: 20);

    await tester.tap(find.byType(TablBoutonAudience));
    await _attendre(tester, tours: 20);
    await _pause(tester, 'creation_8_audience');
    await tester.tap(find.text('Enregistrer'));
    await _attendre(tester, tours: 20);

    await tester.tap(find.text('Publier'));
    await _attendre(tester, tours: 10);
    await _pause(tester, 'creation_9_cloche');
  });
}
