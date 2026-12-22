import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

void main() {
  final maintenant = DateTime(2026, 10, 21, 18);

  test('rien en mémoire : tout est à signer, une seule fois chacun', () {
    final tri = MemoireLiens().trier('souvenirs', [
      'a.jpg',
      'b.jpg',
      'a.jpg',
    ], maintenant);

    expect(tri.connus, isEmpty);
    expect(tri.aSigner, ['a.jpg', 'b.jpg']);
  });

  test('un lien qui vaut encore assez est redonné tel quel', () {
    final memoire = MemoireLiens()
      ..retenir(
        'souvenirs',
        'a.jpg',
        'https://lien-a',
        maintenant.add(dureeLienSigne),
      );

    final tri = memoire.trier('souvenirs', ['a.jpg', 'b.jpg'], maintenant);

    expect(tri.connus, {'a.jpg': 'https://lien-a'});
    expect(tri.aSigner, ['b.jpg']);
  });

  test('une miniature absente n’est ni redonnée ni redemandée tant '
      'qu’elle vaut', () {
    final memoire = MemoireLiens()
      ..retenir(
        'souvenirs',
        'a.jpg-vignette.jpg',
        MemoireLiens.absent,
        maintenant.add(dureeLienSigne),
      );

    final tri = memoire.trier('souvenirs', ['a.jpg-vignette.jpg'], maintenant);

    expect(tri.connus, isEmpty);
    expect(tri.aSigner, isEmpty);
    final plusTard = memoire.trier('souvenirs', [
      'a.jpg-vignette.jpg',
    ], maintenant.add(const Duration(days: 5)));
    expect(plusTard.aSigner, ['a.jpg-vignette.jpg']);
  });

  test('un lien trop près de sa fin est resigné', () {
    final memoire = MemoireLiens()
      ..retenir(
        'souvenirs',
        'a.jpg',
        'https://lien-a',
        maintenant.add(margeLienSigne - const Duration(minutes: 1)),
      );

    final tri = memoire.trier('souvenirs', ['a.jpg'], maintenant);

    expect(tri.connus, isEmpty);
    expect(tri.aSigner, ['a.jpg']);
  });

  test('un même chemin dans un autre bucket n\'est pas le même lien', () {
    final memoire = MemoireLiens()
      ..retenir(
        'souvenirs',
        'a.jpg',
        'https://lien-a',
        maintenant.add(dureeLienSigne),
      );

    final tri = memoire.trier('instants', ['a.jpg'], maintenant);

    expect(tri.aSigner, ['a.jpg']);
  });

  test('vider oublie tout', () {
    final memoire = MemoireLiens()
      ..retenir(
        'souvenirs',
        'a.jpg',
        'https://lien-a',
        maintenant.add(dureeLienSigne),
      )
      ..vider();

    expect(memoire.trier('souvenirs', ['a.jpg'], maintenant).aSigner, [
      'a.jpg',
    ]);
  });

  group('sur le téléphone', () {
    late Directory dossier;
    MemoireLiens memoire() => MemoireLiens(dossier: () async => dossier);
    List<String> aSigner(MemoireLiens m, [DateTime? quand]) =>
        m.trier('souvenirs', ['a.jpg'], quand ?? maintenant).aSigner;

    setUp(() => dossier = Directory.systemTemp.createTempSync('tabl_liens'));
    tearDown(() {
      if (dossier.existsSync()) dossier.deleteSync(recursive: true);
    });

    Future<void> signer(MemoireLiens m, String compte) async {
      await m.pour(compte);
      m
        ..retenir(
          'souvenirs',
          'a.jpg',
          'https://lien-a',
          maintenant.add(dureeLienSigne),
        )
        ..enregistrer(maintenant);
      await m.ecrituresFinies();
    }

    test('un lien signé hier sert encore au lancement suivant', () async {
      await signer(memoire(), 'lea');

      final apres = memoire();
      await apres.pour('lea');
      final tri = apres.trier('souvenirs', [
        'a.jpg',
      ], maintenant.add(const Duration(days: 1)));
      expect(tri.connus, {'a.jpg': 'https://lien-a'});
      expect(tri.aSigner, isEmpty);
    });

    test('il est resigné quand il approche de sa fin', () async {
      await signer(memoire(), 'lea');

      final apres = memoire();
      await apres.pour('lea');
      expect(aSigner(apres, maintenant.add(const Duration(days: 5))), [
        'a.jpg',
      ]);
    });

    test('un autre compte n’en trouve aucun', () async {
      await signer(memoire(), 'lea');

      final apres = memoire();
      await apres.pour('tom');
      expect(aSigner(apres), ['a.jpg']);
    });

    test('changer de compte sans quitter l’app repart de zéro', () async {
      final m = memoire();
      await signer(m, 'lea');
      await m.pour('tom');
      expect(aSigner(m), ['a.jpg']);
    });

    test('à la déconnexion, rien ne reste, même signé juste avant', () async {
      final m = memoire();
      await m.pour('lea');
      m
        ..retenir(
          'souvenirs',
          'a.jpg',
          'https://lien-a',
          maintenant.add(dureeLienSigne),
        )
        ..enregistrer(maintenant);
      await m.toutEffacer();
      expect(dossier.existsSync(), isFalse);
      expect(aSigner(m), ['a.jpg']);
    });

    test('un fichier abîmé compte comme vide', () async {
      File('${dossier.path}/liens.json').writeAsStringSync('{"de": "lea", ');
      final m = memoire();
      await m.pour('lea');
      expect(aSigner(m), ['a.jpg']);
    });

    test('seuls les derniers signés sont gardés', () async {
      final m = memoire();
      await m.pour('lea');
      for (var i = 0; i < MemoireLiens.maxSurDisque + 5; i++) {
        m.retenir('souvenirs', '$i.jpg', 'l$i', maintenant.add(dureeLienSigne));
      }
      m.enregistrer(maintenant);
      await m.ecrituresFinies();

      final apres = memoire();
      await apres.pour('lea');
      final tri = apres.trier('souvenirs', [
        '0.jpg',
        '${MemoireLiens.maxSurDisque + 4}.jpg',
      ], maintenant);
      expect(tri.aSigner, ['0.jpg']);
    });
  });
}
