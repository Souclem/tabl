import 'dart:async';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Les lieux de l'Explorer, comme la base les rendrait ; chaque appel à
/// [lieuxReseau] peut être retenu ([retenir]) pour simuler une réponse
/// lente, ou refusé ([refuser]).
class _Carte implements CarteService {
  _Carte(this.lieux);

  List<LieuCarte> lieux;
  bool refuser = false;
  bool refuserEnvie = false;
  final List<ModeExplorer> modes = [];
  final List<Set<String>> photosDemandees = [];
  final List<({String id, bool envie})> envies = [];

  /// Retenues : la réponse n'arrive qu'en complétant le Completer.
  final List<Completer<List<LieuCarte>>> retenues = [];
  bool retenir = false;

  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = 500,
  }) async {
    modes.add(mode);
    if (refuser) throw Exception('réseau');
    if (retenir) {
      final c = Completer<List<LieuCarte>>();
      retenues.add(c);
      return c.future;
    }
    return lieux;
  }

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async {
    photosDemandees.add(chemins.toSet());
    return {for (final c in chemins) c: 'https://photo/$c'};
  }

  @override
  Future<String> idRestaurant(LieuCarte lieu) async => lieu.cle;

  @override
  Future<void> basculerEnvie(String restaurantId, {required bool envie}) async {
    if (refuserEnvie) throw Exception('réseau');
    envies.add((id: restaurantId, envie: envie));
  }

  @override
  Future<LieuCarte?> lieuDuRestaurant(String restaurantId) async => null;
}

/// Trois adresses à Liège, d'ouest en est, et une à Bruxelles.
LieuCarte _lieu(String id, double longitude, {double latitude = 50.64}) =>
    LieuCarte(
      restaurantId: id,
      nom: id,
      ville: 'Liège',
      latitude: latitude,
      longitude: longitude,
      amis: 1,
      cheminPhoto: 'photos/$id.jpg',
    );

final _a = _lieu('a', 5.560);
final _b = _lieu('b', 5.565);
final _c = _lieu('c', 5.580);
final _bruxelles = _lieu('bxl', 4.35, latitude: 50.85);

const _liege = ZoneCarte(sud: 50.6, ouest: 5.5, nord: 50.7, est: 5.7);

