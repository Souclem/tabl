// Vérification visuelle : la fiche d'un restaurant au début de l'app, quand
// presque personne n'y est allé. Une image par cas, la fiche en entier.
// Services simulés : rien n'est lu ni écrit dans la vraie base.
//
//   (cd scripts/.cache_photos && python3 -m http.server 8799)
//   flutter test integration_test/fiches_vides_visuel_test.dart \
//     -d <simulateur de test> --dart-define=DOSSIER_CAPTURES=<dossier du Mac>
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/ecrans/feuille_restaurant.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/services/services_simules.dart';

const _serveur = 'http://127.0.0.1:8799';
const _dossierDemande = String.fromEnvironment('DOSSIER_CAPTURES');
String get _dossier =>
    _dossierDemande.isEmpty ? Directory.systemTemp.path : _dossierDemande;

/// La taille d'un téléphone, en bien plus haut : toute la fiche tient.
const _taille = Size(402, 1900);

const _visages = {'Julie': 17, 'Tom': 47, 'Hugo': 51, 'moi': 72};
var _numero = 0;

SouvenirFeed _visite(
  String qui, {
  int ilYa = 5,
  Emotion? emotion = Emotion.coupDeCoeur,
  Map<String, int> notes = const {},
  bool photo = true,
}) => SouvenirFeed(
  id: 'm${_numero++}',
  photoUrl: photo
      ? '$_serveur/plat/plat_${const ['022', '015', '028', '037'][_numero % 4]}.jpg'
      : null,
  legende: null,
  restaurantNom: 'Chez Florimond',
  ville: 'Liège',
  moment: 'soir',
  dateVisite: DateTime.now().subtract(Duration(days: ilYa)),
  auteurPseudo: qui == 'moi' ? 'camille' : qui,
  auteurId: qui,
  auteurPhotoUrl:
      '$_serveur/mini/portrait_${'${_visages[qui]}'.padLeft(3, '0')}.jpg',
  nombreReactions: 0,
  nombreCommentaires: 0,
  emotion: emotion,
  estAMoi: qui == 'moi',
  notes: notes,
  restaurantId: 'r1',
);

const _notes = {
  'cuisine': 5,
  'ambiance': 4,
  'service': 4,
  'lieu': 3,
  'qualite_prix': 4,
  'plat:Boulets à la liégeoise': 5,
};

/// (nom, moments, réseau étendu, dans Tabl, personnes dans toute l'app)
final List<
  ({
    String nom,
    List<SouvenirFeed> moments,
    int etendus,
    List<SouvenirFeed> visibles,
    bool dansTabl,
    int autres,
    bool anonyme,
  })
>
_cas = [
  _c('01-annuaire', dansTabl: false),
  _c('02-personne'),
  _c('03-etendu-1', etendus: 1),
  _c('03b-quelqu-un-sur-tabl', anonyme: true),
  _c('04-etendu-visible', etendus: 4, visibles: [_visite('Hugo')]),
  // Ouverte d'ailleurs que la carte : le réseau étendu, sans son compte.
  _c('04b-etendu-hors-carte', visibles: [_visite('Hugo')]),
  _c('05-moi-une-fois', moments: [_visite('moi')]),
  _c(
    '06-moi-sans-rien',
    moments: [_visite('moi', photo: false, emotion: null)],
  ),
  _c(
    '07-moi-trois-fois',
    moments: [
      _visite('moi', notes: _notes),
      _visite('moi', ilYa: 80),
      _visite('moi', ilYa: 300, notes: const {'plat:Frites': 4}),
    ],
  ),
  _c('08-un-proche', moments: [_visite('Julie')]),
  _c(
    '09-un-proche-sans-rien',
    moments: [_visite('Julie', photo: false, emotion: null)],
  ),
  _c('10-un-proche-note', moments: [_visite('Julie', notes: _notes)]),
  _c(
    '11-un-proche-trois-fois',
    moments: [
      _visite('Julie', notes: _notes),
      _visite('Julie', ilYa: 40),
      _visite('Julie', ilYa: 120),
    ],
  ),
  _c(
    '12-deux-proches',
    moments: [
      _visite('Julie', notes: _notes),
      _visite('Tom', ilYa: 60, emotion: Emotion.satisfait),
    ],
  ),
  _c(
    '13-moi-et-un-proche',
    moments: [
      _visite('moi'),
      _visite('Julie', ilYa: 30, notes: _notes),
    ],
  ),
  _c(
    '14-trois-proches',
    moments: [
      _visite('Julie', notes: _notes),
      _visite('Tom', ilYa: 60, emotion: Emotion.satisfait),
      _visite('Hugo', ilYa: 90, notes: const {'cuisine': 4, 'service': 5}),
    ],
    autres: 2,
  ),
  _c(
    '15-moi-et-trois',
    moments: [
      _visite('moi'),
      _visite('moi', ilYa: 70),
      _visite('Julie', ilYa: 10, notes: _notes),
      _visite('Tom', ilYa: 60, emotion: Emotion.satisfait),
      _visite('Hugo', ilYa: 90),
    ],
    autres: 4,
  ),
];

