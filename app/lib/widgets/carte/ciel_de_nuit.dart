import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../theme/carte_tables.dart';
import '../../theme/tokens.dart';
import 'calques_tables.dart' show CameraCarte, CarteTables, NuitCarte;
import 'projection_ciel.dart';

/// Une galaxie de la vue Moi : une ville, plusieurs, ou un pays.
class AmasNuit {
  AmasNuit({
    required this.cle,
    required this.nom,
    required this.detail,
    required this.tables,
    required this.rayon,
    required this.rang,
    this.parent = 0,
    this.principal = true,
    required double latitude,
    required double longitude,
  }) : point = PointDuCiel(latitude, longitude);

  final String cle;
  final String nom;

  /// Déjà écrit : « 40 tables ».
  final String detail;
  final int tables;
  final double rayon;
  final double rang;
  final PointDuCiel point;

  /// La galaxie qu'il rejoint un cran plus loin, et si elle le continue
  /// (les autres s'y fondent).
  final int parent;
  final bool principal;
}

/// Un lien entre deux galaxies d'un niveau ; [dans] : celui qu'il rejoint un
/// cran plus loin (`null` : ses deux bouts n'y font qu'un), qui le continue
/// s'il est [principal].
typedef LienNuit = ({int de, int vers, int? dans, bool principal});

/// Un restaurant ; [amas] : sa galaxie, à chaque niveau.
class EtoileNuit {
  EtoileNuit({
    required this.repas,
    required this.rang,
    required this.amas,
    required double latitude,
    required double longitude,
  }) : point = PointDuCiel(latitude, longitude);

  final int repas;
  final double rang;
  final List<int> amas;
  final PointDuCiel point;
}

/// Tout le ciel, un niveau par zoom (0, 1, 2…).
class NuitEtoilee {
  const NuitEtoilee({this.niveaux = const [], this.etoiles = const []});

  static const vide = NuitEtoilee();

  final List<({List<AmasNuit> amas, List<LienNuit> liens})> niveaux;
  final List<EtoileNuit> etoiles;

  bool get estVide => etoiles.isEmpty;
}

double _lisse(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Le ciel posé sur la carte de la vue Moi quand on s'éloigne : la nuit
/// tombe, chaque restaurant devient une étoile, les villes des galaxies
/// reliées par de la poussière d'or, jusqu'à la Terre entière dans
/// l'espace. Ne prend aucun geste : la carte dessous les reçoit, et lui
/// suit [camera].
class TablCielDeNuit extends StatefulWidget {
  const TablCielDeNuit({
    super.key,
    required this.ciel,
    required this.camera,
    required this.nuit,
    this.margeHaut = 0,
    this.margeBas = 0,
  });

  final NuitEtoilee ciel;
  final ValueListenable<CameraCarte?> camera;

  /// Le même que celui de la carte dessous ([CarteTables.nuit]).
  final NuitCarte nuit;

  /// Ce que cachent la recherche et la liste : pas de nom dessous.
  final double margeHaut;
  final double margeBas;

  @override
  State<TablCielDeNuit> createState() => _TablCielDeNuitState();
}

class _TablCielDeNuitState extends State<TablCielDeNuit>
    with SingleTickerProviderStateMixin {
  final _battement = ValueNotifier<int>(0);
  late final Ticker _ticker = createTicker(_tic);
  Duration _avant = Duration.zero;
  double _enAttente = 0;

  /// Depuis que la caméra n'a plus bougé : au repos, une image sur deux
  /// suffit.
  double _repos = 0;
  bool _anime = true;

  final _peintre = _Ciel();

  @override
  void initState() {
    super.initState();
    _peintre.ciel(widget.ciel);
    widget.camera.addListener(_cameraBouge);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _anime = !MediaQuery.disableAnimationsOf(context);
    _peintre.dpr = MediaQuery.devicePixelRatioOf(context);
    _reveiller();
  }

  @override
  void didUpdateWidget(TablCielDeNuit ancien) {
    super.didUpdateWidget(ancien);
    if (!identical(ancien.camera, widget.camera)) {
      ancien.camera.removeListener(_cameraBouge);
      widget.camera.addListener(_cameraBouge);
    }
    if (!identical(ancien.ciel, widget.ciel)) {
      _peintre.ciel(widget.ciel);
      _reveiller();
    }
  }

  @override
  void dispose() {
    widget.camera.removeListener(_cameraBouge);
    _ticker.dispose();
    _battement.dispose();
    _peintre.dispose();
    super.dispose();
  }

  double get _presence {
    final c = widget.camera.value;
    if (c == null || widget.ciel.estVide) return 0;
    return 1 - _lisse(widget.nuit.pleine, widget.nuit.finie, c.zoom);
  }

  void _cameraBouge() {
    _repos = 0;
    _reveiller();
  }

  /// Rien ne tourne quand le ciel ne se voit pas.
  void _reveiller() {
    final visible = _presence > 0;
    if (visible && _anime) {
      if (!_ticker.isActive) {
        _avant = Duration.zero;
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
    if (!_anime || !visible) _battement.value++;
  }

  void _tic(Duration ecoule) {
    final dt = (ecoule - _avant).inMicroseconds / 1e6;
    _avant = ecoule;
    _repos += dt;
    _enAttente += dt;
    if (_repos > 1.5 && _enAttente < 0.030) return;
    _peintre.avancer(_enAttente.clamp(0.0, 0.05));
    _enAttente = 0;
    _battement.value++;
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _Toile(this, _battement),
        ),
      ),
    ),
  );
}

class _Toile extends CustomPainter {
  _Toile(this.etat, Listenable battement) : super(repaint: battement);
  final _TablCielDeNuitState etat;

  @override
  void paint(Canvas canvas, Size size) {
    final camera = etat.widget.camera.value;
    final presence = etat._presence;
    if (camera == null || presence <= 0 || size.isEmpty) {
      if (presence <= 0) etat._peintre.oublierArrivee();
      return;
    }
    etat._peintre.peindre(
      canvas,
      size,
      camera,
      presence,
      anime: etat._anime,
      haut: etat.widget.margeHaut,
      bas: etat.widget.margeBas,
    );
  }

  @override
  bool shouldRepaint(_Toile ancien) => true;
}

/// Une étoile du fond de l'espace.
typedef _Lointaine = ({
  double x,
  double y,
  double r,
  double a,
  double f,
  double ph,
  Color teinte,
});