void main() {
  late _Carte carte;
  late Explorateur explo;

  setUp(() {
    carte = _Carte([_a, _b, _c, _bruxelles]);
    explo = Explorateur(carte: carte, delaiFermeture: Duration.zero);
  });
  tearDown(() => explo.dispose());

  Future<void> regarderLiege() async {
    await explo.charger();
    explo.voirZone(_liege, 13);
  }

  group('charger', () {
    test('les lieux arrivent ; la liste montre ceux de la zone', () async {
      expect(explo.messageVide, 'Chargement…');
      expect(await explo.charger(), isTrue);
      explo.voirZone(_liege, 13);

      expect(explo.lieux, hasLength(4));
      expect(explo.lieuxVisibles.map((l) => l.cle), ['a', 'b', 'c']);
      expect(explo.lieuxAilleurs.map((l) => l.cle), ['bxl']);
      expect(explo.messageVide, isNull);
    });

    test('rien dans la zone, mais ailleurs : on le dit, et on propose ses '
        'villes', () async {
      await explo.charger();
      explo.voirZone(
        const ZoneCarte(sud: 10, ouest: 10, nord: 11, est: 11),
        13,
      );
      expect(explo.enAvant, isNull);
      expect(explo.messageVide, explo.compte(0));
      expect(explo.rienIciMaisAilleurs, isTrue);
    });

    test(
      'une réponse arrivée après une demande plus récente est ignorée',
      () async {
        carte.retenir = true;
        final premiere = explo.charger();
        final seconde = explo.charger();
        carte.retenues[1].complete([_a]);
        await seconde;
        carte.retenues[0].complete([_a, _b, _c]);
        await premiere;

        expect(explo.lieux.map((l) => l.cle), ['a']);
        expect(explo.chargement, isFalse);
      },
    );

    test('les débuts : personne de suivi n\'a partagé d\'adresse', () async {
      expect(explo.debuts, isFalse, reason: 'pas avant le premier chargement');
      carte.lieux = const [];
      await explo.charger();
      expect(explo.debuts, isTrue);
      await explo.appliquerFiltres(const FiltresCarte(coupsDeCoeur: true));
      expect(explo.debuts, isFalse, reason: 'un filtre : la liste le dit');
    });

    test('des adresses : pas les débuts', () async {
      await explo.charger();
      expect(explo.debuts, isFalse);
    });

    test('la base refuse : faux, et la liste le dit', () async {
      carte.refuser = true;
      expect(await explo.charger(), isFalse);
      expect(explo.enErreur, isTrue);
      expect(explo.messageVide, "Les adresses n'ont pas pu être chargées");
    });

    test('le lieu ouvert se met à jour, ou se ferme s\'il a disparu', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      carte.lieux = [_b, _c];
      await explo.charger();
      expect(explo.selection, isNull);
    });
  });

  group('l\'adresse en avant et la liste', () {
    test('au départ : la première du tri, la liste entrouverte', () async {
      await regarderLiege();
      expect(explo.cran, CranListe.entrouverte);
      expect(explo.enAvant?.cle, explo.lieuxListe.first.cle);
      expect(explo.autres.map((l) => l.cle), [
        for (final l in explo.lieuxListe.skip(1)) l.cle,
      ]);
    });

    test('toucher un lieu de la carte le met en avant, liste entrouverte, '
        'et le rend pour y amener la caméra', () async {
      await regarderLiege();
      explo.choisirCran(CranListe.repliee);
      final lieu = explo.toucherLieu('c');
      expect(lieu?.cle, 'c');
      expect(explo.enAvant?.cle, 'c');
      expect(explo.cran, CranListe.entrouverte);
      expect(explo.autres.map((l) => l.cle), isNot(contains('c')));
    });

    test('un lieu disparu ne s\'ouvre pas', () async {
      await regarderLiege();
      expect(explo.toucherLieu('inconnu'), isNull);
      expect(explo.selection, isNull);
    });

    test('toucher une tuile la fait monter en tête ; la liste reste '
        'ouverte', () async {
      await regarderLiege();
      explo.choisirCran(CranListe.ouverte);
      explo.choisirDansListe('c');
      expect(explo.enAvant?.cle, 'c');
      expect(explo.cran, CranListe.ouverte);
      // L'ancienne rejoint les autres.
      expect(explo.autres.first.cle, explo.lieuxListe.first.cle);
    });

    test(
      'glisser passe à la voisine dans l\'ordre du tri, et boucle',
      () async {
        await regarderLiege();
        final ordre = [for (final l in explo.lieuxListe) l.cle];
        expect(ordre.length, greaterThan(2));
        expect(explo.glisser(1)?.cle, ordre[1]);
        expect(explo.enAvant?.cle, ordre[1]);
        explo.choisirCran(CranListe.ouverte);
        expect(explo.glisser(-1)?.cle, ordre[0]);
        expect(explo.cran, CranListe.ouverte);
        // Avant la première, la dernière ; après la dernière, la première.
        expect(explo.glisser(-1)?.cle, ordre.last);
        expect(explo.glisser(1)?.cle, ordre.first);
      },
    );

    test('un tap sur la carte replie la liste un instant plus tard, et '
        'l\'adresse en avant redevient la plus pertinente', () async {
      await regarderLiege();
      explo.toucherLieu('c');
      explo.toucherCarte();
      expect(explo.enAvant?.cle, 'c');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(explo.selection, isNull);
      expect(explo.cran, CranListe.repliee);
      expect(explo.enAvant?.cle, explo.lieuxListe.first.cle);
    });

    test('un tap sur la carte suivi d\'un tap sur un lieu : le lieu reste '
        'en avant', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      explo.toucherCarte();
      explo.toucherLieu('c');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(explo.selection?.cle, 'c');
      expect(explo.cran, CranListe.entrouverte);
    });

    test(
      'glisser la liste à un autre cran garde l\'adresse en avant',
      () async {
        await regarderLiege();
        explo.toucherLieu('b');
        explo.choisirCran(CranListe.repliee);
        expect(explo.enAvant?.cle, 'b');
      },
    );

    test('la photo de l\'adresse en avant est signée, pour sa fiche', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      await Future<void>.delayed(Duration.zero);
      expect(explo.photo(_a), 'https://photo/photos/a.jpg');
    });
  });

  group('envie', () {
    test('optimiste : le lieu et l\'adresse en avant changent tout de '
        'suite', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      final envie = explo.basculerEnvie(explo.selection!);
      expect(explo.selection!.estEnvie, isTrue);
      expect(explo.lieux.first.estEnvie, isTrue);
      expect(await envie, isTrue);
      expect(carte.envies, [(id: 'a', envie: true)]);
    });

    test('refusée par la base : tout revient, et rien n\'est rendu', () async {
      await regarderLiege();
      explo.toucherLieu('a');
      carte.refuserEnvie = true;
      expect(await explo.basculerEnvie(explo.selection!), isNull);
      expect(explo.selection!.estEnvie, isFalse);
      expect(explo.lieux.first.estEnvie, isFalse);
    });
  });

  test(
    'changer de mode oublie le lieu touché et recharge les lieux du mode',
    () async {
      await regarderLiege();
      explo.toucherLieu('a');
      await explo.choisirMode(ModeExplorer.maCarte);
      expect(explo.selection, isNull);
      expect(carte.modes.last, ModeExplorer.maCarte);
    },
  );

  test('de Mes adresses à la Constellation : les mêmes lieux, rien à '
      'recharger', () async {
    await regarderLiege();
    await explo.choisirMode(ModeExplorer.mesAdresses);
    final demandes = carte.modes.length;
    final lieux = explo.lieux;
    await explo.choisirMode(ModeExplorer.maCarte);
    expect(carte.modes.length, demandes);
    expect(explo.lieux, same(lieux));
    expect(explo.mode, ModeExplorer.maCarte);
  });

  test('d\'autres filtres oublient le lieu touché et rechargent', () async {
    await regarderLiege();
    explo.toucherLieu('a');
    await explo.appliquerFiltres(const FiltresCarte(coupsDeCoeur: true));
    expect(explo.selection, isNull);
    expect(explo.filtres.coupsDeCoeur, isTrue);
    expect(explo.rienDuTout, contains('ces filtres'));
  });
}