({
  String nom,
  List<SouvenirFeed> moments,
  int etendus,
  List<SouvenirFeed> visibles,
  bool dansTabl,
  int autres,
  bool anonyme,
})
_c(
  String nom, {
  List<SouvenirFeed> moments = const [],
  int etendus = 0,
  List<SouvenirFeed> visibles = const [],
  bool dansTabl = true,
  int autres = 0,
  bool anonyme = false,
}) => (
  nom: nom,
  moments: moments,
  etendus: etendus,
  visibles: visibles,
  dansTabl: dansTabl,
  autres: autres,
  // Le premier venu, que je ne peux pas voir : « Découvert sur Tabl ».
  anonyme: anonyme || (etendus > 0 && visibles.isEmpty),
);

class _Souvenirs extends SouvenirServiceSimule {
  _Souvenirs(this.moments, this.visibles);

  final List<SouvenirFeed> moments;
  final List<SouvenirFeed> visibles;

  @override
  Future<List<SouvenirFeed>> souvenirsDuRestaurant(String restaurantId) async =>
      moments;

  @override
  Future<List<SouvenirFeed>> souvenirsDuReseauEtendu(
    String restaurantId,
  ) async => visibles;
}

/// Le classement que la base rendrait : mon réseau, et [autres] personnes
/// venues une fois.
class _Fiche extends FicheRestaurantServiceSimule {
  _Fiche(this.moments, this.autres, {this.anonyme = false});

  final List<SouvenirFeed> moments;
  final int autres;
  final bool anonyme;

  /// « Découvert par » : le plus ancien moment, ou Tabl sans nom.
  @override
  Future<Decouverte?> decouverte(String restaurantId) async {
    if (anonyme) return Decouverte(annee: DateTime.now().year);
    final premier = ([
      ...moments,
    ]..sort((a, b) => a.dateVisite.compareTo(b.dateVisite))).firstOrNull;
    if (premier == null) return null;
    return Decouverte(
      annee: premier.dateVisite.year,
      mois: premier.dateVisite.month,
      personneId: premier.auteurId,
      moi: premier.estAMoi,
      pseudo: premier.auteurPseudo,
      photoUrl: premier.auteurPhotoUrl,
    );
  }

  @override
  Future<List<PlaceRestaurant>> classement(String restaurantId) async {
    final fois = <String, int>{};
    for (final m in moments) {
      fois.update(m.auteurId!, (n) => n + 1, ifAbsent: () => 1);
    }
    final toutes = [...fois.values, for (var i = 0; i < autres; i++) 1];
    return [
      for (final MapEntry(key: id, value: n) in fois.entries)
        PlaceRestaurant(
          personneId: id,
          moi: id == 'moi',
          rang: toutes.where((t) => t > n).length + 1,
          jusqua: toutes.where((t) => t >= n).length,
          total: toutes.length,
        ),
    ];
  }
}

class _Avis implements AvisService {
  @override
  Future<void> demander({
    required String restaurantId,
    required List<String> destinataireIds,
    required String message,
  }) async {}

  @override
  Future<void> repondre(
    String demandeId,
    ReponseAvis reponse, {
    String? mot,
  }) async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('les fiches presque vides', (tester) async {
    for (final cas in _cas) {
      final limite = GlobalKey();
      await tester.pumpWidget(
        OverflowBox(
          key: ValueKey(cas.nom),
          alignment: Alignment.topLeft,
          minWidth: _taille.width,
          maxWidth: _taille.width,
          minHeight: _taille.height,
          maxHeight: _taille.height,
          child: RepaintBoundary(
            key: limite,
            child: MediaQuery(
              data: const MediaQueryData(
                size: _taille,
                padding: EdgeInsets.only(top: 20),
              ),
              child: MaterialApp(
                theme: TablTheme.charte(),
                debugShowCheckedModeBanner: false,
                home: FournisseurServices(
                  services: ServicesSimules(
                    ficheRestaurant: _Fiche(
                      [...cas.moments, ...cas.visibles],
                      cas.autres,
                      anonyme: cas.anonyme,
                    ),
                  ),
                  child: FicheRestaurant(
                    nom: 'Chez Florimond',
                    sousTitre: 'Bistrot · Rue du Pot d\'Or 12, Liège',
                    restaurantId: cas.dansTabl ? 'r1' : null,
                    latitude: 50.64,
                    longitude: 5.57,
                    personnesReseauEtendu: cas.etendus,
                    souvenirService: _Souvenirs(cas.moments, cas.visibles),
                    abonnementService: const AbonnementServiceSimule(),
                    avisService: _Avis(),
                    onVoirSurLaCarte: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final fin = DateTime.now().add(const Duration(seconds: 5));
      while (DateTime.now().isBefore(fin)) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.runAsync(() async {
        final dessin =
            limite.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await dessin.toImage(pixelRatio: 2);
        final octets = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$_dossier/${cas.nom}.png',
        ).writeAsBytes(octets!.buffer.asUint8List());
      });
      debugPrint('CAPTURE:$_dossier/${cas.nom}.png');
    }
  });
}
