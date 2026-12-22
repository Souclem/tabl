import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

const _arthur = PersonnePresente(id: 'a', pseudo: 'Arthur');
const _moi = PersonnePresente(id: 'm', pseudo: 'clem', estMoi: true);

SouvenirFeed _moment(
  String id,
  DateTime date, {
  String restaurant = 'Bibo',
  String ville = 'Liège',
  String moment = 'soir',
  Emotion? emotion,
  String? photo,
  List<String> autresPhotos = const [],
  List<PersonnePresente> presents = const [],
  List<String> categories = const [],
  bool jourConnu = true,
}) => SouvenirFeed(
  id: id,
  photoUrl: photo,
  autresPhotosUrls: autresPhotos,
  legende: null,
  restaurantNom: restaurant,
  ville: ville,
  moment: moment,
  dateVisite: date,
  auteurPseudo: 'clem',
  nombreReactions: 0,
  nombreCommentaires: 0,
  emotion: emotion,
  presents: presents,
  categories: categories,
  restaurantId: restaurant,
  jourConnu: jourConnu,
);

void main() {
  test('plusieurs photos : la principale et au moins une autre', () {
    final jour = DateTime(2026, 10, 3);
    expect(aPlusieursPhotos(_moment('1', jour, photo: 'a')), isFalse);
    expect(
      aPlusieursPhotos(_moment('2', jour, photo: 'a', autresPhotos: ['b'])),
      isTrue,
    );
    // Sans principale lisible, une seule photo reste : rien à faire défiler.
    expect(aPlusieursPhotos(_moment('3', jour, autresPhotos: ['b'])), isFalse);
  });

  group('journal', () {
    test('album : une seule grille, la période de chaque rangée de trois', () {
      final album = albumProfil([
        _moment('1', DateTime(2026, 10, 16)),
        _moment('2', DateTime(2026, 6, 2)),
        _moment('3', DateTime(2026, 10, 2)),
        _moment('4', DateTime(2026, 8, 20)),
        _moment('5', DateTime(2025, 12, 2)),
        _moment('6', DateTime(2026, 1, 9)),
        _moment('7', DateTime(2025, 3, 1)),
      ]);

      expect(album.souvenirs.map((s) => s.id), [
        '1',
        '3',
        '4',
        '2',
        '6',
        '5',
        '7',
      ]);
      expect(album.periodes, [
        'Août – octobre 2026',
        'Décembre 2025 – juin 2026',
        'Mars 2025',
      ]);
    });

    test('période : un mois, plusieurs mois, deux années', () {
      expect(
        periode([DateTime(2026, 10, 2), DateTime(2026, 10, 30)]),
        'Octobre 2026',
      );
      expect(
        periode([DateTime(2026, 8), DateTime(2026, 6)]),
        'Juin – août 2026',
      );
      expect(
        periode([DateTime(2026, 1), DateTime(2025, 12)]),
        'Décembre 2025 – janvier 2026',
      );
    });

    test('détails d\'un moment agrandi', () {
      final s = _moment('1', DateTime(2026, 10, 16), presents: [_arthur, _moi]);
      expect(detailsMoment(s), 'Liège · 16 octobre 2026 · Dîner');
      expect(avecQuiMoment(s), 'avec Arthur et toi');
      expect(avecQuiMoment(_moment('2', DateTime(2026))), isNull);
    });

    test('un souvenir sans son jour se lit au mois', () {
      final s = _moment('1', DateTime(2023, 3), moment: '', jourConnu: false);
      expect(detailsMoment(s), 'Liège · mars 2023');
    });
  });

  group('à deux', () {
    test('ses moments où je suis et les miens où il est, sans doublon', () {
      final duo = duoAvec(
        sesMoments: [
          _moment('1', DateTime(2026, 10, 16), presents: [_moi]),
          _moment('2', DateTime(2026, 9, 1)),
        ],
        mesMomentsAvecLui: [
          _moment('3', DateTime(2025, 3, 15), restaurant: 'Kumo'),
        ],
      )!;
      expect(duo.souvenirs.map((s) => s.id), ['1', '3']);
      expect(duo.depuis, 'À table ensemble depuis mars 2025');
      expect(
        duo.resume,
        '2 moments ensemble, dans 2 adresses. Le dernier : Bibo, le 16 '
        'octobre.',
      );
    });

    test('un moment publié sans restaurant compte parmi les moments, '
        'jamais parmi les adresses', () {
      final duo = duoAvec(
        sesMoments: [
          _moment('1', DateTime(2026, 10, 16), restaurant: '', ville: ''),
          _moment('2', DateTime(2026, 10, 2), presents: [_moi]),
        ],
        mesMomentsAvecLui: [
          _moment('3', DateTime(2026, 11, 1), restaurant: '', ville: ''),
        ],
      )!;
      expect(
        duo.resume,
        '2 moments ensemble, dans 1 adresse. Le dernier : Bibo, le 2 '
        'octobre.',
      );

      final sansAdresse = duoAvec(
        sesMoments: const [],
        mesMomentsAvecLui: [
          _moment('3', DateTime(2026, 11, 1), restaurant: '', ville: ''),
        ],
      )!;
      expect(sansAdresse.resume, '1 moment ensemble.');
    });

    test('rien de partagé : pas de carte', () {
      expect(
        duoAvec(
          sesMoments: [_moment('1', DateTime(2026))],
          mesMomentsAvecLui: const [],
        ),
        isNull,
      );
    });
  });
}
