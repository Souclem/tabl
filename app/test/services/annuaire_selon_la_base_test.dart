import 'dart:async';

import 'package:app/services/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

/// Un annuaire qui dit d'où il vient : ce qu'il trouve porte son nom.
class _Annuaire extends RechercheLieuServiceSimule
    implements AnnuaireRestaurants {
  const _Annuaire(this.source);

  @override
  final SourceAnnuaire source;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => [LieuRestaurant(nom: source.name, ville: 'Liège')];

  @override
  Future<String> idPour(LieuRestaurant lieu) async => '${source.name}-id';
}

/// L'interrupteur de la base : ses réponses, une par lecture (la
/// dernière se répète) ; `null` : pas de réponse.
class _Interrupteur implements InterrupteurAnnuaire {
  _Interrupteur(this.reponses);

  final List<FutureOr<SourceAnnuaire?>> reponses;
  int lectures = 0;

  @override
  Future<SourceAnnuaire?> lire() async {
    final i = lectures < reponses.length ? lectures : reponses.length - 1;
    lectures++;
    return reponses[i];
  }
}

class _Memoire implements MemoireAnnuaire {
  _Memoire([this.valeur]);

  SourceAnnuaire? valeur;

  @override
  Future<SourceAnnuaire?> lire() async => valeur;

  @override
  Future<void> retenir(SourceAnnuaire source) async => valeur = source;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final crees = <SourceAnnuaire>[];
  setUp(crees.clear);

  Future<AnnuaireSelonLaBase> ouvrir(
    _Interrupteur interrupteur,
    _Memoire memoire,
  ) async {
    final annuaire = await AnnuaireSelonLaBase.ouvrir(
      interrupteur: interrupteur,
      memoire: memoire,
      creer: (source) {
        crees.add(source);
        return _Annuaire(source);
      },
    );
    addTearDown(annuaire.arreter);
    return annuaire;
  }

  Future<String> trouve(AnnuaireRestaurants annuaire) async =>
      (await annuaire.rechercher('bibo')).single.nom;

  test('la première fois : Foursquare tout de suite, puis le monde de la '
      'base, retenu sur le téléphone', () async {
    final reponse = Completer<SourceAnnuaire?>();
    final memoire = _Memoire();
    final annuaire = await ouvrir(_Interrupteur([reponse.future]), memoire);
    expect(annuaire.source, SourceAnnuaire.foursquare);
    expect(await trouve(annuaire), 'foursquare');

    reponse.complete(SourceAnnuaire.google);
    await pumpEventQueue();
    expect(annuaire.source, SourceAnnuaire.google);
    expect(await trouve(annuaire), 'google');
    expect(
      await annuaire.idPour(const LieuRestaurant(nom: 'X', ville: '')),
      'google-id',
    );
    expect(memoire.valeur, SourceAnnuaire.google);
  });

  test('le dernier monde connu, sans attendre ; la base muette n’y change '
      'rien', () async {
    final memoire = _Memoire(SourceAnnuaire.google);
    final annuaire = await ouvrir(_Interrupteur([null]), memoire);
    await pumpEventQueue();
    expect(annuaire.source, SourceAnnuaire.google);
    expect(crees, [SourceAnnuaire.google]);
    expect(memoire.valeur, SourceAnnuaire.google);
  });

  test('le même monde : l’annuaire n’est pas recréé', () async {
    final annuaire = await ouvrir(
      _Interrupteur([SourceAnnuaire.foursquare]),
      _Memoire(SourceAnnuaire.foursquare),
    );
    await annuaire.relire();
    await pumpEventQueue();
    expect(crees, [SourceAnnuaire.foursquare]);
  });

  test(
    'basculé pendant que l’app tourne : relu au retour au premier plan',
    () async {
      final interrupteur = _Interrupteur([
        SourceAnnuaire.foursquare,
        SourceAnnuaire.google,
      ]);
      final annuaire = await ouvrir(interrupteur, _Memoire());
      await pumpEventQueue();
      expect(annuaire.source, SourceAnnuaire.foursquare);

      annuaire.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(interrupteur.lectures, 2);
      expect(annuaire.source, SourceAnnuaire.google);
      expect(await trouve(annuaire), 'google');
    },
  );
}