/// Un trajet entre deux galaxies, et ce qui y circule.
class _Trajet {
  _Trajet(this.lien, AmasNuit de, AmasNuit vers, int graine, {_Trajet? suite})
    : points = PointDuCiel.chemin(de.point, vers.point, pas - 1),
      altitude = math.min(
        0.30,
        0.20 *
            math.acos(
              (de.point.ux * vers.point.ux +
                      de.point.uy * vers.point.uy +
                      de.point.uz * vers.point.uz)
                  .clamp(-1.0, 1.0),
            ),
      ),
      naissance = suite?.naissance ?? math.max(de.rang, vers.rang),
      ph = suite?.ph ?? math.Random(graine).nextDouble(),
      grains = suite?.grains ?? _semer(math.Random(graine + 1));

  /// Combien de points le dessinent.
  static const pas = 29;

  static List<_Grain> _semer(math.Random h) => [
    for (var i = 0; i < 46; i++)
      (
        u: h.nextDouble(),
        ecart: (h.nextDouble() + h.nextDouble() + h.nextDouble()) / 1.5 - 1,
        taille: 0.5 + math.pow(h.nextDouble(), 2) * 1.1,
        a: 0.25 + 0.75 * h.nextDouble(),
      ),
  ];

  final LienNuit lien;
  final List<PointDuCiel> points;

  /// Un long voyage passe haut au-dessus de la Terre.
  final double altitude;

  /// Ce qui suit passe d'un niveau à l'autre avec le lien qu'on suit des
  /// yeux : sa poussière continue sa route.
  final double naissance;
  final double ph;
  final List<_Grain> grains;
}

typedef _Grain = ({double u, double ecart, double taille, double a});

/// La place d'une étoile dans sa galaxie.
typedef _Orbite = ({double angle, double rayon});

/// Le nom d'une galaxie, gardé en image : son ombre floue coûtait plus cher
/// que les étoiles, refaite à chaque instant.
class _Nom {
  _Nom(this.image, this.taille);
  final ui.Image image;
  final Size taille;

  /// Ce que l'ombre prend autour du texte.
  static const marge = 14.0;
  double alpha = 0;
  bool dessous = true;
  bool voulu = false;
  PointDuCiel? point;
  Offset? ecart;
  double force = 0;
}

class _Ciel {
  double dpr = 3;
  double _temps = 0;
  double _dt = 0;

  /// Les étoiles s'allument dans l'ordre où je les ai découvertes, une
  /// fois par arrivée dans le ciel.
  double _arrivee = 0;
  static const _dureeArrivee = 2.8;

  NuitEtoilee _ciel = NuitEtoilee.vide;
  List<List<_Trajet>> _trajets = const [];
  List<List<_Orbite>> _orbites = const [];
  List<List<double>> _penches = const [];
  List<List<double>> _phases = const [];
  final Map<String, _Nom> _noms = {};

  late final ui.Image _formes = _dessinerFormes();
  late final ui.Image _voie = dessinerVoieLactee();
  bool _imagesFaites = false;
  late final List<_Lointaine> _lointaines = _semer();

  void dispose() {
    if (_imagesFaites) {
      _formes.dispose();
      _voie.dispose();
    }
    _viderNoms();
  }

  void _viderNoms() {
    for (final n in _noms.values) {
      n.image.dispose();
    }
    _noms.clear();
  }

  void oublierArrivee() => _arrivee = 0;

  void avancer(double dt) {
    _temps += dt;
    _dt += dt;
    _arrivee = math.min(1, _arrivee + dt / _dureeArrivee);
  }

  void ciel(NuitEtoilee ciel) {
    _ciel = ciel;
    _viderNoms();
    // De près vers loin : chacun continue celui qu'il prolonge.
    final trajets = <List<_Trajet>>[];
    final phases = <List<double>>[];
    for (final n in ciel.niveaux.reversed) {
      final suites = <int, _Trajet>{
        if (trajets.isNotEmpty)
          for (final t in trajets.last)
            if (t.lien.principal) t.lien.dans!: t,
      };
      trajets.add([
        for (final (i, l) in n.liens.indexed)
          _Trajet(
            l,
            n.amas[l.de],
            n.amas[l.vers],
            31 + 2 * i,
            suite: suites[i],
          ),
      ]);
      final avant = trajets.length < 2
          ? const <AmasNuit>[]
          : ciel.niveaux[ciel.niveaux.length - trajets.length + 1].amas;
      phases.add([for (final a in n.amas) a.rang * 40 + a.rayon]);
      for (final (i, a) in avant.indexed) {
        if (a.principal) phases.last[a.parent] = phases[phases.length - 2][i];
      }
    }
    _trajets = trajets.reversed.toList();
    _phases = phases.reversed.toList();
    _orbites = [
      for (final (z, n) in ciel.niveaux.indexed)
        () {
          final h = math.Random(97);
          final rangs = List.filled(n.amas.length, 0);
          return [
            for (final e in ciel.etoiles)
              _orbite(n.amas[e.amas[z]], rangs[e.amas[z]]++, h),
          ];
        }(),
    ];
    _penches = [
      for (final n in ciel.niveaux)
        [
          for (final a in n.amas)
            math.Random(a.nom.hashCode).nextDouble() * math.pi,
        ],
    ];
  }

  /// Deux bras qui s'enroulent, un peu brouillés ; à quelques-unes, une
  /// simple ronde.
  static _Orbite _orbite(AmasNuit a, int i, math.Random h) {
    if (a.tables < 2) return (angle: 0, rayon: 0);
    final part = math.sqrt((i + 0.6) / a.tables);
    if (a.tables < 9) {
      return (
        angle: i * 2 * math.pi / a.tables + h.nextDouble() * 0.7,
        rayon: a.rayon * (0.62 + 0.38 * h.nextDouble()),
      );
    }
    return (
      angle:
          (i.isEven ? 0 : math.pi) +
          part * 4.6 +
          (h.nextDouble() - 0.5) * (1.5 - 0.6 * part),
      rayon: a.rayon * math.pow(part, 1.25) * (0.8 + 0.4 * h.nextDouble()),
    );
  }

  // -------------------------------------------------------------------
  //  Une image
  // -------------------------------------------------------------------

