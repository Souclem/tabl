import 'dart:async';
import 'dart:ui';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _de = Locale('de');
const _it = Locale('it');

/// La table `preferences`, en mémoire : une langue par compte.
class _Compte implements LangueDuCompte {
  _Compte({this.id, Map<String, Locale?>? langues}) : langues = {...?langues};

  @override
  String? id;
  final Map<String, Locale?> langues;
  bool horsLigne = false;
  final _sessions = StreamController<void>.broadcast(sync: true);

  Future<void> connecter(String compte) async {
    id = compte;
    _sessions.add(null);
    await pumpEventQueue();
  }

  @override
  Stream<void> get sessions => _sessions.stream;

  @override
  Future<Locale?> lire() async =>
      horsLigne ? throw Exception('hors ligne') : langues[id];

  @override
  Future<void> ecrire(Locale? langue) async {
    if (horsLigne) throw Exception('hors ligne');
    langues[id!] = langue;
  }
}

/// La langue choisie suit le compte, avec une copie sur l'appareil.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final memoire = MemoireLanguePreferences();
  Future<LangueChoisie> ouvrir(_Compte compte) =>
      LangueChoisie.ouvrir(memoire: memoire, compte: compte);

  test('rien de choisi : celle du téléphone', () async {
    expect((await ouvrir(_Compte())).value, isNull);
  });

  test('choisie dans les Réglages : gardée au compte et sur l\'appareil, '
      'l\'app se rouvre avec', () async {
    final compte = _Compte(id: 'emma');
    await (await ouvrir(compte)).choisir(_de);
    expect(compte.langues, {'emma': _de});
    expect(await memoire.lire(), (langue: _de, aEnvoyerPour: null));
    expect((await ouvrir(compte)).value, _de);
  });

  test('choisie sur un autre téléphone : la connexion la retrouve', () async {
    final compte = _Compte(langues: {'emma': _it});
    final langue = await ouvrir(compte);
    expect(langue.value, isNull);
    await compte.connecter('emma');
    expect(langue.value, _it);
    expect((await memoire.lire()).langue, _it);
  });

  test('un autre compte sur ce téléphone a la sienne, ou celle du '
      'téléphone', () async {
    final compte = _Compte(id: 'emma', langues: {'tom': _it});
    final langue = await ouvrir(compte);
    await langue.choisir(_de);
    await compte.connecter('tom');
    expect(langue.value, _it);
    await compte.connecter('lea');
    expect(langue.value, isNull);
    expect(compte.langues, {'emma': _de, 'tom': _it});
  });

  test('hors ligne : le choix vaut ici, et part à la session suivante au '
      'lieu d\'être écrasé', () async {
    final compte = _Compte(id: 'emma', langues: {'emma': _it})
      ..horsLigne = true;
    final langue = await ouvrir(compte);
    await langue.choisir(_de);
    expect(langue.value, _de);
    expect(await memoire.lire(), (langue: _de, aEnvoyerPour: 'emma'));

    compte.horsLigne = false;
    await compte.connecter('emma');
    expect(langue.value, _de);
    expect(compte.langues, {'emma': _de});
    expect((await memoire.lire()).aEnvoyerPour, isNull);
  });

  test('jamais le choix en attente de l\'un pour l\'autre', () async {
    final compte = _Compte(id: 'emma', langues: {'tom': _it})..horsLigne = true;
    final langue = await ouvrir(compte);
    await langue.choisir(_de);
    compte.horsLigne = false;
    await compte.connecter('tom');
    expect(langue.value, _it);
    expect(compte.langues, {'tom': _it});
  });

  test('la base ne répond pas : celle de l\'appareil reste', () async {
    await memoire.ecrire(_de);
    final compte = _Compte()..horsLigne = true;
    final langue = await ouvrir(compte);
    await compte.connecter('emma');
    expect(langue.value, _de);
  });

  test('une langue que cette version ne parle pas : celle du '
      'téléphone', () async {
    SharedPreferences.setMockInitialValues({'langue': 'xx'});
    expect((await ouvrir(_Compte())).value, isNull);
  });
}
