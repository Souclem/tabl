import 'dart:math' as math;

/// Un repère à montrer sur la carte : son image, posée à ([x], [y]) points
/// de son endroit.
class RepereVise {
  const RepereVise({
    required this.cle,
    required this.latitude,
    required this.longitude,
    required this.image,
    required this.x,
    required this.y,
    required this.ordre,
    required this.proprietes,
    this.force = 1,
  });

  /// Le même repère d'une fois à l'autre : il garde sa place et sa
  /// présence. Une étiquette qui se retourne en est un autre : l'une
  /// s'efface pendant que l'autre arrive.
  final String cle;
  final double latitude;
  final double longitude;
  final String image;

  /// Le coin haut gauche de l'image, depuis l'endroit du repère.
  final double x;
  final double y;
  final double ordre;

  /// Son opacité une fois posé (au second plan : moins que 1).
  final double force;

  /// Ce que la carte en retient, pour les touches.
  final Map<String, Object?> proprietes;
}

class _Present {
  _Present(this.vise) : force = vise.force, x = vise.x, y = vise.y;

  RepereVise vise;

  /// De 0 (absent) à 1 (posé).
  double presence = 0;
  bool sEnVa = false;
  double force;
  double x;
  double y;
}

/// Les repères de la carte qui arrivent et s'en vont en douceur : chacun
/// sort de son point en grandissant, et y rentre en s'effaçant ; ce qui
/// change de place glisse, ce qui passe au second plan pâlit peu à peu.
///
/// Rien que du calcul : la carte donne ce qu'elle veut montrer ([viser]),
/// fait avancer le temps ([avancer]) et dessine ce qu'il y a ([points]).
class FonduReperes {
  static const _arrivee = 240.0;
  static const _depart = 200.0;

  /// Un repère qui saute plus loin que ça (en points) ne glisse pas : il
  /// s'efface là, et revient ici.
  static const _saut = 26.0;

  final Map<String, _Present> _presents = {};
  var _numero = 0;

  void vider() => _presents.clear();

  /// Les images encore à l'écran.
  Set<String> get images => {for (final p in _presents.values) p.vise.image};

  /// Ce qu'il faut montrer désormais : le reste s'en va.
  void viser(Iterable<RepereVise> reperes) {
    final vus = <String>{};
    for (final r in reperes) {
      vus.add(r.cle);
      final p = _presents[r.cle];
      if (p == null) {
        _presents[r.cle] = _Present(r);
        continue;
      }
      final dx = r.x - p.vise.x, dy = r.y - p.vise.y;
      if (dx * dx + dy * dy > _saut * _saut) {
        p.sEnVa = true;
        _presents['${r.cle}~${_numero++}'] = p;
        _presents[r.cle] = _Present(r);
        continue;
      }
      // Une autre image (l'étiquette glisse au-dessus de sa pointe) est
      // déjà dessinée à sa place : elle n'a pas à glisser en plus.
      if (r.image != p.vise.image) {
        p
          ..x = r.x
          ..y = r.y;
      }
      p
        ..vise = r
        ..sEnVa = false;
    }
    for (final MapEntry(key: cle, value: p) in _presents.entries) {
      if (!vus.contains(cle)) p.sEnVa = true;
    }
  }

  /// [ms] millisecondes ont passé. Rend `false` quand plus rien ne bouge.
  bool avancer(double ms) {
    var bouge = false;
    final glisse = 1 - math.exp(-ms / 70);
    double vers(double ici, double la, double assez) {
      if ((la - ici).abs() <= assez) return la;
      bouge = true;
      return ici + (la - ici) * glisse;
    }

    _presents.removeWhere((_, p) {
      if (p.sEnVa) {
        p.presence -= ms / _depart;
        bouge = true;
        return p.presence <= 0;
      }
      if (p.presence < 1) {
        p.presence = math.min(1, p.presence + ms / _arrivee);
        bouge = true;
      }
      p
        ..force = vers(p.force, p.vise.force, 0.02)
        ..x = vers(p.x, p.vise.x, 0.4)
        ..y = vers(p.y, p.vise.y, 0.4);
      return false;
    });
    return bouge;
  }

  /// Les repères tels qu'ils sont maintenant, en éléments GeoJSON : leur
  /// opacité (`o`), leur taille (`t`) et leur place (`dec`).
  List<Map<String, Object?>> points() => [
    for (final p in _presents.values)
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [p.vise.longitude, p.vise.latitude],
        },
        'properties': {
          ...p.vise.proprietes,
          'image': p.vise.image,
          'ordre': p.vise.ordre,
          'dec': [_court(p.x), _court(p.y)],
          'o': _court(p.force * _opacite(p.presence)),
          't': _court(0.7 + 0.3 * _elan(p.presence)),
        },
      },
  ];

  static double _opacite(double p) => p * p * (3 - 2 * p);

  static double _elan(double p) => 1 - math.pow(1 - p, 3).toDouble();

  static double _court(double v) => (v * 1000).roundToDouble() / 1000;
}