  void peindre(
    Canvas c,
    Size taille,
    CameraCarte camera,
    double presence, {
    required bool anime,
    required double haut,
    required double bas,
  }) {
    _imagesFaites = true;
    final dt = _dt;
    _dt = 0;
    if (!anime) _arrivee = 1;
    final p = ProjectionCiel(camera);
    _espace(c, taille, p, camera, presence);

    final lot = _Lot();
    // Le niveau du ciel où l'on est, en fondu vers le suivant.
    final dernier = _ciel.niveaux.length - 1;
    final z = camera.zoom.clamp(0.0, dernier.toDouble());
    final bas0 = z.floor().clamp(0, dernier);
    final haut0 = math.min(bas0 + 1, dernier);
    final t = haut0 == bas0 ? 0.0 : _lisse(0.15, 0.85, z - bas0);
    // Combien les étoiles ont rejoint leur vrai restaurant.
    final ouvert = _lisse(7.1, 8.5, camera.zoom);

    // Entre deux niveaux, on ne montre que le plus détaillé, dont les
    // galaxies et les liens rejoignent peu à peu ceux d'un cran plus loin.
    final ici = _places(p, bas0);
    final la = t > 0 ? _places(p, haut0) : ici;
    final montre = t > 0 ? haut0 : bas0;
    final m = t > 0 ? t : 1.0;
    final reunies = t > 0 ? _reunir(haut0, la, ici, t) : ici;
    final force = presence * (1 - ouvert);
    _liens(c, taille, p, montre, m, ici, force, lot);
    _galaxies(montre, m, reunies, force, taille, lot);
    _etoiles(p, bas0, haut0, t, ouvert, ici, la, presence, taille, lot);
    lot.peindre(c, _formes);
    _ecrireNoms(
      c,
      taille,
      t < 0.75 ? bas0 : haut0,
      t < 0.75 ? ici : reunies,
      presence * (1 - _lisse(0.2, 0.8, ouvert)),
      p,
      dt: anime ? dt : 1,
      haut: haut,
      bas: bas,
    );
  }

  // --- L'espace, l'air et le relief de la Terre.

  void _espace(
    Canvas c,
    Size taille,
    ProjectionCiel p,
    CameraCarte camera,
    double presence,
  ) {
    final tout = Offset.zero & taille;
    final centre = Offset(p.cx, p.cy);
    final coin = [
      tout.topLeft,
      tout.topRight,
      tout.bottomLeft,
      tout.bottomRight,
    ].map((o) => (o - centre).distance).reduce(math.max);
    final glisse = Offset(46 * p.tourX, 60 * p.tourY);
    final globe = p.plat < 1 && p.bord < coin + 4;

    void voie(double force) {
      final w = _voie.width.toDouble(), h = _voie.height.toDouble();
      final k =
          math.max((taille.width + 110) / w, (taille.height + 150) / h) *
          (1 + 0.03 * camera.zoom.clamp(0, 6));
      c.drawImageRect(
        _voie,
        Rect.fromLTWH(0, 0, w, h),
        Rect.fromCenter(
          center: tout.center + glisse,
          width: w * k,
          height: h * k,
        ),
        Paint()
          ..color = Color.fromRGBO(255, 255, 255, force.clamp(0.0, 1.0))
          ..filterQuality = FilterQuality.medium
          ..blendMode = BlendMode.plus,
      );
    }

    void semis(double force) {
      final lot = _Lot();
      for (final e in _lointaines) {
        final x =
            (e.x * (taille.width + 60) + glisse.dx * 1.6) %
                (taille.width + 60) -
            30;
        final y =
            (e.y * (taille.height + 60) + glisse.dy * 1.6) %
                (taille.height + 60) -
            30;
        final a = e.a * (0.62 + 0.38 * math.sin(_temps * e.f + e.ph)) * force;
        lot.point(x, y, e.r, e.teinte, a);
        if (e.r > 1.25) lot.eclat(x, y, e.r * 7, e.teinte, a * 0.55);
      }
      lot.peindre(c, _formes);
    }

    if (globe) {
      // Autour de la Terre, l'espace. Son noir est celui de la carte
      // (l'atmosphère de Mapbox) : ici, rien que de la lumière en plus, et
      // le logo de Mapbox, dessous, reste visible.
      c.save();
      c.clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(tout)
          ..addOval(Rect.fromCircle(center: centre, radius: p.bord - 0.8)),
      );
      c.drawRect(
        tout,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(
            tout.topCenter,
            tout.bottomCenter,
            [NuitDuCiel.espaceHaut, NuitDuCiel.espaceHaut.withValues(alpha: 0)],
            const [0, 0.6],
          ),
      );
      voie(0.95);
      semis(1);
      _filante(c, taille);
      // L'air, dehors : une lueur bleue qui s'éteint vite.
      final souffle = p.bord * 0.16 + 14;
      c.drawCircle(
        centre,
        p.bord + souffle,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            centre,
            p.bord + souffle,
            [
              NuitDuCiel.air.withValues(alpha: 0.40),
              NuitDuCiel.air.withValues(alpha: 0.17),
              NuitDuCiel.air.withValues(alpha: 0.05),
              NuitDuCiel.air.withValues(alpha: 0),
            ],
            [
              p.bord / (p.bord + souffle),
              (p.bord + souffle * 0.18) / (p.bord + souffle),
              (p.bord + souffle * 0.5) / (p.bord + souffle),
              1,
            ],
          ),
      );
      c.restore();

      _poleNord(c, p, presence);

