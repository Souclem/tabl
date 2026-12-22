import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:app/ecrans/ecran_camera.dart';
import 'package:app/ecrans/ecran_cloche.dart';
import 'package:app/ecrans/ecran_finalisation.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import '../services/services_simules.dart';

final _octets = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY'
  '42YAAAAASUVORK5CYII=',
);

class _FauxSouvenirService extends SouvenirServiceSimule {
  final List<Map<String, Object?>> appelsPublier = [];
  final List<({String id, MomentModifiable moment})> appelsModifier = [];
  MomentModifiable? momentAModifier;

  @override
  Future<MomentModifiable> momentModifiable(String souvenirId) async =>
      momentAModifier!;

  /// Chaque photo publiée a son propre contenu : son chemin. Celles d'une
  /// recette sont montrées telles quelles : une vraie image.
  @override
  Future<Uint8List> octetsPhoto(String chemin) async => chemin.contains('/r-')
      ? _octets
      : Uint8List.fromList(utf8.encode(chemin));

  @override
  Future<List<String>> modifier(
    String souvenirId,
    MomentModifiable moment,
  ) async {
    appelsModifier.add((id: souvenirId, moment: moment));
    return const [];
  }
}

class _FauxAbonnementService extends AbonnementServiceSimule {
  _FauxAbonnementService({this.suivis = const []});

  /// Ceux que je suis : chez qui l'on peut avoir mangé.
  final List<ProfilPublic> suivis;

  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async =>
      (abonnes: const <ProfilPublic>[], abonnements: suivis);
}

/// Des brouillons en mémoire : pas de fichier, mais les mêmes appels.
/// La photothèque du téléphone : deux photos choisies.
class _FaussePhototheque extends ImagePickerPlatform {
  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async => [
    for (var i = 0; i < 2; i++)
      XFile.fromData(_octets, name: 'r$i.png', mimeType: 'image/png'),
  ];
}

class _FauxBrouillons implements BrouillonsLocaux {
  _FauxBrouillons(this.brouillon);

  Brouillon brouillon;
  final List<String> supprimes = [];

  @override
  final _FauxRangement modification = _FauxRangement();

  @override
  ImageProvider imagePhoto(String brouillonId, String photoId) =>
      MemoryImage(_octets);

  @override
  Future<Uint8List> octetsPhoto(String brouillonId, String photoId) async =>
      _octets;

  @override
  Future<Brouillon?> charger(String id) async => brouillon;

  @override
  Future<Brouillon?> mettreAJour(
    String id,
    Brouillon Function(Brouillon actuel) transformation,
  ) async => brouillon = transformation(brouillon);

  @override
  Future<void> supprimerBrouillon(String id) async => supprimes.add(id);

  @override
  Future<Brouillon?> ajouterPhotoRecette(String id, Uint8List octets) async =>
      brouillon = brouillon.copieAvec(
        recettePhotosIds: [
          ...brouillon.recettePhotosIds,
          'recette-${brouillon.recettePhotosIds.length + 1}',
        ],
      );

