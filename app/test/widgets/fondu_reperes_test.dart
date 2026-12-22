import 'package:app/widgets/carte/fondu_reperes.dart';
import 'package:flutter_test/flutter_test.dart';

RepereVise _repere(String cle, {double x = 0, double force = 1}) => RepereVise(
  cle: cle,
  latitude: 50,
  longitude: 5,
  image: 'image-$cle',
  x: x,
  y: 0,
  ordre: 1,
  force: force,
  proprietes: {'cle': cle},
);

void main() {
  late FonduReperes fondu;
  setUp(() => fondu = FonduReperes());

  List<Map<String, Object?>> proprietes() => [
    for (final p in fondu.points()) p['properties']! as Map<String, Object?>,
  ];
  double opacite() => proprietes().first['o']! as double;
  void laisserPasser(int images) {
    for (var i = 0; i < images; i++) {
      fondu.avancer(24);
    }
  }

  test('un repère arrive peu à peu, puis plus rien ne bouge', () {
    fondu.viser([_repere('a')]);
    expect(opacite(), 0);
    expect(fondu.avancer(60), isTrue);
    expect(opacite(), inExclusiveRange(0, 1));
    laisserPasser(20);
    expect(opacite(), 1);
    expect(proprietes().first['t'], 1);
    expect(fondu.avancer(24), isFalse);
  });

  test('il s’en va peu à peu, puis disparaît', () {
    fondu.viser([_repere('a')]);
    laisserPasser(20);
    fondu.viser(const []);
    fondu.avancer(60);
    expect(opacite(), inExclusiveRange(0, 1));
    laisserPasser(20);
    expect(fondu.points(), isEmpty);
    expect(fondu.avancer(24), isFalse);
  });

  test('revenu avant d’avoir disparu, il reprend d’où il était', () {
    fondu.viser([_repere('a')]);
    laisserPasser(20);
    fondu.viser(const []);
    fondu.avancer(60);
    final pale = opacite();
    fondu.viser([_repere('a')]);
    fondu.avancer(24);
    expect(fondu.points(), hasLength(1));
    expect(opacite(), greaterThan(pale));
  });

  test('un petit déplacement glisse ; un grand s’efface et revient', () {
    fondu.viser([_repere('a')]);
    laisserPasser(20);
    fondu.viser([_repere('a', x: 10)]);
    fondu.avancer(24);
    expect(fondu.points(), hasLength(1));
    expect((proprietes().first['dec']! as List).first, inExclusiveRange(0, 10));
    laisserPasser(40);
    fondu.viser([_repere('a', x: 90)]);
    fondu.avancer(24);
    expect(fondu.points(), hasLength(2));
    laisserPasser(20);
    expect((proprietes().single['dec']! as List).first, 90);
  });

  test('passé au second plan, il pâlit sans sauter', () {
    fondu.viser([_repere('a')]);
    laisserPasser(20);
    fondu.viser([_repere('a', force: 0.62)]);
    fondu.avancer(24);
    expect(opacite(), inExclusiveRange(0.62, 1));
    laisserPasser(40);
    expect(opacite(), 0.62);
  });
}