      // Le relief : la lumière vient d'en haut à gauche, le reste est dans
      // l'ombre ; puis l'air vu de côté, tout au bord.
      c.drawCircle(
        centre,
        p.bord,
        Paint()
          ..shader = ui.Gradient.radial(
            centre + Offset(-p.bord * 0.28, -p.bord * 0.34),
            p.bord * 1.42,
            [
              NuitDuCiel.air.withValues(alpha: 0.10),
              NuitDuCiel.espaceBas.withValues(alpha: 0),
              NuitDuCiel.espaceBas.withValues(alpha: 0.62),
            ],
            const [0, 0.42, 1],
          ),
      );
      c.drawCircle(
        centre,
        p.bord,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            centre,
            p.bord,
            [
              NuitDuCiel.air.withValues(alpha: 0),
              NuitDuCiel.air.withValues(alpha: 0.10),
              NuitDuCiel.air.withValues(alpha: 0.30),
            ],
            const [0.78, 0.92, 1],
          ),
      );
      // Le soleil effleure le bord, en haut à gauche.
      (_Maille()..anneau(centre, p.bord)).peindre(c);
    } else {
      // Plus près, la carte remplit l'écran : le ciel se devine dessus.
      voie(0.22 * presence);
      semis(0.34 * presence);
      c.drawRect(
        tout,
        Paint()
          ..shader = ui.Gradient.radial(
            tout.center,
            tout.size.longestSide * 0.62,
            [
              NuitDuCiel.espaceBas.withValues(alpha: 0),
              NuitDuCiel.espaceBas.withValues(alpha: 0),
              NuitDuCiel.espaceBas.withValues(alpha: 0.6 * presence),
            ],
            const [0, 0.55, 1],
          ),
      );
    }
  }

  /// Les cartes de Mapbox s'arrêtent avant le pôle Nord : la mer y finit.
  static final _bordPoleNord = [
    for (var i = 0; i < 36; i++) PointDuCiel(84.8, i * 10.0 - 180),
  ];

  void _poleNord(Canvas c, ProjectionCiel p, double presence) {
    p.placer(_sommet);
    if (p.vu < 0.05) return;
    c.drawPath(
      Path()..addPolygon([
        for (final b in _bordPoleNord)
          () {
            p.placer(b);
            return Offset(p.x, p.y);
          }(),
      ], true),
      Paint()..color = NuitDuCiel.eau.withValues(alpha: presence),
    );
  }

  static final _sommet = PointDuCiel(85, 0);

  /// De temps en temps, une étoile filante.
  void _filante(Canvas c, Size taille) {
    const toutes = 8.5, duree = 0.95;
    final n = (_temps / toutes).floor();
    final t = (_temps - n * toutes - 3) / duree;
    if (t <= 0 || t >= 1) return;
    final h = math.Random(n * 7919 + 5);
    final versDroite = h.nextBool();
    final depart = Offset(
      taille.width * (versDroite ? 0.02 : 0.98),
      taille.height * (0.10 + 0.22 * h.nextDouble()),
    );
    final dir = Offset(versDroite ? 1 : -1, 0.30 + 0.3 * h.nextDouble());
    final tete =
        depart + dir * (taille.width * 0.95 * (1 - math.pow(1 - t, 2)));
    final queue = tete - dir * (95 * math.sin(math.pi * t) + 8);
    final a = math.sin(math.pi * t);
    c.drawLine(
      queue,
      tete,
      Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.linear(queue, tete, [
          const Color(0x00FFFFFF),
          Color.fromRGBO(255, 255, 255, 0.9 * a),
        ]),
    );
    (_Lot()..halo(tete.dx, tete.dy, 9, NuitDuCiel.coeur, a * 0.8)).peindre(
      c,
      _formes,
    );
  }

  // --- Les liens, et la poussière qui y voyage.

  final _px = Float64List(_Trajet.pas);
  final _py = Float64List(_Trajet.pas);
  final _pv = Float64List(_Trajet.pas);
  final _cumul = Float64List(_Trajet.pas);

  void _liens(
    Canvas c,
    Size taille,
    ProjectionCiel p,
    int niveau,
    double m,
    Float64List plusLoin,
    double force,
    _Lot lot,
  ) {
    if (force < 0.01) return;
    final trajets = _trajets[niveau];
    if (trajets.isEmpty) return;
    final ecran = taille.longestSide;
    final fils = _Maille();
    // Beaucoup de liens : chacun plus discret, la même lumière en tout.
    final foule = (1.15 - trajets.length / 260).clamp(0.55, 1.0);
    for (final l in trajets) {
      // Il part de la plus ancienne quand l'autre s'allume.
      final trace = _lisse(
        0.10 + l.naissance * 0.62,
        0.34 + l.naissance * 0.62,
        _arrivee,
      );
      if (trace <= 0) continue;
      const n = _Trajet.pas;
      final LienNuit(:de, :vers, :dans, :principal) = l.lien;
      final amas = _ciel.niveaux[niveau].amas;
      final cible = m < 1 && dans != null ? _trajets[niveau - 1][dans] : null;
      final retourne = cible != null && cible.lien.de != amas[de].parent;
      final pa = 3 * amas[de].parent, pb = 3 * amas[vers].parent;
      var dedans = false;
      for (var i = 0; i < n; i++) {
        final voute = math.sin(math.pi * i / (n - 1));
        p.placer(l.points[i], l.altitude * voute);
        var x = p.x, y = p.y, vu = p.vu;
        if (m < 1) {
          // Vers le lien qu'il rejoint, ou vers la galaxie qui l'avale.
          if (cible != null) {
            p.placer(
              cible.points[retourne ? n - 1 - i : i],
              cible.altitude * voute,
            );
          } else {
            final k = i / (n - 1);
            p
              ..x = plusLoin[pa] + (plusLoin[pb] - plusLoin[pa]) * k
              ..y = plusLoin[pa + 1] + (plusLoin[pb + 1] - plusLoin[pa + 1]) * k
              ..vu = plusLoin[pa + 2];
          }
          x = p.x + (x - p.x) * m;
          y = p.y + (y - p.y) * m;
          vu = p.vu + (vu - p.vu) * m;
        }
        _px[i] = x;
        _py[i] = y;
        _pv[i] = vu;
        _cumul[i] = i == 0
            ? 0
            : _cumul[i - 1] +
                  math.sqrt(
                    math.pow(x - _px[i - 1], 2) + math.pow(y - _py[i - 1], 2),
                  );
        if (vu > 0.02 &&
            x > -20 &&
            x < taille.width + 20 &&
            y > -20 &&
            y < taille.height + 20) {
          dedans = true;
        }
      }
      final longueur = _cumul[n - 1];
      if (!dedans || longueur < 4) continue;
      // Bien plus long que l'écran, il mène ailleurs : il s'efface.
      final loin = 1 - _lisse(0.9 * ecran, 1.9 * ecran, longueur);
      // Posé sur celui qu'il rejoint, il s'y fond.
      final fondu = principal ? 1.0 : _lisse(0, 0.4, m);
      final a = force * foule * loin * fondu;
      if (a < 0.01) continue;

      fils.ruban(
        _px,
        _py,
        _pv,
        math.min(n, (trace * (n - 1)).floor() + 1),
        NuitDuCiel.fil,
        a,
      );
      if (trace < 1) {
        // La tête du trait, pendant qu'il se dessine.
        final (x, y, vu, _, _) = _sur(trace, n, longueur);
        lot.halo(x, y, 12, NuitDuCiel.coeur, 0.9 * a * vu);
        continue;
      }
      // La poussière d'or : elle va de la ville découverte en premier vers
      // l'autre, plus large au milieu du voyage.
      final grains = math.min(l.grains.length, (longueur / 6).round());
      final large = math.min(9.0, 1.5 + longueur * 0.02);
      for (var k = 0; k < grains; k++) {
        final g = l.grains[k];
        final u = (g.u + _temps * 15 / longueur) % 1;
        final (x, y, vu, dx, dy) = _sur(u, n, longueur);
        if (vu < 0.05) continue;
        final ventre = math.sin(math.pi * u);
        final e = g.ecart * large * ventre;
        lot.halo(
          x - dy * e,
          y + dx * e,
          g.taille * 3.1,
          NuitDuCiel.or,
          g.a * vu * a * math.min(1, ventre * 3),
        );
      }
      // Et parfois une comète.
      final cycle = 5.5 + 5 * l.ph;
      final tete = ((_temps / cycle + l.ph) % 1) * 1.9;
      if (longueur > 46 && tete < 1.12) {
        for (var k = 0; k < 12; k++) {
          final u = tete - k * math.min(0.016, 3.2 / longueur);
          if (u < 0 || u > 1) continue;
          final (x, y, vu, _, _) = _sur(u, n, longueur);
          final q = 1 - k / 12;
          lot.halo(
            x,
            y,
            2.2 + 6.5 * q,
            k == 0 ? NuitDuCiel.coeur : NuitDuCiel.or,
            0.85 * q * q * vu * a,
          );
        }
      }
    }
    fils.peindre(c);
  }

  /// Le point à la fraction [u] du trajet mesuré, et sa direction.
  (double, double, double, double, double) _sur(
    double u,
    int n,
    double longueur,
  ) {
    final d = u * longueur;
    var k = 1;
    while (k < n - 1 && _cumul[k] < d) {
      k++;
    }
    final l = _cumul[k] - _cumul[k - 1];
    final t = l == 0 ? 0.0 : ((d - _cumul[k - 1]) / l).clamp(0.0, 1.0);
    final dx = _px[k] - _px[k - 1], dy = _py[k] - _py[k - 1];
    return (
      _px[k - 1] + dx * t,
      _py[k - 1] + dy * t,
      _pv[k - 1] + (_pv[k] - _pv[k - 1]) * t,
      l == 0 ? 1 : dx / l,
      l == 0 ? 0 : dy / l,
    );
  }

  // --- Les galaxies et leurs étoiles.

  /// La place de chaque galaxie d'un niveau : x, y, combien on la voit.
  Float64List _places(ProjectionCiel p, int niveau) {
    final amas = _ciel.niveaux[niveau].amas;
    final r = Float64List(amas.length * 3);
    for (final (i, a) in amas.indexed) {
      p.placer(a.point);
      r[3 * i] = p.x;
      r[3 * i + 1] = p.y;
      r[3 * i + 2] = p.vu;
    }
    return r;
  }

  /// Allumée ? Et son éclat au moment où elle s'allume.
  (double, double) _allumage(double rang) {
    final t = ((_arrivee - rang * 0.66) / 0.16).clamp(0.0, 1.0);
    return (_lisse(0, 0.6, t), t >= 1 ? 0 : math.sin(math.pi * t));
  }

  /// Les galaxies de [niveau] en route vers celles d'un cran plus loin.
  Float64List _reunir(int niveau, Float64List la, Float64List ici, double m) {
    final r = Float64List(la.length);
    for (final (i, a) in _ciel.niveaux[niveau].amas.indexed) {
      for (var k = 0; k < 3; k++) {
        final loin = ici[3 * a.parent + k];
        r[3 * i + k] = loin + (la[3 * i + k] - loin) * m;
      }
    }
    return r;
  }

  void _galaxies(
    int niveau,
    double m,
    Float64List places,
    double force,
    Size taille,
    _Lot lot,
  ) {
    if (force < 0.01) return;
    for (final (i, a) in _ciel.niveaux[niveau].amas.indexed) {
      final x = places[3 * i], y = places[3 * i + 1], vu = places[3 * i + 2];
      if (vu < 0.02 ||
          x < -90 ||
          x > taille.width + 90 ||
          y < -90 ||
          y > taille.height + 90) {
        continue;
      }
      final (al, flash) = _allumage(a.rang);
      if (al <= 0) continue;
      final ph = _phases[niveau][i];
      var rayon = a.rayon, tables = a.tables.toDouble();
      var fondu = 1.0;
      if (m < 1) {
        if (a.principal) {
          // La plus grande devient celle qui les réunit.
          final p = _ciel.niveaux[niveau - 1].amas[a.parent];
          rayon = p.rayon + (rayon - p.rayon) * m;
          tables = p.tables + (tables - p.tables) * m;
        } else {
          fondu = _lisse(0, 0.4, m);
        }
      }
      final souffle = 1 + 0.07 * math.sin(_temps * 0.9 + ph);
      final f = force * vu * al * fondu;
      // Deux lueurs : une large, chaude, et une serrée.
      lot.halo(x, y, (rayon * 2.7 + 15) * souffle, NuitDuCiel.halo, 0.40 * f);
      lot.halo(x, y, rayon * 1.05 + 9, NuitDuCiel.or, 0.62 * f);
      final coeur = 1.7 + 0.35 * math.sqrt(tables).clamp(0.0, 8.0);
      lot.point(x, y, coeur * (1 + 1.4 * flash), NuitDuCiel.coeur, f);
      final grandeur = _lisse(1, 40, tables);
      lot.eclat(
        x,
        y,
        (13 + 34 * grandeur) *
            (0.9 + 0.16 * math.sin(_temps * 1.7 + ph)) *
            (1 + 1.1 * flash),
        NuitDuCiel.coeur,
        (0.5 + 0.4 * grandeur) * f,
      );
    }
  }

  void _etoiles(
    ProjectionCiel p,
    int n0,
    int n1,
    double t,
    double ouvert,
    Float64List p0,
    Float64List p1,
    double presence,
    Size taille,
    _Lot lot,
  ) {
    final amas0 = _ciel.niveaux[n0].amas, amas1 = _ciel.niveaux[n1].amas;
    for (final (i, e) in _ciel.etoiles.indexed) {
      final (al, flash) = _allumage(e.rang);
      if (al <= 0) continue;
      final a = e.amas[n0], b = e.amas[n1];
      var x = 0.0, y = 0.0, vu = 0.0, serre = 1.0;
      if (ouvert < 1) {
        final (ax, ay) = _enOrbite(n0, a, i);
        x = p0[3 * a] + ax;
        y = p0[3 * a + 1] + ay;
        vu = p0[3 * a + 2];
        serre = amas0[a].tables.toDouble();
        if (t > 0) {
          final (bx, by) = _enOrbite(n1, b, i);
          x += (p1[3 * b] + bx - x) * t;
          y += (p1[3 * b + 1] + by - y) * t;
          vu += (p1[3 * b + 2] - vu) * t;
          serre += (amas1[b].tables - serre) * t;
        }
      }
      if (ouvert > 0) {
        p.placer(e.point);
        x += (p.x - x) * ouvert;
        y += (p.y - y) * ouvert;
        vu += (p.vu - vu) * ouvert;
      }
      if (vu < 0.02 ||
          x < -20 ||
          x > taille.width + 20 ||
          y < -20 ||
          y > taille.height + 20) {
        continue;
      }
      // Seule dans sa galaxie, c'est le cœur de la galaxie qu'on voit.
      final seule = serre < 1.5 ? ouvert : 1.0;
      // En foule, chacune plus fine : une galaxie, pas une tache.
      final foule = math.pow(serre, -0.17).toDouble();
      final f = presence * vu * al * seule;
      if (f < 0.01) continue;
      final ph = i * 2.399;
      final scintille =
          0.74 + 0.26 * math.sin(_temps * (1.1 + i % 7 * 0.23) + ph);
      final teinte = e.repas >= 3
          ? NuitDuCiel.or
          : NuitDuCiel.etoiles[i % NuitDuCiel.etoiles.length];
      final r =
          math.min(2.6, 0.85 + 0.28 * math.sqrt(e.repas)) *
          (1 + 0.55 * ouvert) *
          (0.45 + 0.75 * foule) *
          (1 + 1.6 * flash);
      lot.point(x, y, r, teinte, scintille * f);
      lot.halo(
        x,
        y,
        r * (5.2 + 2.2 * ouvert),
        teinte,
        (0.34 + 0.3 * ouvert) * scintille * f * foule * foule,
      );
      if (e.repas >= 3 && ouvert > 0.2) {
        lot.eclat(x, y, r * 7, teinte, 0.6 * ouvert * scintille * f);
      }
    }
  }

  (double, double) _enOrbite(int niveau, int amas, int etoile) {
    final o = _orbites[niveau][etoile];
    if (o.rayon == 0) return (0, 0);
    final penche = _penches[niveau][amas];
    final angle = o.angle + _temps * 0.07;
    // Une galaxie vue un peu de côté.
    final x = math.cos(angle) * o.rayon, y = math.sin(angle) * o.rayon * 0.66;
    final cos = math.cos(penche), sin = math.sin(penche);
    return (x * cos - y * sin, x * sin + y * cos);
  }

  // --- Les noms.

  static const _nomsMax = 9;

  void _ecrireNoms(
    Canvas c,
    Size taille,
    int niveau,
    Float64List places,
    double presence,
    ProjectionCiel p, {
    required double dt,
    required double haut,
    required double bas,
  }) {
    for (final n in _noms.values) {
      n.voulu = false;
    }
    final amas = _ciel.niveaux[niveau].amas;
    final pris = <Rect>[];
    for (var i = 0; i < amas.length; i++) {
      if (places[3 * i + 2] > 0.5) {
        pris.add(
          Rect.fromCircle(
            center: Offset(places[3 * i], places[3 * i + 1]),
            radius: math.max(4, amas[i].rayon * 0.6),
          ),
        );
      }
    }
    final libre = Rect.fromLTRB(
      8,
      haut + 4,
      taille.width - 8,
      taille.height - bas - 6,
    );
    var poses = 0;
    // Les galaxies arrivent de la plus grande à la plus petite.
    for (var i = 0; i < amas.length && poses < _nomsMax; i++) {
      final a = amas[i];
      final vu = places[3 * i + 2];
      final (al, _) = _allumage(a.rang);
      if (vu < 0.6 || al < 0.5) continue;
      final x = places[3 * i], y = places[3 * i + 1];
      // Un même endroit garde son nom d'un niveau à l'autre.
      final cle = '${a.nom}|${a.detail}';
      final n = _noms[cle] ??= _nom(a);
      final Size(width: w, height: h) = n.taille;
      Rect boite(bool dessous) => Rect.fromLTWH(
        (x - w / 2).clamp(libre.left, math.max(libre.left, libre.right - w)),
        dessous ? y + a.rayon * 0.8 + 8 : y - a.rayon * 0.8 - 8 - h,
        w,
        h,
      );
      bool bon(Rect r) =>
          x > -10 &&
          x < taille.width + 10 &&
          r.top > libre.top &&
          r.bottom < libre.bottom &&
          !pris.any((o) => o.overlaps(r.inflate(3)));
      var dessous = n.dessous;
      var r = boite(dessous);
      if (!bon(r)) {
        dessous = !dessous;
        r = boite(dessous);
        if (!bon(r)) continue;
      }
      n
        ..dessous = dessous
        ..voulu = true
        ..force = _lisse(0.6, 1, vu)
        ..point = a.point
        ..ecart = r.topLeft - Offset(x, y);
      pris.add(r);
      poses++;
    }
    final partis = <String>[];
    final partants = _noms.values.any((n) => !n.voulu && n.alpha > 0.25);
    for (final MapEntry(key: cle, value: n) in _noms.entries) {
      final vers = n.voulu ? n.force : 0.0;
      n.alpha +=
          (vers - n.alpha) *
          (1 - math.exp(-dt / (n.voulu ? (partants ? 0.5 : 0.15) : 0.05)));
      final point = n.point, ecart = n.ecart;
      final a = n.alpha * presence;
      if (a < 0.02 || point == null || ecart == null) {
        if (!n.voulu) partis.add(cle);
        continue;
      }
      p.placer(point);
      final place = Offset(p.x, p.y) + ecart;
      // Posé sur un pixel juste, il reste net.
      final coin = place - const Offset(_Nom.marge, _Nom.marge);
      c.drawImageRect(
        n.image,
        Offset.zero & Size(n.image.width.toDouble(), n.image.height.toDouble()),
        Offset(
              (coin.dx * dpr).roundToDouble() / dpr,
              (coin.dy * dpr).roundToDouble() / dpr,
            ) &
            Size(n.image.width / dpr, n.image.height / dpr),
        Paint()
          ..color = Color.fromRGBO(255, 255, 255, a.clamp(0.0, 1.0))
          ..filterQuality = FilterQuality.low,
      );
    }
    for (final cle in partis) {
      final n = _noms.remove(cle)!;
      n.image.dispose();
    }
  }

  _Nom _nom(AmasNuit a) {
    const ombres = [
      Shadow(color: NuitDuCiel.ombreNom, blurRadius: 3),
      Shadow(color: NuitDuCiel.ombreNom, blurRadius: 10),
    ];
    TextPainter ecrire(String texte, TextStyle style) => TextPainter(
      text: TextSpan(text: texte, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 170);
    final nom = ecrire(
      a.nom,
      TextStyle(
        fontFamily: TablTokens.police,
        fontSize: a.tables >= 20
            ? NuitDuCiel.tailleGrandNom
            : NuitDuCiel.tailleNom,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.2,
        color: NuitDuCiel.nom,
        shadows: ombres,
      ),
    );
    final detail = ecrire(
      a.detail,
      const TextStyle(
        fontFamily: TablTokens.police,
        fontSize: NuitDuCiel.tailleDetail,
        fontWeight: FontWeight.w500,
        height: 1.25,
        color: NuitDuCiel.detail,
        shadows: ombres,
      ),
    );
    final l = math.max(nom.width, detail.width), h = nom.height + detail.height;
    final e = ui.PictureRecorder();
    final c = Canvas(e)
      ..scale(dpr)
      ..translate(_Nom.marge, _Nom.marge);
    nom.paint(c, Offset((l - nom.width) / 2, 0));
    detail.paint(c, Offset((l - detail.width) / 2, nom.height));
    nom.dispose();
    detail.dispose();
    final dessin = e.endRecording();
    final image = dessin.toImageSync(
      ((l + 2 * _Nom.marge) * dpr).ceil(),
      ((h + 2 * _Nom.marge) * dpr).ceil(),
    );
    dessin.dispose();
    return _Nom(image, Size(l, h));
  }

  // -------------------------------------------------------------------
  //  Les images, dessinées une fois
  // -------------------------------------------------------------------

  /// Les trois formes du ciel côte à côte, en blanc : une lueur, un point
  /// et un éclat à quatre branches.
  static ui.Image _dessinerFormes() {
    final e = ui.PictureRecorder();
    final c = Canvas(e);
    Color blanc(double a) => Color.fromRGBO(255, 255, 255, a);
    c.drawRect(
      _Lot.lueur,
      Paint()
        ..shader = ui.Gradient.radial(
          _Lot.lueur.center,
          64,
          [blanc(0.95), blanc(0.46), blanc(0.16), blanc(0.045), blanc(0)],
          const [0, 0.13, 0.34, 0.62, 1],
        ),
    );
    c.drawRect(
      _Lot.rond,
      Paint()
        ..shader = ui.Gradient.radial(
          _Lot.rond.center,
          32,
          [blanc(1), blanc(1), blanc(0)],
          const [0, 0.55, 0.82],
        ),
    );
    final m = _Lot.branches.center;
    void branche(double angle, double longueur, double epaisseur, double a) {
      c
        ..save()
        ..translate(m.dx, m.dy)
        ..rotate(angle);
      c.drawPath(
        Path()
          ..moveTo(-longueur, 0)
          ..quadraticBezierTo(0, -epaisseur * 0.25, 0, -epaisseur)
          ..quadraticBezierTo(0, -epaisseur * 0.25, longueur, 0)
          ..quadraticBezierTo(0, epaisseur * 0.25, 0, epaisseur)
          ..quadraticBezierTo(0, epaisseur * 0.25, -longueur, 0)
          ..close(),
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.9)
          ..shader = ui.Gradient.radial(
            Offset.zero,
            longueur,
            [blanc(a), blanc(a * 0.55), blanc(0)],
            const [0, 0.35, 1],
          ),
      );
      c.restore();
    }

    branche(0, 124, 7, 1);
    branche(math.pi / 2, 124, 7, 1);
    branche(math.pi / 4, 46, 5, 0.5);
    branche(-math.pi / 4, 46, 5, 0.5);
    final image = e.endRecording();
    final rendu = image.toImageSync(512, 256);
    image.dispose();
    return rendu;
  }

  static List<_Lointaine> _semer() {
    final h = math.Random(20261103);
    return [
      for (var i = 0; i < 240; i++)
        (
          x: h.nextDouble(),
          y: h.nextDouble(),
          r: 0.45 + math.pow(h.nextDouble(), 5) * 1.25,
          a: 0.25 + h.nextDouble() * 0.65,
          f: 0.5 + h.nextDouble() * 1.9,
          ph: h.nextDouble() * 6.283,
          teinte: NuitDuCiel.etoiles[i % NuitDuCiel.etoiles.length],
        ),
    ];
  }
}

