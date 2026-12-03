import 'package:flutter/widgets.dart';

/// Les icônes d'un restaurant sur la carte.
enum IconeApercu { proposer, itineraire, garder, gardee }

/// Une icône de l'aperçu d'un restaurant, dessinée comme dans sa maquette :
/// les contours de Material Symbols Rounded (graisse 300 ; Google, licence
/// Apache 2.0), dans un carré de 960 unités.
class TablIconeApercu extends StatelessWidget {
  const TablIconeApercu(
    this.icone, {
    super.key,
    required this.taille,
    required this.couleur,
  });

  final IconeApercu icone;
  final double taille;
  final Color couleur;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(taille), painter: _Trace(icone, couleur));
}

class _Trace extends CustomPainter {
  const _Trace(this.icone, this.couleur);

  final IconeApercu icone;
  final Color couleur;

  static final _formes = {
    for (final i in IconeApercu.values)
      i: _forme(i)..fillType = PathFillType.evenOdd,
  };

  static Path _forme(IconeApercu icone) => switch (icone) {
    IconeApercu.proposer =>
      Path()
        ..moveTo(749, 514)
        ..lineTo(191, 749)
        ..quadraticBezierTo(173, 756, 156.5, 745.5)
        ..quadraticBezierTo(140, 735, 140, 716)
        ..lineTo(140, 244)
        ..quadraticBezierTo(140, 225, 156.5, 214.5)
        ..quadraticBezierTo(173, 204, 191, 211)
        ..lineTo(749, 446)
        ..quadraticBezierTo(771, 456, 771, 480)
        ..quadraticBezierTo(771, 504, 749, 514)
        ..close()
        ..moveTo(200, 680)
        ..lineTo(674, 480)
        ..lineTo(200, 280)
        ..lineTo(200, 428)
        ..lineTo(417, 480)
        ..lineTo(200, 532)
        ..close(),
    IconeApercu.itineraire =>
      Path()
        ..moveTo(415, 544)
        ..lineTo(185, 451)
        ..quadraticBezierTo(173, 446, 168, 437)
        ..quadraticBezierTo(163, 428, 163, 418)
        ..quadraticBezierTo(163, 408, 168.5, 398.5)
        ..quadraticBezierTo(174, 389, 186, 384)
        ..lineTo(734, 179)
        ..quadraticBezierTo(745, 174, 755, 177)
        ..quadraticBezierTo(765, 180, 772, 187.5)
        ..quadraticBezierTo(779, 195, 782, 205)
        ..quadraticBezierTo(785, 215, 780, 225)
        ..lineTo(574, 773)
        ..quadraticBezierTo(570, 784, 560.5, 790)
        ..quadraticBezierTo(551, 796, 541, 796)
        ..quadraticBezierTo(531, 796, 521.5, 790.5)
        ..quadraticBezierTo(512, 785, 507, 773)
        ..close(),
    IconeApercu.garder =>
      _signet()
        ..moveTo(480, 632)
        ..lineTo(663, 711)
        ..quadraticBezierTo(669, 713, 674.5, 709.5)
        ..quadraticBezierTo(680, 706, 680, 699)
        ..lineTo(680, 212)
        ..quadraticBezierTo(680, 208, 676, 204)
        ..quadraticBezierTo(672, 200, 668, 200)
        ..lineTo(292, 200)
        ..quadraticBezierTo(288, 200, 284, 204)
        ..quadraticBezierTo(280, 208, 280, 212)
        ..lineTo(280, 699)
        ..quadraticBezierTo(280, 706, 285.5, 709.5)
        ..quadraticBezierTo(291, 713, 297, 711)
        ..close(),
    IconeApercu.gardee => _signet(),
  };

  /// Le tour du signet, plein ; vide, [IconeApercu.garder] en retire le
  /// dedans.
  static Path _signet() => Path()
    ..moveTo(480, 698)
    ..lineTo(321, 767)
    ..quadraticBezierTo(285, 782, 252.5, 760.5)
    ..quadraticBezierTo(220, 739, 220, 701)
    ..lineTo(220, 212)
    ..quadraticBezierTo(220, 182, 241, 161)
    ..quadraticBezierTo(262, 140, 292, 140)
    ..lineTo(668, 140)
    ..quadraticBezierTo(698, 140, 719, 161)
    ..quadraticBezierTo(740, 182, 740, 212)
    ..lineTo(740, 701)
    ..quadraticBezierTo(740, 739, 707.5, 760.5)
    ..quadraticBezierTo(675, 782, 639, 767)
    ..close();

  @override
  void paint(Canvas canvas, Size taille) {
    canvas
      ..scale(taille.width / 960)
      ..drawPath(_formes[icone]!, Paint()..color = couleur);
  }

  @override
  bool shouldRepaint(_Trace ancien) =>
      ancien.icone != icone || ancien.couleur != couleur;
}
