import 'dart:math' as math;

/// Ce que regarde la caméra : le point au milieu, et la direction tournée
/// vers le haut de l'écran (0 : le nord), en degrés.
typedef ViseeGlobe = ({double latitude, double longitude, double cap});

/// La Terre qu'on fait rouler du doigt, dans tous les sens, pôles compris.
///
/// Les gestes de Mapbox s'arrêtent avant les pôles et gardent le nord en
/// haut. Ici, la Terre est une boule : ce qui est sous le doigt le suit,
/// elle continue sur son élan, puis se redresse si elle ne penche que peu.
class GlobeLibre {
  /// La Terre vue de l'écran : droite, haut, vers soi, une ligne chacun.
  List<double> _r = const [1, 0, 0, 0, 1, 0, 0, 0, 1];

  /// Où l'on montre le pôle le plus proche, autour du milieu de l'écran.
  double _pole = 0;
  double _vx = 0;
  double _vy = 0;

  /// Mapbox ne centre jamais la carte plus près d'un pôle.
  static const latitudeMax = 85.0;
  static const _rad = math.pi / 180;

  /// Un pôle qui passe au milieu de l'écran : on en fait le tour, vite
  /// mais sans saut (en radians par seconde).
  static const _tourDuPole = 26.0;
  static const _frein = 2.4;
  static const _redressable = 60.0;

  void saisir(ViseeGlobe v) {
    final phi = v.latitude * _rad, lambda = v.longitude * _rad;
    final sp = math.sin(phi), cp = math.cos(phi);
    final sl = math.sin(lambda), cl = math.cos(lambda);
    _r = [cl, 0, -sl, -sp * sl, cp, -sp * cl, cp * sl, sp, cp * cl];
    _tournerAPlat(v.cap * _rad);
    _pole = _angleDuPole(_r);
    _vx = _vy = 0;
  }

  /// Le doigt avance de ([dx], [dy]) points ; [rayon] : celui de la Terre.
  void glisser(double dx, double dy, double rayon) {
    final l = math.sqrt(dx * dx + dy * dy);
    if (l == 0 || rayon <= 0) return;
    _r = _tourner(_r, dy / l, dx / l, 0, l / rayon);
  }

  /// Le doigt se lève, à cette vitesse (en points par seconde).
  void lacher(double vx, double vy) {
    _vx = vx;
    _vy = vy;
  }

  /// [dt] secondes plus tard. Rend ce qu'on voit, et s'il reste du
  /// mouvement ; [tenu] : le doigt est encore posé.
  ({ViseeGlobe visee, bool bouge}) avancer(
    double dt,
    double rayon, {
    required bool tenu,
  }) {
    var bouge = false;
    if (!tenu) {
      if (_vx * _vx + _vy * _vy > 64) {
        glisser(_vx * dt, _vy * dt, rayon);
        final reste = math.exp(-_frein * dt);
        _vx *= reste;
        _vy *= reste;
        bouge = true;
      } else {
        // Arrêtée, un peu penchée : elle se redresse.
        final cap = _lire(_r).cap;
        if (cap.abs() < _redressable && cap.abs() > 0.2) {
          _tournerAPlat(-cap * _rad * (1 - math.exp(-5 * dt)));
          bouge = true;
        }
      }
    }
    // Le pôle visé, et celui qu'on montre, qui le rejoint en tournant.
    final vers = _angleDuPole(_r);
    var ecart = (vers - _pole) % (2 * math.pi);
    if (ecart > math.pi) ecart -= 2 * math.pi;
    final pas = _tourDuPole * dt;
    // Loin des pôles, rien à contourner (et à l'équateur, le plus proche
    // change).
    final loin = ecart.abs() > pas && _r[7].abs() > 0.8;
    _pole = loin ? _pole + pas * ecart.sign : vers;
    final bout = math.sin(latitudeMax * _rad);
    if (!loin && _r[7].abs() <= bout) return (visee: _lire(_r), bouge: bouge);

    final s = _r[7] < 0 ? -1.0 : 1.0;
    final haut = math.min(_r[7].abs(), bout);
    final cote = math.sqrt(1 - haut * haut);
    final ax = _r[1] * s, ay = _r[4] * s, az = _r[7] * s;
    final bx = cote * math.cos(_pole), by = cote * math.sin(_pole);
    // La plus petite rotation qui amène le pôle visé à sa place montrée.
    final nx = ay * haut - az * by, ny = az * bx - ax * haut;
    final nz = ax * by - ay * bx;
    final sin = math.sqrt(nx * nx + ny * ny + nz * nz);
    final montre = sin < 1e-9
        ? _r
        : _tourner(
            _r,
            nx / sin,
            ny / sin,
            nz / sin,
            math.atan2(sin, ax * bx + ay * by + az * haut),
          );
    return (visee: _lire(montre), bouge: bouge || loin);
  }

  static double _angleDuPole(List<double> r) {
    final s = r[7] < 0 ? -1.0 : 1.0;
    return math.atan2(r[4] * s, r[1] * s);
  }

  static ViseeGlobe _lire(List<double> r) => (
    latitude: math.asin(r[7].clamp(-1.0, 1.0)) / _rad,
    longitude: math.atan2(r[6], r[8]) / _rad,
    cap: math.atan2(-r[1], r[4]) / _rad,
  );

  void _tournerAPlat(double angle) => _r = _tourner(_r, 0, 0, 1, angle);

  /// [r], tournée de [a] autour de l'axe (x, y, z) de l'écran.
  static List<double> _tourner(
    List<double> r,
    double x,
    double y,
    double z,
    double a,
  ) {
    final c = math.cos(a), s = math.sin(a), k = 1 - c;
    final m = [
      c + x * x * k, x * y * k - z * s, x * z * k + y * s, //
      y * x * k + z * s, c + y * y * k, y * z * k - x * s,
      z * x * k - y * s, z * y * k + x * s, c + z * z * k,
    ];
    return [
      for (var i = 0; i < 3; i++)
        for (var j = 0; j < 3; j++)
          m[3 * i] * r[j] + m[3 * i + 1] * r[3 + j] + m[3 * i + 2] * r[6 + j],
    ];
  }
}
