import 'dart:convert';
import 'dart:io';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

SouvenirFeed _moment(String id, {String? restaurantId, int reactions = 0}) =>
    SouvenirFeed(
      id: id,
      photoUrl: 'https://photos/$id.jpg',
      legende: 'Onze petites assiettes.',
      restaurantNom: 'Bibo',
      ville: 'Liège',
      moment: 'soir',
      dateVisite: DateTime(2026, 11, 20),
      auteurPseudo: 'lea',
      nombreReactions: reactions,
      nombreCommentaires: 1,
      restaurantId: restaurantId,
    );

void main() {
  late Directory dossier;
  var maintenant = DateTime(2026, 11, 25, 12);
  String? moi = 'moi';

  setUp(() {
    dossier = Directory.systemTemp.createTempSync('memoire_moments');
    maintenant = DateTime(2026, 11, 25, 12);
    moi = 'moi';
  });
  tearDown(() {
    if (dossier.existsSync()) dossier.deleteSync(recursive: true);
  });

  MemoireMoments memoire({int recentes = 10}) => MemoireMoments(
    moi: () => moi,
    dossier: () async => dossier,
    recentes: recentes,
    maintenant: () => maintenant,
  );

  test('un moment complet survit au disque', () {
    final complet = SouvenirFeed(
      id: 's1',
      auteurId: 'lea-id',
      photoUrl: 'https://photos/1.jpg',
      legende: 'Le meilleur cappuccino.',
      restaurantNom: 'Le Comptoir',
      ville: 'Liège',
      moment: 'midi',
      dateVisite: DateTime(2026, 3, 1),
      auteurPseudo: 'lea',
      nombreReactions: 3,
      maReaction: '🔥',
      reactionsParEmoji: const {'🔥': 2, '😋': 1},
      nombreCommentaires: 2,
      emotion: Emotion.coupDeCoeur,
      premieresReactions: const [
        PersonneQuiAime(pseudo: 'hugo', photoUrl: 'h.jpg', suivie: true),
      ],
      monVisage: const PersonneQuiAime(pseudo: 'moi'),
      presents: const [PersonnePresente(id: 'p1', pseudo: 'tom', estMoi: true)],
      categories: const ['Café'],
      impressions: const ['Service · Attentionné'],
      estAMoi: true,
      audienceRestreinte: true,
      restaurantId: 'r1',
      estEnvie: true,
      auteurPhotoUrl: 'lea.jpg',
      autresPhotosUrls: const ['2.jpg', '3.jpg'],
      jourConnu: false,
      lieuPersonnel: true,
      hoteId: 'h1',
      hotePseudo: 'emma',
      hotePhotoUrl: 'emma.jpg',
      jeSuisLHote: true,
      recetteTexte: 'Lait entier.',
      recettePhotosUrls: const ['recette-0.jpg', 'recette-1.jpg'],
      notes: const {'cuisine': 5, 'plat:Tiramisu': 4},
      rangVisite: 2,
      derniersCommentaires: [
        Commentaire(
          id: 'c1',
          texte: 'Il faut qu’on y aille !',
          creeLe: DateTime(2026, 11, 24, 18, 30),
          auteurPseudo: 'tom',
          auteurId: 'tom-id',
          auteurPhotoUrl: 'tom.jpg',
          estLeMien: false,
          nombreJaime: 1,
          jaiAime: true,
        ),
      ],
    );
    final relu = souvenirDepuisJson(_allerRetour(souvenirVersJson(complet)));
    expect(souvenirVersJson(relu), souvenirVersJson(complet));
  });

  test(
    'rien de connu : null ; une lecture retenue revient, en copie',
    () async {
      final m = memoire();
      expect(await m.dejaVu(VueMoments.feed), isNull);
      m.retenir(VueMoments.feed, [_moment('a'), _moment('b')]);
      final vu = (await m.dejaVu(VueMoments.feed))!;
      expect([for (final s in vu) s.id], ['a', 'b']);
      // L'écran peut changer sa liste sans toucher à la mémoire.
      vu.removeAt(0);
      expect((await m.dejaVu(VueMoments.feed))!.length, 2);
    },
  );

  test('le Feed et mon profil restent sur le disque, pour ce compte '
      'seulement', () async {
    final m = memoire()
      ..retenir(VueMoments.feed, [_moment('a')])
      ..retenir(VueMoments.de('moi'), [_moment('b')])
      ..retenir(VueMoments.de('lea'), [_moment('c')]);
    await m.ecrituresFinies();

    final apresRelance = memoire();
    expect(
      [for (final s in (await apresRelance.dejaVu(VueMoments.feed))!) s.id],
      ['a'],
    );
    expect((await apresRelance.dejaVu(VueMoments.de('moi')))!.single.id, 'b');
    // Le profil d'un autre : en mémoire seulement.
    expect(await apresRelance.dejaVu(VueMoments.de('lea')), isNull);

    moi = 'autre';
    expect(await memoire().dejaVu(VueMoments.feed), isNull);
  });

  test('trop vieille (les liens des photos expireraient) : oubliée', () async {
    final m = memoire()..retenir(VueMoments.feed, [_moment('a')]);
    await m.ecrituresFinies();
    maintenant = maintenant.add(margeLienSigne);
    expect(await m.dejaVu(VueMoments.feed), isNull);
    expect(await memoire().dejaVu(VueMoments.feed), isNull);
  });

  test('un fichier d\'un autre format compte comme vide', () async {
    final fichier = File('${dossier.path}/moi/feed.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"format": 0, "de": "moi", "moments": []}');
    expect(fichier.existsSync(), isTrue);
    expect(await memoire().dejaVu(VueMoments.feed), isNull);
    fichier.writeAsStringSync('pas du JSON');
    expect(await memoire().dejaVu(VueMoments.feed), isNull);
  });

  test('les vues récentes : la plus ancienne part, le Feed reste', () async {
    final m = memoire(recentes: 2)
      ..retenir(VueMoments.feed, [_moment('f')])
      ..retenir(VueMoments.restaurant('r1'), [_moment('1')])
      ..retenir(VueMoments.de('lea'), [_moment('2')])
      ..retenir(VueMoments.restaurant('r3'), [_moment('3')]);
    expect(await m.dejaVu(VueMoments.restaurant('r1')), isNull);
    expect(await m.dejaVu(VueMoments.de('lea')), isNotNull);
    expect(await m.dejaVu(VueMoments.restaurant('r3')), isNotNull);
    expect(await m.dejaVu(VueMoments.feed), isNotNull);
  });

  test('retoucher change un moment partout, jusque sur le disque', () async {
    final m = memoire()
      ..retenir(VueMoments.feed, [_moment('a'), _moment('b')])
      ..retenir(VueMoments.de('lea'), [_moment('a')]);
    // Supprimé :
    m.retoucher((s) => s.id == 'a' ? null : s);
    expect([for (final s in (await m.dejaVu(VueMoments.feed))!) s.id], ['b']);
    expect(await m.dejaVu(VueMoments.de('lea')), isEmpty);
    // Une réaction :
    m.retoucher((s) => s.id == 'b' ? s.avecReaction('😋') : s);
    await m.ecrituresFinies();
    final relu = (await memoire().dejaVu(VueMoments.feed))!.single;
    expect((relu.maReaction, relu.nombreReactions), ('😋', 1));
    expect(relu.reactionsParEmoji, {'😋': 1});
  });

  test("une liste gardée avant les émojis : un j'aime y devient 😍", () {
    final json = souvenirVersJson(_moment('a', reactions: 2))
      ..remove('maReaction')
      ..remove('reactionsParEmoji')
      ..['jaiReagi'] = true;
    final relu = souvenirDepuisJson(_allerRetour(json));
    expect(relu.maReaction, emojiReactionParDefaut);
    expect(relu.emojisAffiches, [emojiReactionParDefaut]);
  });

  test('oublierSi : la vue qui montre ce moment se relira', () async {
    final m = memoire()
      ..retenir(VueMoments.feed, [_moment('a', restaurantId: 'r1')])
      ..retenir(VueMoments.de('lea'), [_moment('b')]);
    m.oublierSi((s) => s.restaurantId == 'r1');
    await m.ecrituresFinies();
    expect(await m.dejaVu(VueMoments.feed), isNull);
    expect(await memoire().dejaVu(VueMoments.feed), isNull);
    expect(await m.dejaVu(VueMoments.de('lea')), isNotNull);
  });

  test(
    'oublierTout efface aussi le disque, même pendant une écriture',
    () async {
      final m = memoire()..retenir(VueMoments.feed, [_moment('a')]);
      await m.oublierTout();
      expect(await m.dejaVu(VueMoments.feed), isNull);
      expect(await memoire().dejaVu(VueMoments.feed), isNull);
      expect(dossier.existsSync(), isFalse);
    },
  );

  test('personne de connecté : rien n\'est gardé', () async {
    moi = null;
    final m = memoire()..retenir(VueMoments.feed, [_moment('a')]);
    expect(await m.dejaVu(VueMoments.feed), isNull);
  });
}

/// Passe par l'encodage JSON, comme l'écriture puis la lecture du disque.
Map<String, dynamic> _allerRetour(Map<String, Object?> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
