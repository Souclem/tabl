import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory racine;
  late BrouillonsLocaux principaux;
  final priseLe = DateTime(2026, 8, 19, 20);
  final telecharges = <String>[];

  Future<Uint8List> telecharger(String chemin) async {
    telecharges.add(chemin);
    return Uint8List.fromList(utf8.encode(chemin));
  }

  Future<PhotosEnModification> preparer() => PhotosEnModification.preparer(
    principaux,
    photos: const [PhotoPubliee('moi/1.jpg'), PhotoPubliee('moi/2.jpg')],
    telecharger: telecharger,
    priseLe: priseLe,
  );

  setUp(() {
    racine = Directory.systemTemp.createTempSync('photos_modif_test');
    principaux = BrouillonsLocaux(racine);
    telecharges.clear();
  });

  tearDown(() => racine.deleteSync(recursive: true));

  test('les photos publiées vont, dans leur ordre, dans un brouillon à '
      'part, jamais avec les brouillons', () async {
    final modif = await preparer();

    expect(telecharges, ['moi/1.jpg', 'moi/2.jpg']);
    final contenus = [
      for (final p in modif.brouillon.photos)
        utf8.decode(
          await modif.brouillons.octetsPhoto(modif.brouillon.id, p.id),
        ),
    ];
    expect(contenus, ['moi/1.jpg', 'moi/2.jpg']);
    expect(modif.brouillon.priseLe, priseLe);
    expect(await principaux.lister(), isEmpty);
  });

  test('rien de changé : rien à renvoyer', () async {
    final modif = await preparer();

    expect(await modif.ontChange(), isFalse);
    expect(await modif.photosChangees(), isNull);
  });

  test('retirée, ajoutée, déplacée : les publiées par leur chemin, les '
      'nouvelles par leur contenu, dans le nouvel ordre', () async {
    final modif = await preparer();
    final b = modif.brouillon;
    await modif.brouillons.supprimerPhoto(b.id, b.photos.last.id);
    final nouvelle = Uint8List.fromList([1, 2, 3]);
    final avecNouvelle = await modif.brouillons.ajouterPhoto(
      octets: nouvelle,
      priseLe: DateTime(2026, 12, 7),
      brouillonId: b.id,
    );
    await modif.brouillons.reordonnerPhotos(b.id, [
      for (final p in avecNouvelle.photos.reversed) p.id,
    ]);

    expect(await modif.ontChange(), isTrue);
    final photos = await modif.photosChangees();
    expect(photos, hasLength(2));
    expect((photos!.first as PhotoAjoutee).octets, nouvelle);
    expect(photos.last, const PhotoPubliee('moi/1.jpg'));
  });

  test('effacer ne laisse rien ; une modification interrompue est '
      'effacée à la suivante', () async {
    final interrompue = await preparer();
    final suivante = await preparer();

    expect(await suivante.brouillons.charger(interrompue.brouillon.id), isNull);
    await suivante.effacer();
    expect(await suivante.brouillons.lister(), isEmpty);
  });

  test('un moment sans photo : un brouillon vide', () async {
    final modif = await PhotosEnModification.preparer(
      principaux,
      photos: const [],
      telecharger: telecharger,
      priseLe: priseLe,
    );

    expect(modif.brouillon.photos, isEmpty);
    expect(telecharges, isEmpty);
    expect(await modif.photosChangees(), isNull);
  });
}