/// Des lueurs posées d'un coup, en lumière qui s'additionne.
class _Lot {
  static const lueur = Rect.fromLTWH(0, 0, 128, 128);
  static const rond = Rect.fromLTWH(128, 0, 64, 64);
  static const branches = Rect.fromLTWH(256, 0, 256, 256);

  final _ou = <RSTransform>[];
  final _quoi = <Rect>[];
  final _teintes = <Color>[];

  void halo(double x, double y, double rayon, Color teinte, double a) =>
      _poser(lueur, 64, x, y, rayon / 64, teinte, a);

  void point(double x, double y, double rayon, Color teinte, double a) =>
      // Le rond plein fait les deux tiers de son image.
      _poser(rond, 32, x, y, rayon / 21, teinte, a);

  void eclat(double x, double y, double rayon, Color teinte, double a) =>
      _poser(branches, 128, x, y, rayon / 124, teinte, a);

  void _poser(
    Rect forme,
    double milieu,
    double x,
    double y,
    double echelle,
    Color teinte,
    double a,
  ) {
    if (a < 0.004 || echelle <= 0) return;
    _ou.add(
      RSTransform(echelle, 0, x - milieu * echelle, y - milieu * echelle),
    );
    _quoi.add(forme);
    _teintes.add(teinte.withValues(alpha: math.min(1, a)));
  }