  @override
  Future<Brouillon?> retirerPhotoRecette(String id, String photoId) async =>
      brouillon = brouillon.copieAvec(
        recettePhotosIds: [
          for (final p in brouillon.recettePhotosIds)
            if (p != photoId) p,
        ],
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Le rangement à part des photos d'un moment qu'on modifie, en mémoire.
/// [retirerDerniere], [ajouter] et [inverser] font ce que ferait la
/// caméra.
class _FauxRangement implements BrouillonsLocaux {
  final Map<String, Brouillon> brouillons = {};
  final Map<String, Uint8List> contenus = {};
  var _suivant = 0;

  @override
  Future<List<Brouillon>> lister() async => brouillons.values.toList();

  @override
  Future<void> supprimerBrouillon(String id) async {
    brouillons.remove(id);
  }

  @override
  Future<int> purgerCorbeille() async => 0;

  @override
  Future<Brouillon> creer({DateTime? priseLe}) async {
    final b = Brouillon(
      id: 'modif-${_suivant++}',
      creeLe: DateTime(2026, 8, 20),
      modifieLe: DateTime(2026, 8, 20),
      priseLe: priseLe ?? DateTime(2026, 8, 20),
    );
    return brouillons[b.id] = b;
  }

  @override
  Future<Brouillon> ajouterPhoto({
    required Uint8List octets,
    required DateTime priseLe,
    PositionPrise? position,
    String? brouillonId,
  }) async {
    final b = brouillons[brouillonId]!;
    final id = 'photo-${_suivant++}';
    contenus[id] = octets;
    return brouillons[b.id] = b.copieAvec(
      photos: [
        ...b.photos,
        PhotoBrouillon(id: id, priseLe: priseLe),
      ],
    );
  }

  @override
  Future<Brouillon?> charger(String id) async => brouillons[id];

  @override
  Future<Uint8List> octetsPhoto(String brouillonId, String photoId) async =>
      contenus[photoId]!;

  void _photos(List<PhotoBrouillon> Function(List<PhotoBrouillon>) f) {
    final b = brouillons.values.single;
    brouillons[b.id] = b.copieAvec(photos: f(b.photos));
  }

  void retirerDerniere() => _photos((p) => [...p]..removeLast());

  void inverser() => _photos((p) => p.reversed.toList());

  void ajouter(Uint8List octets) {
    final id = 'photo-${_suivant++}';
    contenus[id] = octets;
    _photos((p) => [...p, PhotoBrouillon(id: id, priseLe: DateTime(2026))]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// La file d'envoi, simulée : la publication réussit aussitôt et garde le
/// brouillon tel que la cloche l'aurait lu.
class _FauxEnvois extends EnvoiPublicationsSimule {
  _FauxEnvois(this._brouillons);

  final _FauxBrouillons _brouillons;
  final List<Brouillon> envoyes = [];
  ResultatEnvoi resultat = const ResultatEnvoi(StatutEnvoi.publie);

  /// Quand il est posé, l'envoi attend : le test le termine à la main.
  Completer<ResultatEnvoi>? attente;

  @override
  BrouillonsLocaux get brouillons => _brouillons;

  @override
  Future<ResultatEnvoi> envoyer(
    String brouillonId, {
    void Function(int envoyees, int total)? surProgression,
  }) async {
    envoyes.add(_brouillons.brouillon);
    return attente?.future ?? resultat;
  }

  @override
  Future<bool> garderEnBrouillon(String brouillonId) async {
    if (attente case final a? when !a.isCompleted) {
      a.complete(const ResultatEnvoi(StatutEnvoi.annule));
    }
    return true;
  }

  @override
  Future<bool> mettreEnAttente(String brouillonId) async => true;
}

class _PositionFixe extends PositionServiceSimule {
  const _PositionFixe(this.position);

  final Coordonnees position;

  @override
  Future<Coordonnees?> positionActuelle() async => position;
}

const _comptoir = LieuRestaurant(
  fsqPlaceId: 'fsq-comptoir',
  nom: 'Le Comptoir',
  ville: 'Liège',
  latitude: 50.6327,
  longitude: 5.5799,
);

Brouillon _brouillon({
  bool photo = true,
  LieuRestaurant? lieu,
  Emotion? emotion,
  Map<String, int> etoiles = const {},
}) => Brouillon(
  id: 'b1',
  creeLe: DateTime(2026, 8, 20, 12, 30),
  modifieLe: DateTime(2026, 8, 20, 12, 30),
  priseLe: DateTime(2026, 8, 20, 12, 30),
  photos: [
    if (photo) PhotoBrouillon(id: 'p1', priseLe: DateTime(2026, 8, 20, 12, 30)),
  ],
  lieu: lieu,
  emotion: emotion,
  etoiles: etoiles,
);

final _publie = SouvenirFeed(
  id: 'm1',
  photoUrl: 'https://exemple.com/1.jpg',
  legende: 'Onze petites assiettes.',
  restaurantNom: 'Le Comptoir',
  ville: 'Liège',
  moment: 'soir',
  dateVisite: DateTime(2026, 8, 19),
  auteurPseudo: 'moi',
  nombreReactions: 0,
  nombreCommentaires: 0,
  estAMoi: true,
);

/// La caméra, réduite à ce que la finalisation y pose : la flèche de retour et
/// qui peut voir en haut, le reste sur l'écran, « Publier » en bas avec les
/// photos du brouillon. « photo » joue la première photo d'un nouveau
/// moment : le brouillon du téléphone naît et la finalisation l'apprend.
class _CameraDeTest extends StatefulWidget {
  const _CameraDeTest({
    required this.pieces,
    required this.surBrouillon,
    required this.brouillons,
    required this.repris,
  });

  final PiecesCamera pieces;
  final ValueChanged<Brouillon> surBrouillon;
  final _FauxBrouillons brouillons;
  final Brouillon? repris;

  @override
  State<_CameraDeTest> createState() => _CameraDeTestState();
}

class _CameraDeTestState extends State<_CameraDeTest> {
  late Brouillon? _actif = widget.repris;

  @override
  Widget build(BuildContext context) {
    final pieces = widget.pieces;
    final actif = _actif;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: pieces.dessus),
          Positioned(
            left: 14,
            right: 14,
            top: 4,
            height: 44,
            child: Row(
              children: [
                pieces.enHautAGauche,
                const Spacer(),
                pieces.enHautADroite,
              ],
            ),
          ),
          Positioned(
            left: 14,
            bottom: 10,
            child: TextButton(
              onPressed: () {
                final b = widget.brouillons.brouillon;
                setState(() => _actif = b);
                widget.surBrouillon(b);
              },
              child: const Text('photo'),
            ),
          ),
          Positioned(
            right: 14,
            bottom: 2,
            child: pieces.boutonPrincipal(
              actif == null ? 0 : widget.brouillons.brouillon.photos.length,
              () async => _actif == null ? null : widget.brouillons.brouillon,
            ),
          ),
        ],
      ),
    );
  }
}

/// La caméra d'un moment qu'on modifie : ses photos sont dans le
/// rangement à part ; « retirer », « ajouter » et « inverser » jouent ce
/// que ferait l'éventail ; « Enregistrer » en bas, avec leur nombre.
class _CameraModificationDeTest extends StatefulWidget {
  const _CameraModificationDeTest({
    required this.pieces,
    required this.rangement,
    required this.brouillon,
  });

  final PiecesCamera pieces;
  final _FauxRangement rangement;
  final Brouillon brouillon;

  static final ajoutee = Uint8List.fromList([1, 2, 3]);