  void peindre(Canvas c, ui.Image formes) {
    if (_ou.isEmpty) return;
    c.drawAtlas(
      formes,
      _ou,
      _quoi,
      _teintes,
      BlendMode.modulate,
      null,
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.medium,
    );
  }
}

/// Des traits et un bord de lumière, en une seule maille : dessinés un à un,
/// ils coûtaient plus que tout le reste du ciel.
class _Maille {
  final _points = <double>[];
  final _teintes = <int>[];
  final _coins = <int>[];

  /// En travers d'un fil : un cœur fin, puis une lueur qui s'éteint.
  static const _travers = [
    (-3.4, 0.0),
    (-1.05, 0.13),
    (-0.32, 0.66),
    (0.32, 0.66),
    (1.05, 0.13),
    (3.4, 0.0),
  ];

  static int _argb(Color teinte, double a) =>
      teinte.withValues(alpha: a.clamp(0.0, 1.0)).toARGB32();

  void _relier(int avant, int ici, int nombre) {
    for (var j = 0; j < nombre - 1; j++) {
      _coins
        ..add(avant + j)
        ..add(avant + j + 1)
        ..add(ici + j)
        ..add(avant + j + 1)
        ..add(ici + j + 1)
        ..add(ici + j);
    }
  }

  /// Le fil qui passe par les [n] premiers points, plus pâle là où la
  /// Terre le cache ([vu]).
  void ruban(
    Float64List x,
    Float64List y,
    Float64List vu,
    int n,
    Color teinte,
    double a,
  ) {
    // Les coins se comptent sur 16 bits.
    if (n < 2 || _points.length ~/ 2 + n * _travers.length > 65000) return;
    for (var i = 0; i < n; i++) {
      final g = math.max(0, i - 1), d = math.min(n - 1, i + 1);
      var nx = -(y[d] - y[g]), ny = x[d] - x[g];
      final l = math.sqrt(nx * nx + ny * ny);
      if (l > 1e-9) {
        nx /= l;
        ny /= l;
      }
      final ici = _points.length ~/ 2;
      for (final (ecart, part) in _travers) {
        _points
          ..add(x[i] + nx * ecart)
          ..add(y[i] + ny * ecart);
        _teintes.add(_argb(teinte, part * a * vu[i]));
      }
      if (i > 0) _relier(ici - _travers.length, ici, _travers.length);
    }
  }

  /// Le bord de la Terre : un trait vif et son halo, plus clairs du côté du
  /// soleil.
  void anneau(Offset centre, double rayon) {
    const soleil = math.pi * 1.28;
    const profil = [
      (-17.0, 0.0),
      (-8.0, 0.07),
      (-3.0, 0.20),
      (-1.1, 0.42),
      (-0.4, 1.0),
      (0.4, 1.0),
      (1.1, 0.42),
      (3.0, 0.20),
      (8.0, 0.07),
      (17.0, 0.0),
    ];
    const tours = 144;
    for (var i = 0; i <= tours; i++) {
      final angle = i * 2 * math.pi / tours;
      final face = 0.5 + 0.5 * math.cos(angle - soleil);
      final clarte = 0.10 + 0.90 * math.pow(face, 2.2);
      final teinte = Color.lerp(NuitDuCiel.air, NuitDuCiel.aurore, face)!;
      final ici = _points.length ~/ 2;
      for (final (ecart, part) in profil) {
        final r = rayon + ecart;
        _points
          ..add(centre.dx + math.cos(angle) * r)
          ..add(centre.dy + math.sin(angle) * r);
        _teintes.add(_argb(teinte, part * clarte));
      }
      if (i > 0) _relier(ici - profil.length, ici, profil.length);
    }
  }