  @override
  State<_CameraModificationDeTest> createState() =>
      _CameraModificationDeTestState();
}

class _CameraModificationDeTestState extends State<_CameraModificationDeTest> {
  @override
  Widget build(BuildContext context) {
    final pieces = widget.pieces;
    final rangement = widget.rangement;
    final actuel = rangement.brouillons[widget.brouillon.id];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: pieces.dessus),
          Positioned(
            left: 14,
            right: 14,
            top: 4,
            height: 44,
            child: Row(
              children: [
                pieces.enHautAGauche,
                const Spacer(),
                pieces.enHautADroite,
              ],
            ),
          ),
          Positioned(
            left: 0,
            bottom: 10,
            child: Row(
              children: [
                for (final (libelle, geste) in [
                  ('retirer', rangement.retirerDerniere),
                  (
                    'ajouter',
                    () => rangement.ajouter(_CameraModificationDeTest.ajoutee),
                  ),
                  ('inverser', rangement.inverser),
                ])
                  TextButton(
                    onPressed: () => setState(geste),
                    child: Text(libelle),
                  ),
              ],
            ),
          ),
          Positioned(
            right: 14,
            bottom: 60,
            child: pieces.boutonPrincipal(
              actuel?.photos.length ?? 0,
              () async => actuel,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ce que l'écran a rendu en se fermant, et la file d'envoi qu'il a vue.
class _Ouverture {
  _Ouverture(this.service, this.envois);

  final _FauxSouvenirService service;
  final _FauxEnvois? envois;
  Object? rendu;
  bool ferme = false;
}

/// Pousse l'écran sur une vraie pile : `Navigator.pop` a un écran dessous.
Future<_Ouverture> _ouvrir(
  WidgetTester tester, {
  _FauxBrouillons? brouillons,
  SouvenirFeed? aModifier,
  MomentModifiable? moment,
  bool nouveau = false,
  List<ProfilPublic> suivis = const [],
  PositionService? positionService,
  LieuRestaurant? lieuPropose,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final service = _FauxSouvenirService()..momentAModifier = moment;
  final lesBrouillons = brouillons ?? _FauxBrouillons(_brouillon());
  final envois = aModifier == null ? _FauxEnvois(lesBrouillons) : null;
  final ouverture = _Ouverture(service, envois);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () async {
            ouverture.rendu = await Navigator.of(context).push<Object>(
              MaterialPageRoute<Object>(
                builder: (_) => EcranFinalisation(
                  souvenirService: service,
                  abonnementService: _FauxAbonnementService(suivis: suivis),
                  positionService: positionService,
                  brouillons: lesBrouillons,
                  brouillon: aModifier == null && !nouveau
                      ? lesBrouillons.brouillon
                      : null,
                  lieuPropose: lieuPropose,
                  envois: envois,
                  aModifier: aModifier,
                  camera: (pieces, rangement, brouillon, surBrouillon) =>
                      aModifier == null
                      ? _CameraDeTest(
                          pieces: pieces,
                          surBrouillon: surBrouillon,
                          brouillons: lesBrouillons,
                          repris: brouillon,
                        )
                      : _CameraModificationDeTest(
                          pieces: pieces,
                          rangement: rangement as _FauxRangement,
                          brouillon: brouillon!,
                        ),
                  maintenant: () => DateTime(2026, 8, 20, 14),
                ),
              ),
            );
            ouverture.ferme = true;
          },
          child: const Text('ouvrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
  return ouverture;
}

/// La cloche tourne sur un ticker : on avance image par image plutôt que
/// d'attendre un calme qui ne vient pas.
Future<void> _laisserPublier(WidgetTester tester) async {
  for (var t = 0; t < 2500; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

TablBoutonPrincipalFinalisation _principal(WidgetTester tester) =>
    tester.widget<TablBoutonPrincipalFinalisation>(
      find.byType(TablBoutonPrincipalFinalisation),
    );

void main() {
  testWidgets('affiche le lieu, la date et la légende dans l\'en-tête', (
    tester,
  ) async {
    await _ouvrir(
      tester,
      brouillons: _FauxBrouillons(_brouillon(lieu: _comptoir)),
    );

    expect(find.text('Le Comptoir'), findsOneWidget);
    expect(find.text('Aujourd’hui · déjeuner'), findsOneWidget);
    expect(find.byTooltip('Retour'), findsOneWidget);
  });

  testWidgets('est toujours sombre', (tester) async {
    await _ouvrir(
      tester,
      brouillons: _FauxBrouillons(_brouillon(lieu: _comptoir)),
    );

    final contexte = tester.element(find.byType(TablSelecteurEmotion));
    expect(Theme.of(contexte).brightness, Brightness.dark);
  });

  group('bouton principal', () {
    testWidgets('sur la caméra : qui peut voir en haut, pas de titre', (
      tester,
    ) async {
      await _ouvrir(
        tester,
        brouillons: _FauxBrouillons(_brouillon(lieu: _comptoir)),
      );

      // Une icône seule : le libellé est lu, pas écrit.
      expect(find.text('Tout le monde'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is TablBoutonAudience && w.libelle == 'Tout le monde',
        ),
        findsOneWidget,
      );
      expect(find.text('Comment c\'était ?'), findsNothing);
      expect(
        tester
            .widget<TablSelecteurEmotion>(find.byType(TablSelecteurEmotion))
            .enLoupe,
        isTrue,
      );
    });

    testWidgets('sans photo, « Publier » le dit et ne publie pas', (
      tester,
    ) async {
      final ouverture = await _ouvrir(
        tester,
        brouillons: _FauxBrouillons(_brouillon(lieu: _comptoir)),
        nouveau: true,
      );
      await tester.tap(find.text('🙂'));
      await tester.pumpAndSettle();

      expect(_principal(tester).grise, isTrue);
      await tester.tap(find.text('Publier'));
      await tester.pump();

      expect(find.text('Prenez au moins une photo.'), findsOneWidget);
      expect(ouverture.envois!.envoyes, isEmpty);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('au-delà de dix photos, « Publier » dit combien en retirer', (
      tester,
    ) async {
      final b = _brouillon(lieu: _comptoir, emotion: Emotion.satisfait);
      final ouverture = await _ouvrir(
        tester,
        brouillons: _FauxBrouillons(
          b.copieAvec(
            photos: [
              for (var i = 0; i < 13; i++)
                PhotoBrouillon(id: 'p$i', priseLe: b.priseLe),
            ],
          ),
        ),
      );

      expect(_principal(tester).grise, isTrue);
      await tester.tap(find.text('Publier'));
      await tester.pump();

      expect(find.text(libelleTropDePhotos(13)), findsOneWidget);
      expect(ouverture.envois!.envoyes, isEmpty);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('ce qui est choisi avant la première photo rejoint le '
        'brouillon', (tester) async {
      final brouillons = _FauxBrouillons(_brouillon());
      final ouverture = await _ouvrir(
        tester,
        brouillons: brouillons,
        nouveau: true,
      );
      await tester.tap(find.text('🤩'));
      await tester.pumpAndSettle();
      // Pas encore de brouillon : rien n'est écrit.
      expect(brouillons.brouillon.emotion, isNull);

      await tester.tap(find.text('photo'));
      await tester.pumpAndSettle();
      expect(brouillons.brouillon.emotion, Emotion.inoubliable);
      expect(ouverture.envois!.envoyes, isEmpty);
    });

    testWidgets('la date touchée avant la première photo : la feuille '
        's\'ouvre, et le choix rejoint le brouillon', (tester) async {
      final brouillons = _FauxBrouillons(_brouillon());
      await _ouvrir(tester, brouillons: brouillons, nouveau: true);

      await tester.tap(find.bySemanticsLabel(RegExp('^Changer la date')));
      await tester.pumpAndSettle();
      expect(find.text('Quand était-ce ?'), findsOneWidget);
      await tester.tap(find.text('Dîner'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Valider'));
      await tester.pumpAndSettle();
      expect(find.textContaining('dîner'), findsOneWidget);

      await tester.tap(find.text('photo'));
      await tester.pumpAndSettle();
      expect(momentDuBrouillon(brouillons.brouillon.priseLe), 'soir');
    });

    testWidgets('chez quelqu\'un, la recette avant la première photo : ses '
        'photos s\'affichent, et rejoignent le brouillon', (tester) async {
      final avant = ImagePickerPlatform.instance;
      ImagePickerPlatform.instance = _FaussePhototheque();
      addTearDown(() => ImagePickerPlatform.instance = avant);
      final brouillons = _FauxBrouillons(_brouillon());
      await _ouvrir(
        tester,
        brouillons: brouillons,
        nouveau: true,
        lieuPropose: const LieuRestaurant(
          nom: 'Chez Mamie',
          ville: '',
          genre: GenreLieu.chez,
        ),
      );

      await tester.tap(find.text('La recette').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Photothèque'));
      await tester.pumpAndSettle();
      // Elles se voient tout de suite (elles partaient sans un mot).
      expect(find.bySemanticsLabel(RegExp('^Photo 1 de la recette')), findsOne);
      expect(find.bySemanticsLabel(RegExp('^Photo 2 de la recette')), findsOne);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('photo'));
      await tester.pumpAndSettle();
      expect(brouillons.brouillon.recettePhotosIds, hasLength(2));
    });

    testWidgets('commencé depuis la fiche d\'un restaurant : il est déjà '
        'choisi, et rejoint le brouillon', (tester) async {
      final brouillons = _FauxBrouillons(_brouillon());
      await _ouvrir(
        tester,
        brouillons: brouillons,
        nouveau: true,
        lieuPropose: _comptoir,
      );
      expect(find.text('Le Comptoir'), findsOneWidget);
      expect(find.text('Où étiez-vous ?'), findsNothing);

      await tester.tap(find.text('photo'));
      await tester.pumpAndSettle();
      expect(brouillons.brouillon.lieu, _comptoir);
    });

    testWidgets('sans lieu : « Publier » allumé ouvre « Où était-ce ? », '
        'et « Publier quand même » publie sans lieu', (tester) async {
      final brouillons = _FauxBrouillons(_brouillon());
      final ouverture = await _ouvrir(tester, brouillons: brouillons);

      expect(find.text('Où étiez-vous ?'), findsOneWidget);
      await tester.tap(find.text('🤩'));
      await tester.pumpAndSettle();
      expect(_principal(tester).grise, isFalse);

      // Le lieu manque : sa feuille monte, rien n'y est coché d'office.
      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(find.text('Où était-ce ?'), findsOneWidget);
      expect(ouverture.envois!.envoyes, isEmpty);

      await tester.tap(find.text('Publier quand même'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(EcranCloche), findsOneWidget);
      await _laisserPublier(tester);

      final envoye = ouverture.envois!.envoyes.single;
      expect(envoye.lieu, isNull);
      expect(envoye.emotion, Emotion.inoubliable);
    });

    testWidgets('sans lieu : glisser sa feuille vers le bas ramène à la photo, '
        'sans publier', (tester) async {
      final ouverture = await _ouvrir(
        tester,
        brouillons: _FauxBrouillons(_brouillon(emotion: Emotion.bof)),
      );

      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(find.text('Où était-ce ?'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      expect(find.text('Où était-ce ?'), findsNothing);
      expect(find.byType(EcranCloche), findsNothing);
      expect(ouverture.envois!.envoyes, isEmpty);
    });

    testWidgets('sans émotion : « Comment c\'était ? » monte ; un visage '
        'touché, son bouton dit « Publier »', (tester) async {
      final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
      final ouverture = await _ouvrir(tester, brouillons: brouillons);

      expect(_principal(tester).grise, isFalse);
      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(find.text('Comment c\'était ?'), findsOneWidget);
      expect(find.text('Publier quand même'), findsOneWidget);
      expect(ouverture.envois!.envoyes, isEmpty);

      final feuille = find.byType(TablCadreFeuilleCreation);
      await tester.tap(find.descendant(of: feuille, matching: find.text('😍')));
      await tester.pumpAndSettle();
      expect(find.text('Publier quand même'), findsNothing);

      await tester.tap(
        find.descendant(of: feuille, matching: find.text('Publier')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await _laisserPublier(tester);

      final envoye = ouverture.envois!.envoyes.single;
      expect(envoye.lieu, _comptoir);
      expect(envoye.emotion, Emotion.coupDeCoeur);
    });

    testWidgets('sans rien : l\'émoji, puis le restaurant, chacun dans sa '
        'feuille', (tester) async {
      final ouverture = await _ouvrir(
        tester,
        brouillons: _FauxBrouillons(_brouillon()),
      );

      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(find.text('Comment c\'était ?'), findsOneWidget);
      expect(find.text('Où était-ce ?'), findsNothing);

      await tester.tap(find.text('Publier quand même'));
      await tester.pumpAndSettle();
      expect(find.text('Comment c\'était ?'), findsNothing);
      expect(find.text('Où était-ce ?'), findsOneWidget);

      await tester.tap(find.text('Publier quand même'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await _laisserPublier(tester);

      final envoye = ouverture.envois!.envoyes.single;
      expect(envoye.lieu, isNull);
      expect(envoye.emotion, isNull);
    });

    testWidgets('choisir une émotion l\'écrit au brouillon', (tester) async {
      final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
      await _ouvrir(tester, brouillons: brouillons);

      await tester.tap(find.text('🙂'));
      await tester.pumpAndSettle();

      expect(brouillons.brouillon.emotion, Emotion.satisfait);
    });
  });

  testWidgets('publie : écrit le brouillon, ouvre la cloche, se ferme dessus', (
    tester,
  ) async {
    final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
    final ouverture = await _ouvrir(tester, brouillons: brouillons);

    await tester.tap(find.text('🤩'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter un mot').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Onze assiettes');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publier'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(EcranCloche), findsOneWidget);
    await _laisserPublier(tester);

    final envoye = ouverture.envois!.envoyes.single;
    expect(envoye.lieu, _comptoir);
    expect(envoye.emotion, Emotion.inoubliable);
    expect(envoye.legende, 'Onze assiettes');
    expect(envoye.audience.mode, ModeAudience.toutLeMonde);
    expect(ouverture.ferme, isTrue);
    expect((ouverture.rendu! as ResultatCloche).issue, IssueCloche.publie);
    expect(find.byType(EcranFinalisation), findsNothing);
    expect(find.byType(EcranCloche), findsNothing);
  });

  testWidgets('un lieu seulement proposé est écrit avant la cloche', (
    tester,
  ) async {
    final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
    final ouverture = await _ouvrir(tester, brouillons: brouillons);
    // Un brouillon relu sans lieu : seul l'écran le connaît.
    brouillons.brouillon = brouillons.brouillon.copieAvec(lieu: () => null);

    await tester.tap(find.text('🙂'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publier'));
    await _laisserPublier(tester);

    expect(ouverture.envois!.envoyes.single.lieu, _comptoir);
  });

  testWidgets('la date touchée : le jour et le repas choisis sont écrits '
      'au brouillon', (tester) async {
    final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
    await _ouvrir(tester, brouillons: brouillons);

    await tester.tap(find.text('Aujourd’hui · déjeuner'));
    await tester.pumpAndSettle();
    expect(find.text('Quand était-ce ?'), findsOneWidget);
    // Un moment a toujours son jour : pas de « — ».
    expect(find.text('—'), findsNothing);
    await tester.tap(find.text('Dîner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();

    expect(brouillons.brouillon.priseLe, DateTime(2026, 8, 20, 20));
    expect(brouillons.brouillon.lieu, _comptoir);
    expect(find.text('Aujourd’hui · dîner'), findsOneWidget);
  });

  group('hors restaurant', () {
    const emma = ProfilPublic(
      id: 'emma',
      pseudo: 'emma',
      statut: StatutAbonnement.abonne,
    );

    Future<void> versLaMaison(WidgetTester tester) async {
      await tester.tap(find.text('Le Comptoir'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Pas au restaurant'));
      await tester.pumpAndSettle();
    }

    testWidgets('« Chez moi » : « Chez vous » en haut, jamais de position', (
      tester,
    ) async {
      final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
      await _ouvrir(tester, brouillons: brouillons);

      await versLaMaison(tester);
      await tester.tap(find.text('Chez moi'));
      await tester.pumpAndSettle();

      expect(find.text('Chez vous'), findsOneWidget);
      final lieu = brouillons.brouillon.lieu!;
      expect(lieu.genre, GenreLieu.domicile);
      expect(lieu.latitude, isNull);
      expect(lieu.longitude, isNull);
    });

    testWidgets(
      'chez une personne suivie : cochée d\'office dans « Avec qui »',
      (tester) async {
        final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
        await _ouvrir(tester, brouillons: brouillons, suivis: [emma]);

        await versLaMaison(tester);
        await tester.tap(find.bySemanticsLabel('Chez emma'));
        await tester.pumpAndSettle();

        expect(find.text('Chez emma'), findsOneWidget);
        expect(brouillons.brouillon.lieu!.hoteId, 'emma');
        expect(brouillons.brouillon.avecQuiIds, {'emma'});

        // Plus chez elle : elle n'est plus cochée d'office.
        await tester.tap(find.text('Chez emma'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chez moi'));
        await tester.pumpAndSettle();
        expect(brouillons.brouillon.avecQuiIds, isEmpty);
      },
    );
  });

  testWidgets(
    'un restaurant ajouté à la main n\'a jamais la position du téléphone',
    (tester) async {
      final brouillons = _FauxBrouillons(_brouillon());
      final ouverture = await _ouvrir(
        tester,
        brouillons: brouillons,
        // Là où l'on est (peut-être chez soi) : pour trier, jamais gardé.
        positionService: _PositionFixe((latitude: 50.64, longitude: 5.58)),
      );

      await tester.tap(find.text('Où étiez-vous ?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pas dans Tabl ?'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom du restaurant'),
        'Le Truck',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Ville'), 'Gand');
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🙂'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publier'));
      await _laisserPublier(tester);

      final lieu = ouverture.envois!.envoyes.single.lieu!;
      expect(lieu.nom, 'Le Truck');
      expect(lieu.latitude, isNull);
      expect(lieu.longitude, isNull);
    },
  );

  group('La recette', () {
    const chezMoi = LieuRestaurant(
      nom: 'Chez moi',
      ville: '',
      genre: GenreLieu.domicile,
    );

    testWidgets('au restaurant, pas de recette', (tester) async {
      await _ouvrir(
        tester,
        brouillons: _FauxBrouillons(_brouillon(lieu: _comptoir)),
      );
      expect(find.text('La recette'), findsNothing);
    });

    testWidgets('chez soi : elle s\'écrit au brouillon', (tester) async {
      final brouillons = _FauxBrouillons(_brouillon(lieu: chezMoi));
      await _ouvrir(tester, brouillons: brouillons);

      await tester.tap(find.text('La recette').first);
      await tester.pumpAndSettle();
      expect(find.text('Appareil photo'), findsOneWidget);
      expect(find.text('Photothèque'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Pâte, tomates');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(brouillons.brouillon.recetteTexte, 'Pâte, tomates');
    });

    testWidgets('chez quelqu\'un : plusieurs photos, chacune se retire', (
      tester,
    ) async {
      final brouillons = _FauxBrouillons(
        _brouillon(
          lieu: const LieuRestaurant(
            nom: 'Chez Mamie',
            ville: '',
            genre: GenreLieu.chez,
          ),
        ).copieAvec(recettePhotosIds: ['recette-0', 'recette-1']),
      );
      await _ouvrir(tester, brouillons: brouillons);

      await tester.tap(find.text('La recette').first);
      await tester.pumpAndSettle();
      expect(find.text('facultatif'), findsNothing);
      // Deux photos : de quoi en ajouter encore, en petit.
      expect(find.text('Appareil photo'), findsNothing);
      expect(find.bySemanticsLabel('Appareil photo'), findsOneWidget);
      expect(find.bySemanticsLabel('Photothèque'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Retirer la photo 1'));
      await tester.pumpAndSettle();
      expect(brouillons.brouillon.recettePhotosIds, ['recette-1']);
      await tester.tap(find.bySemanticsLabel('Retirer la photo 1'));
      await tester.pumpAndSettle();

      expect(brouillons.brouillon.recettePhotosIds, isEmpty);
      expect(find.text('Appareil photo'), findsOneWidget);
    });
  });

  group('Ajouter un mot', () {
    testWidgets('s\'écrit au brouillon et s\'affiche entre « »', (
      tester,
    ) async {
      final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
      await _ouvrir(tester, brouillons: brouillons);

      await tester.tap(find.text('Ajouter un mot').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Onze assiettes');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(brouillons.brouillon.legende, 'Onze assiettes');
      expect(find.text('« Onze assiettes »'), findsOneWidget);
    });

    testWidgets('compte les caractères dès 250 et refuse au-delà de 300', (
      tester,
    ) async {
      final brouillons = _FauxBrouillons(
        _brouillon(lieu: _comptoir, emotion: Emotion.satisfait),
      );
      final ouverture = await _ouvrir(tester, brouillons: brouillons);

      await tester.tap(find.text('Ajouter un mot').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'a' * 249);
      await tester.pump();
      expect(find.textContaining(' / 300'), findsNothing);

      await tester.enterText(find.byType(TextField), 'a' * 270);
      await tester.pump();
      expect(find.text('270 / 300'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'a' * 301);
      await tester.pump();
      expect(find.text('301 / 300'), findsOneWidget);
      expect(find.text('300 caractères maximum.'), findsWidgets);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publier'));
      await tester.pumpAndSettle();
      expect(ouverture.envois!.envoyes, isEmpty);
    });
  });

  testWidgets('« Noter » : un plat écrit puis noté, cinq au plus', (
    tester,
  ) async {
    final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
    await _ouvrir(tester, brouillons: brouillons);

    await tester.tap(find.text('Noter').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Risotto');
    await tester.pump();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('Risotto'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('etoile-plat:Risotto-5')));
    await tester.pump();

    // Un deuxième, écrit sans toucher « Ajouter » : gardé à la fermeture.
    await tester.enterText(find.byType(TextField), 'Tiramisu');
    await tester.pump();
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();

    expect(brouillons.brouillon.etoiles, {
      'plat:Risotto': 5,
      'plat:Tiramisu': 0,
    });

    // Trois de plus : le champ laisse place à la limite.
    await tester.tap(find.text('Noter').first);
    await tester.pumpAndSettle();
    for (final nom in ['Pain', 'Vin', 'Café']) {
      await tester.enterText(find.byType(TextField), nom);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
    }
    expect(find.text(libelleLimitePlats), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('« Noter » : étoiles facultatives, écrites au brouillon', (
    tester,
  ) async {
    final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
    await _ouvrir(tester, brouillons: brouillons);

    await tester.tap(find.text('Noter').first);
    await tester.pumpAndSettle();
    expect(find.text('La cuisine'), findsOneWidget);
    expect(find.text('Qualité-prix'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('etoile-cuisine-4')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('etoile-service-2')));
    await tester.pump();
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();

    expect(brouillons.brouillon.etoiles, {'cuisine': 4, 'service': 2});
  });

  testWidgets('publie avec les étoiles du brouillon, vides sinon', (
    tester,
  ) async {
    final brouillons = _FauxBrouillons(
      _brouillon(
        lieu: _comptoir,
        emotion: Emotion.inoubliable,
        etoiles: {'cuisine': 4, 'service': 2},
      ),
    );
    final ouverture = await _ouvrir(tester, brouillons: brouillons);

    await tester.tap(find.text('Publier'));
    await _laisserPublier(tester);

    expect(ouverture.envois!.envoyes.single.etoiles, {
      'cuisine': 4,
      'service': 2,
    });
  });

  testWidgets('publie sans étoiles : notes vides', (tester) async {
    final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
    final ouverture = await _ouvrir(tester, brouillons: brouillons);

    await tester.tap(find.text('🤩'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publier'));
    await _laisserPublier(tester);

    expect(ouverture.envois!.envoyes.single.etoiles, isEmpty);
  });

  group('modification d\'un moment publié', () {
    const moment = MomentModifiable(
      lieu: _comptoir,
      emotion: Emotion.satisfait,
      legende: 'Onze petites assiettes.',
    );

    testWidgets('sur la même caméra qu’à la création : la flèche de retour, '
        '« Enregistrer » à la place de « Publier »', (tester) async {
      await _ouvrir(tester, aModifier: _publie, moment: moment);

      expect(find.byType(_CameraModificationDeTest), findsOneWidget);
      expect(find.text('Enregistrer'), findsOneWidget);
      expect(find.text('Publier'), findsNothing);
      expect(find.text('Hier · dîner'), findsOneWidget);
      expect(find.bySemanticsLabel('Noter'), findsOneWidget);
      expect(find.byTooltip('Retour'), findsOneWidget);
      expect(_principal(tester).grise, isFalse);
    });

    const avecPhotos = MomentModifiable(
      lieu: _comptoir,
      emotion: Emotion.satisfait,
      photos: [PhotoPubliee('moi/1.jpg'), PhotoPubliee('moi/2.jpg')],
      quand: (
        date: DateSouvenir(annee: 2026, mois: 8, jour: 19),
        moment: 'soir',
      ),
    );

    testWidgets('ses photos reviennent dans la pile ; retirées, ajoutées, '
        'rangées, elles s’enregistrent dans leur nouvel ordre', (tester) async {
      final ouverture = await _ouvrir(
        tester,
        aModifier: _publie,
        moment: avecPhotos,
      );
      final camera = tester.widget<_CameraModificationDeTest>(
        find.byType(_CameraModificationDeTest),
      );
      final rangement = camera.rangement;
      expect(
        [
          for (final p in camera.brouillon.photos)
            utf8.decode(rangement.contenus[p.id]!),
        ],
        ['moi/1.jpg', 'moi/2.jpg'],
      );

      await tester.tap(find.text('retirer'));
      await tester.tap(find.text('ajouter'));
      await tester.tap(find.text('inverser'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      final photos = ouverture.service.appelsModifier.single.moment.photos!;
      expect(photos, hasLength(2));
      expect(
        (photos.first as PhotoAjoutee).octets,
        _CameraModificationDeTest.ajoutee,
      );
      expect(photos.last, const PhotoPubliee('moi/1.jpg'));
      // Le rangement à part ne garde rien.
      expect(rangement.brouillons, isEmpty);
    });

    const chezLea = MomentModifiable(
      lieu: LieuRestaurant(nom: 'Chez Léa', ville: '', genre: GenreLieu.chez),
      emotion: Emotion.satisfait,
      photos: [PhotoPubliee('moi/1.jpg')],
      recette: RecetteModifiable(
        texte: 'Pâte, tomates',
        photos: [PhotoPubliee('moi/r-0.jpg'), PhotoPubliee('moi/r-1.jpg')],
      ),
    );

    testWidgets('chez quelqu’un : sa recette revient, se modifie et '
        's’enregistre', (tester) async {
      final ouverture = await _ouvrir(
        tester,
        aModifier: _publie,
        moment: chezLea,
      );

      await tester.tap(find.text('La recette').first);
      await tester.pumpAndSettle();
      expect(find.text('Pâte, tomates'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Photo 2 de la recette, en grand'),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel('Retirer la photo 1'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Pâte, tomates'),
        'Pâte, tomates, basilic',
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      final recette = ouverture.service.appelsModifier.single.moment.recette!;
      expect(recette.texte, 'Pâte, tomates, basilic');
      expect(recette.photos, [const PhotoPubliee('moi/r-1.jpg')]);
    });

    testWidgets('une recette qu’on n’a pas touchée n’est pas renvoyée', (
      tester,
    ) async {
      final ouverture = await _ouvrir(
        tester,
        aModifier: _publie,
        moment: chezLea,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(ouverture.service.appelsModifier.single.moment.recette, isNull);
    });

    testWidgets('sans plus aucune photo, « Enregistrer » le dit', (
      tester,
    ) async {
      final ouverture = await _ouvrir(
        tester,
        aModifier: _publie,
        moment: avecPhotos,
      );

      await tester.tap(find.text('retirer'));
      await tester.tap(find.text('retirer'));
      await tester.pumpAndSettle();
      expect(_principal(tester).grise, isTrue);
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();

      expect(find.text('Prenez au moins une photo.'), findsOneWidget);
      expect(ouverture.service.appelsModifier, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('une photo retirée, revenir demande confirmation', (
      tester,
    ) async {
      await _ouvrir(tester, aModifier: _publie, moment: avecPhotos);

      await tester.tap(find.text('retirer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();

      expect(find.text('Abandonner les modifications ?'), findsOneWidget);
    });

    testWidgets('la date se change en la touchant ; ce qui n’a pas changé '
        'n’est pas renvoyé', (tester) async {
      final ouverture = await _ouvrir(
        tester,
        aModifier: _publie,
        moment: avecPhotos,
      );

      await tester.tap(find.bySemanticsLabel(RegExp('^Changer la date')));
      await tester.pumpAndSettle();
      expect(find.text('Quand était-ce ?'), findsOneWidget);
      await tester.tap(find.text('Déjeuner'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Valider'));
      await tester.pumpAndSettle();
      expect(find.text('Hier · déjeuner'), findsOneWidget);

      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      final enregistre = ouverture.service.appelsModifier.single.moment;
      expect(enregistre.quand!.moment, 'midi');
      expect(enregistre.quand!.date.jour, 19);
      expect(enregistre.photos, isNull);
    });

    testWidgets('enregistre les changements sans toucher aux photos', (
      tester,
    ) async {
      final ouverture = await _ouvrir(
        tester,
        aModifier: _publie,
        moment: moment,
      );

      await tester.tap(find.text('🤩'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(ouverture.service.appelsModifier, hasLength(1));
      expect(ouverture.service.appelsModifier.single.id, 'm1');
      expect(
        ouverture.service.appelsModifier.single.moment.emotion,
        Emotion.inoubliable,
      );
      expect(ouverture.service.appelsPublier, isEmpty);
      expect(find.byType(EcranFinalisation), findsNothing);
    });

    testWidgets('renvoie les étoiles du moment telles quelles', (tester) async {
      const notees = MomentModifiable(
        lieu: _comptoir,
        emotion: Emotion.satisfait,
        notes: {'cuisine': 5},
      );
      final ouverture = await _ouvrir(
        tester,
        aModifier: _publie,
        moment: notees,
      );

      await tester.tap(find.text('🤩'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(ouverture.service.appelsModifier.single.moment.notes, {
        'cuisine': 5,
      });
    });

    testWidgets('fermer après un changement demande confirmation', (
      tester,
    ) async {
      await _ouvrir(tester, aModifier: _publie, moment: moment);

      await tester.tap(find.text('🤩'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();

      expect(find.text('Abandonner les modifications ?'), findsOneWidget);
      await tester.tap(find.text('Abandonner'));
      await tester.pumpAndSettle();
      expect(find.byType(EcranFinalisation), findsNothing);
    });
  });

  testWidgets('la flèche de retour ferme sans rien perdre', (tester) async {
    final brouillons = _FauxBrouillons(_brouillon(lieu: _comptoir));
    await _ouvrir(tester, brouillons: brouillons);

    await tester.tap(find.text('🙂'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    expect(find.byType(EcranFinalisation), findsNothing);
    expect(brouillons.supprimes, isEmpty);
    expect(brouillons.brouillon.emotion, Emotion.satisfait);
  });
}