  void peindre(Canvas c) {
    if (_coins.isEmpty) return;
    final maille = ui.Vertices.raw(
      VertexMode.triangles,
      Float32List.fromList(_points),
      colors: Int32List.fromList(_teintes),
      indices: Uint16List.fromList(_coins),
    );
    c.drawVertices(maille, BlendMode.dst, Paint()..blendMode = BlendMode.plus);
    maille.dispose();
  }
}

/// La Voie lactée : des nuages de lumière le long d'un ruban, et des
/// milliers d'étoiles trop petites pour compter.
ui.Image dessinerVoieLactee() {
  const l = 620.0, h = 1080.0;
  final e = ui.PictureRecorder();
  final c = Canvas(e);
  final hasard = math.Random(20261217);
  double gauss() =>
      (hasard.nextDouble() + hasard.nextDouble() + hasard.nextDouble()) / 1.5 -
      1;
  // Le ruban monte de gauche à droite, en ondulant un peu.
  Offset ruban(double t, double ecart) {
    final x = l * (-0.12 + 1.24 * t);
    final y = h * (0.80 - 0.62 * t) + 50 * math.sin(t * 5);
    return Offset(x + ecart * 0.45, y + ecart);
  }

  // Une seule lueur, posée à toutes les tailles : des centaines de
  // dégradés superposés laissaient voir leur trame.
  final brume = _dessinerBrume();
  void nuage(Offset o, double r, Color teinte, double a) => c.drawImageRect(
    brume,
    const Rect.fromLTWH(0, 0, 256, 256),
    Rect.fromCircle(center: o, radius: r),
    Paint()
      ..blendMode = BlendMode.plus
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.mode(
        teinte.withValues(alpha: a),
        BlendMode.modulate,
      ),
  );

  for (var i = 0; i < 150; i++) {
    final t = hasard.nextDouble();
    nuage(
      ruban(t, gauss() * 190),
      70 + 130 * hasard.nextDouble(),
      Color.lerp(
        NuitDuCiel.voieFroide,
        NuitDuCiel.voieVive,
        hasard.nextDouble(),
      )!,
      0.045,
    );
  }
  for (var i = 0; i < 90; i++) {
    final t = 0.5 + gauss() * 0.45;
    nuage(
      ruban(t, gauss() * 75),
      24 + 60 * hasard.nextDouble(),
      NuitDuCiel.voieChaude,
      0.055,
    );
  }
  // Les traînées sombres au milieu.
  for (var i = 0; i < 46; i++) {
    final o = ruban(hasard.nextDouble(), 12 + gauss() * 46);
    c.drawImageRect(
      brume,
      const Rect.fromLTWH(0, 0, 256, 256),
      Rect.fromCircle(center: o, radius: 20 + 46 * hasard.nextDouble()),
      Paint()
        ..blendMode = BlendMode.dstOut
        ..filterQuality = FilterQuality.medium
        ..color = const Color(0x4D000000),
    );
  }
  for (var i = 0; i < 2600; i++) {
    final dansLeRuban = i % 4 != 0;
    final o = dansLeRuban
        ? ruban(hasard.nextDouble(), gauss() * 150)
        : Offset(hasard.nextDouble() * l, hasard.nextDouble() * h);
    final a = 0.10 + 0.5 * math.pow(hasard.nextDouble(), 3);
    c.drawCircle(
      o,
      0.35 + 0.5 * hasard.nextDouble(),
      Paint()
        ..color = NuitDuCiel.etoiles[i % NuitDuCiel.etoiles.length].withValues(
          alpha: a,
        ),
    );
  }
  final image = e.endRecording();
  final rendu = image.toImageSync(l.round(), h.round());
  image.dispose();
  brume.dispose();
  return rendu;
}

ui.Image _dessinerBrume() {
  final e = ui.PictureRecorder();
  Canvas(e).drawRect(
    const Rect.fromLTWH(0, 0, 256, 256),
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(128, 128),
        128,
        const [
          Color(0xFFFFFFFF),
          Color(0x73FFFFFF),
          Color(0x1AFFFFFF),
          Color(0x00FFFFFF),
        ],
        const [0, 0.4, 0.75, 1],
      ),
  );
  final image = e.endRecording();
  final rendu = image.toImageSync(256, 256);
  image.dispose();
  return rendu;
}
