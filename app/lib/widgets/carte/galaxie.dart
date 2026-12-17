import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../theme/carte_tables.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';
import 'calques_tables.dart' show CameraCarte;
import 'ciel_de_nuit.dart' show dessinerVoieLactee;
import 'cosmos.dart';
import 'nebuleuse.dart';
import 'planete.dart';
import 'projection_ciel.dart';

/// La planète d'une personne.
class PlaneteVue {
  const PlaneteVue({
    required this.cle,
    required this.nom,
    required this.photoUrl,
    required this.etoiles,
    required this.liens,
    this.place = (x: 0, y: 0, z: 0),
    this.groupe = 0,
    this.centre = (latitude: 20, longitude: 0),
  });

  /// Le point de sa Terre qu'elle nous montre, et où l'on y arrive.
  final ({double latitude, double longitude}) centre;

  /// Où elle flotte, moi au centre ; et sa nébuleuse.
  final ({double x, double y, double z}) place;
  final int groupe;

  final String cle;
  final String nom;
  final String? photoUrl;

  /// La plus brillante d'abord : la planète la montre de face.
  final List<({double latitude, double longitude, int tables})> etoiles;
  final List<(int, int)> liens;
}

/// Deux doigts qui continuent de pincer alors que la Terre est déjà toute
/// petite : on s'en éloigne encore.
class ControleurGalaxie {
  _TablGalaxieState? _etat;

  /// [cran] : de combien on a dézoomé de plus, en niveaux de zoom.
  void eloigner(double cran) => _etat?._eloigner(cran);
  void relacher() => _etat?._relacher();
  void fermer() => _etat?._fermer();

  /// Se reposer sur la planète d'où l'on vient.
  void revenir() => _etat?._revenir();

  /// On est entre les planètes, plus devant l'une d'elles.
  final ouverte = ValueNotifier(false);
}

/// Plus loin que la Terre entière : la mienne n'est plus qu'une planète
/// parmi celles des personnes que je suis, dans une galaxie qu'on tourne du
/// doigt. En toucher une y plonge
/// ([onPlanete]) ; la mienne, ou deux doigts qui s'écartent, me ramène.
///
/// Posée sur la carte, et invisible tant qu'on ne s'est pas éloigné.
class TablGalaxie extends StatefulWidget {
  const TablGalaxie({
    super.key,
    required this.controleur,
    required this.moi,
    required this.autres,
    this.filaments = const [],
    required this.terres,
    required this.camera,
    required this.onPlanete,
    this.foyer = '',
    this.zoomArrivee = 0.95,
    this.margeHaut = 0,
    this.margeBas = 0,
  });

  final ControleurGalaxie controleur;
  final PlaneteVue moi;

  /// Vide : on ne s'éloigne pas.
  final List<PlaneteVue> autres;

  /// Qui est relié à qui (leur rang dans [autres], -1 pour moi), et de 0 à
  /// 1, à quel point.
  final List<({int de, int vers, double force})> filaments;

  /// Les côtes : latitude, longitude, latitude…
  final List<Float64List> terres;

  /// Ce que montre la carte : ma planète en part, sans un saut.
  final ValueListenable<CameraCarte?> camera;

  /// La planète que montre la carte, par sa clé (la mienne, ou celle d'une
  /// personne) : on s'en éloigne. `null` : aucune.
  final String? foyer;

  /// Le zoom de la carte où l'on se pose sur une planète.
  final double zoomArrivee;

  /// On part vers une planète, par sa clé : la carte doit devenir la sienne
  /// avant qu'on arrive.
  final ValueChanged<String> onPlanete;
  final double margeHaut;
  final double margeBas;

  @override
  State<TablGalaxie> createState() => _TablGalaxieState();
}

class _TablGalaxieState extends State<TablGalaxie>
    with TickerProviderStateMixin {
  /// De 0 (devant une Terre) à 1 (dans la galaxie).
  late final _recul = AnimationController(vsync: this);

  /// La planète qu'on quitte, ou vers laquelle on vole (-1 : la mienne).
  int _foyer = -1;

  /// On vole vers [_foyer].
  bool _vol = false;

  /// Dans la galaxie : le point qu'on regarde, et de combien on s'en est
  /// approché (1 : tout le monde tient dans l'écran).
  double _visex = 0, _visey = 0, _visez = 0;
  double _approche = 1;
  static const _approcheMax = 9.0;

  late final Ticker _ticker = createTicker(_tic);
  final _battement = ValueNotifier<int>(0);
  Duration _avant = Duration.zero;
  double _temps = 0;
  Duration _derniere = Duration.zero;

  /// Les planètes se balancent : on voit toujours où chacun a mangé.
  double _balance = 0;

  /// D'où l'on regarde : on tourne autour de moi.
  double _tour = 0, _penche = _pencheDepart;
  Offset _elan = Offset.zero;
  static const _pencheDepart = 0.12;
  static const _parPoint = 0.0062;
  Nebuleuse? _nebuleuse;

  /// Un nom caché par un autre s'efface peu à peu.
  final _noms = <int, double>{};
  double _depuis = 1;
  bool _pince = false;

  /// Le monde à plat que portent les planètes, et les villes de chacune.
  ui.Image? _monde;
  final _villes = <int, ui.Image>{};
  ui.Image? _voie;
  CameraCarte? _depart;

  static const _rayonMoi = 33.0;

  /// Combien de niveaux de zoom séparent ma Terre de toutes les autres.
  static const _crans = 1.2;

  @override
  void initState() {
    super.initState();
    widget.controleur._etat = this;
    _mesurer();
    _preparerNuages();
    _recul.addListener(_bouge);
  }

  void _preparerNuages() {
    if (widget.autres.isNotEmpty) Cosmos.preparer();
  }

  Nebuleuse _composer() {
    final moi = (
      x: 0.0,
      y: 0.0,
      z: 0.0,
      teinte: NuitDuCiel.maPlanete.air,
      taille: _rayonMoi,
      groupe: -1,
    );
    final foyers = [
      for (final (i, p) in widget.autres.indexed)
        (
          x: p.place.x,
          y: p.place.y,
          z: p.place.z,
          teinte: _teinte(p).air,
          taille: _rayonDe(i),
          groupe: p.groupe,
        ),
    ];
    return Nebuleuse(
      ampleur: (_etendue / 360).clamp(1.0, 1.8),
      foyers: foyers,
      filaments: [
        for (final l in widget.filaments)
          (
            de: l.de < 0 ? moi : foyers[l.de],
            vers: l.vers < 0 ? moi : foyers[l.vers],
            force: l.force,
          ),
      ],
    );
  }

  static TeintePlanete _teinte(PlaneteVue p) =>
      NuitDuCiel.planetes[p.groupe % NuitDuCiel.planetes.length];

  @override
  void didUpdateWidget(TablGalaxie ancien) {
    super.didUpdateWidget(ancien);
    if (!identical(ancien.controleur, widget.controleur)) {
      widget.controleur._etat = this;
    }
    if (!identical(ancien.autres, widget.autres) ||
        !identical(ancien.terres, widget.terres) ||
        !identical(ancien.moi, widget.moi)) {
      _oublierImages();
      _mesurer();
      _nebuleuse?.dispose();
      _nebuleuse = _loin ? _composer() : null;
      if (!_vol) _foyer = _rang(widget.foyer) ?? -1;
      if (_foyer >= widget.autres.length) _foyer = -1;
      _preparerNuages();
    }
  }

  @override
  void dispose() {
    if (identical(widget.controleur._etat, this)) {
      widget.controleur._etat = null;
    }
    _ticker.dispose();
    _recul.dispose();
    _battement.dispose();
    _oublierImages();
    _nebuleuse?.dispose();
    _voie?.dispose();
    super.dispose();
  }

  final _imagesNoms = <String, ui.Image>{};

  Widget _nom(PlaneteVue p) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final image = _imagesNoms[p.cle] ??= _dessinerNom(
      p.nom,
      dpr,
      MediaQuery.textScalerOf(context),
    );
    return RawImage(
      image: image,
      width: image.width / dpr,
      height: image.height / dpr,
    );
  }

  void _oublierImages() {
    for (final i in _imagesNoms.values) {
      i.dispose();
    }
    _imagesNoms.clear();
    for (final i in _villes.values) {
      i.dispose();
    }
    _villes.clear();
    _monde?.dispose();
    _monde = null;
  }

  bool get _loin => _recul.value > 0;

  int? _rang(String? cle) {
    if (cle == null) return null;
    if (cle == widget.moi.cle) return -1;
    final i = widget.autres.indexWhere((p) => p.cle == cle);
    return i < 0 ? null : i;
  }

  PlaneteVue _quelle(int i) => i < 0 ? widget.moi : widget.autres[i];

  void _eloigner(double cran) {
    if (widget.autres.isEmpty ||
        !Cosmos.pret ||
        _vol ||
        _rang(widget.foyer) == null) {
      return;
    }
    _recul.stop();
    _recul.value = (cran / _crans).clamp(0.0, 1.0);
  }

  void _relacher() {
    if (_recul.value == 0 || _vol) return;
    _allerA(_recul.value > 0.22 ? 1 : 0);
  }

  void _allerA(double ou) => _recul.animateTo(
    ou,
    duration: Duration(
      milliseconds: 250 + (550 * (ou - _recul.value).abs()).round(),
    ),
    curve: Curves.easeOutCubic,
  );

  void _fermer() {
    if (_vol) return;
    _recul.value = 0;
  }

  void _revenir() => _plonger(_rang(widget.foyer) ?? -1);

  /// Rien ne tourne tant qu'on est devant ma Terre.
  void _bouge() {
    if (_loin && !_ticker.isActive) {
      _depart = widget.camera.value;
      _foyer = _rang(widget.foyer) ?? -1;
      _visex = _visey = _visez = 0;
      // D'abord les plus proches ; on recule encore pour voir tout le monde.
      final tous =
          VueGalaxie.reculPose / _reculTous(MediaQuery.sizeOf(context));
      _approche = math.max(1, 0.72 / tous);
      _eclairer(_foyer);
      _elan = Offset.zero;
      _tour = 0;
      _penche = _pencheDepart;
      _noms.clear();
      _nebuleuse ??= _composer();
      _avant = _derniere = Duration.zero;
      _voie ??= dessinerVoieLactee();
      _monde ??= dessinerMonde(widget.terres, Cosmos.nuages!);
      _ticker.start();
      setState(() {});
    } else if (!_loin && _ticker.isActive) {
      _ticker.stop();
      setState(() {});
    }
    // Les boutons partent dès qu'on s'éloigne, et reviennent à l'arrivée.
    widget.controleur.ouverte.value = _recul.value > (_vol ? 0.12 : 0.3);
    _battement.value++;
  }

  void _tic(Duration ecoule) {
    final dt = ((ecoule - _avant).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _avant = ecoule;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _temps += dt;
      if (!_vol) _balance += dt;
      if (!_tenu && !_vol) _tour += 0.035 * dt / _approche;
    }
    if (!_tenu && _elan.distance > 4) {
      _tourner(_elan * dt);
      _elan *= math.exp(-2.4 * dt);
    }
    _nebuleuse?.alleger(((ecoule - _derniere).inMicroseconds) / 1e3);
    _derniere = ecoule;
    _effacerNoms(dt);
    if (!_tenu && !_vol) _ramener(dt);
    // Une planète s'allume par image : rien ne se fige.
    final manque = [
      for (var i = -1; i < widget.autres.length; i++)
        if (!_villes.containsKey(i)) i,
    ].firstOrNull;
    if (manque != null) _eclairer(manque);
    _monde ??= dessinerMonde(widget.terres, Cosmos.nuages!);
    _battement.value++;
  }

  bool _tenu = false;

  void _tourner(Offset de) {
    _tour -= de.dx * _parPoint;
    _penche = (_penche + de.dy * _parPoint).clamp(-1.0, 1.0);
  }

  /// Des tailles franchement inégales : qui mange beaucoup dehors pèse.
  double _rayonDe(int i) {
    if (i < 0) return _rayonMoi;
    final n = widget.autres[i].etoiles.fold(0, (n, e) => n + e.tables);
    final gros = (math.log(1 + n) / 5).clamp(0.0, 1.0);
    return 10 + 27 * gros * math.sqrt(gros);
  }

  /// Les villes d'une planète ; tout près, avec plus de détails.
  void _eclairer(int i) {
    final p = _quelle(i);
    _villes[i]?.dispose();
    _villes[i] = dessinerVilles(
      p.etoiles,
      p.liens,
      i == _foyer ? 1024 : (widget.autres.length > 40 ? 384 : 512),
    );
  }

  /// On ne se perd pas dans le vide : reculé, on revient au milieu.
  void _ramener(double dt) {
    final loin = math.sqrt(_visex * _visex + _visey * _visey + _visez * _visez);
    final permis = _etendue * (1.15 * (1 - 1 / _approche)).clamp(0.0, 1.0);
    if (loin > permis + 0.5) {
      final f = 1 - (1 - permis / loin) * (1 - math.exp(-7 * dt));
      _visex *= f;
      _visey *= f;
      _visez *= f;
    }
    if (_approche < 1) _approche += (1 - _approche) * (1 - math.exp(-8 * dt));
  }

  double _etendue = 1, _largeur = 1, _hauteur = 1;

  void _mesurer() {
    _etendue = _largeur = _hauteur = 1;
    for (final p in widget.autres) {
      final (:x, :y, :z) = p.place;
      _etendue = math.max(_etendue, math.sqrt(x * x + y * y + z * z));
      _largeur = math.max(_largeur, x.abs());
      _hauteur = math.max(_hauteur, y.abs());
    }
  }

  /// D'ici, on voit tout le monde.
  double _reculTous(Size taille) {
    final libre = taille.height - widget.margeHaut - widget.margeBas;
    final echelle = math.min(
      (taille.width / 2 - 34) / _largeur,
      (libre / 2 - 46) / _hauteur,
    );
    return VueGalaxie.reculPose / echelle.clamp(0.2, 1.2);
  }

  /// On s'envole vers une planète ; on s'y pose comme on en est parti.
  void _plonger(int i) {
    if (_vol || _recul.value < 0.6) return;
    _foyer = i;
    _vol = true;
    _pince = false;
    _elan = Offset.zero;
    final la = _quelle(i).centre, c = widget.camera.value;
    // La carte telle qu'elle sera à l'arrivée.
    _depart = c == null
        ? null
        : (
            latitude: la.latitude,
            longitude: la.longitude,
            zoom: widget.zoomArrivee,
            largeur: c.largeur,
            hauteur: c.hauteur,
            margeHaut: 0.0,
            margeBas: 0.0,
            margeGauche: 0.0,
            margeDroite: 0.0,
            cap: 0.0,
          );
    _eclairer(i);
    widget.onPlanete(_quelle(i).cle);
    _recul
        .animateTo(
          0,
          // Sans animations (réglage du téléphone) : on y est vite.
          duration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 350 : 1700,
          ),
          curve: Curves.easeInOutCubic,
        )
        .whenCompleteOrCancel(() => _vol = false);
  }

  /// Un doigt tourne autour de ce qu'on regarde ; deux doigts s'approchent
  /// de ce qu'il y a dessous, et s'y promènent. Assez près d'une planète,
  /// on y entre.
  void _pincer(ScaleUpdateDetails d) {
    if (_vol) return;
    if (d.pointerCount < 2) {
      if (!_pince) _tourner(d.focalPointDelta);
      return;
    }
    if (_recul.value < 1) _recul.value = 1;
    if (!_pince) {
      _pince = true;
      _depuis = 1;
      _viser(d.localFocalPoint);
    }
    final fois = (d.scale / _depuis).clamp(0.5, 2.0);
    _depuis = d.scale;
    final avant = _vue(_taille);
    final s0 = VueGalaxie.reculPose / avant.recul;
    _approche = (_approche * fois).clamp(0.8, _approcheMax);
    final s1 = VueGalaxie.reculPose / _vue(_taille).recul;
    // Ce qui est sous les doigts y reste.
    final bras = d.localFocalPoint - avant.milieu;
    _glisser(avant, bras * (1 / s0 - 1 / s1) - d.focalPointDelta / s1);
    if (fois <= 1) return;
    final vue = _vue(_taille);
    for (var i = -1; i < widget.autres.length; i++) {
      final p = _quelle(i).place;
      vue.placer(p.x, p.y, p.z);
      if (_rayonDe(i) * vue.echelle > _taille.width * 0.3 &&
          (Offset(vue.x, vue.y) - d.localFocalPoint).distance <
              _taille.width * 0.5) {
        _plonger(i);
        return;
      }
    }
  }

  void _glisser(VueGalaxie vue, Offset de, [double profondeur = 0]) {
    final v = vue.versGalaxie(de.dx, de.dy, profondeur);
    _visex += v.x;
    _visey += v.y;
    _visez += v.z;
  }

  /// Le point qu'on regarde passe à la profondeur de la planète sous les
  /// doigts, sans que rien ne bouge à l'écran : c'est d'elle qu'on
  /// s'approche.
  void _viser(Offset doigts) {
    final vue = _vue(_taille);
    var pres = 110.0;
    double? recul;
    for (var i = -1; i < widget.autres.length; i++) {
      final p = _quelle(i).place;
      vue.placer(p.x, p.y, p.z);
      if (vue.echelle == 0) continue;
      final ecart = (Offset(vue.x, vue.y) - doigts).distance;
      if (ecart > pres) continue;
      pres = ecart;
      recul = VueGalaxie.reculPose / vue.echelle;
    }
    if (recul == null) return;
    _glisser(vue, Offset.zero, recul - vue.recul);
    _approche = _reculTous(_taille) / recul;
  }

  void _finirGeste(ScaleEndDetails d) {
    _tenu = false;
    if (_vol) return;
    if (_pince) {
      _pince = false;
      return;
    }
    _elan = d.velocity.pixelsPerSecond;
  }

  @override
  Widget build(BuildContext context) {
    if (!_loin) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, contraintes) => AnimatedBuilder(
        animation: _battement,
        builder: (context, _) => _scene(contraintes.biggest),
      ),
    );
  }

  static double _lisse(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  VueGalaxie _vue(Size taille) {
    final r = _recul.value, e = _lisse(0, 1, r);
    final camera = _depart ?? widget.camera.value;
    final terre = camera == null ? null : ProjectionCiel(camera);
    final bord = terre?.bord ?? 170.0;
    // On recule pour de vrai : les planètes passent à côté de nous.
    final pres = VueGalaxie.reculPose * _rayonDe(_foyer) / bord;
    final loin = _reculTous(taille) / _approche;
    // En volant vers une planète, on la met d'abord au milieu.
    final v = _vol ? _lisse(0.3, 1, r) : _lisse(0, 1, r);
    final p = _quelle(_foyer).place;
    return VueGalaxie(
      milieu: Offset.lerp(
        terre == null ? taille.center(Offset.zero) : Offset(terre.cx, terre.cy),
        Offset(
          taille.width / 2,
          (widget.margeHaut + taille.height - widget.margeBas) / 2,
        ),
        v,
      )!,
      tour: _tour,
      penche: _penche,
      recul: pres * math.exp(math.log(loin / pres) * e),
      vise: (
        x: p.x + (_visex - p.x) * v,
        y: p.y + (_visey - p.y) * v,
        z: p.z + (_visez - p.z) * v,
      ),
    );
  }

  Size _taille = Size.zero;

  /// La photo de profil, à cheval sur le bas de la planète : on reconnaît
  /// les gens, même de très loin.
  static double _tete(double rayon) => (rayon * 0.46).clamp(10.0, 24.0);
  static double _sousLaTete(double rayon) => rayon * 0.9 + _tete(rayon) + 4;

  static double _largeNom(PlaneteVue p) => math.min(96, p.nom.length * 7.6) + 8;

  /// Qui on reconnaît : les planètes proches, les grosses d'un peu plus
  /// loin. Les autres n'ont ni photo ni pseudo, pour ne pas surcharger le
  /// ciel ; il suffit de s'en approcher.
  double _proche(int i, double echelle) => i < 0
      ? 1
      : _lisse(0.72, 0.88, echelle * (0.7 + 0.5 * _rayonDe(i) / _rayonMoi));

  /// Les noms devant cachent ceux de derrière : deux pseudos ne se
  /// marchent jamais dessus.
  void _effacerNoms(double dt) {
    if (_taille == Size.zero) return;
    final vue = _vue(_taille);
    final poses = <({int i, Offset ou, double r, double loin})>[];
    for (var i = -1; i < widget.autres.length; i++) {
      final p = i < 0 ? widget.moi.place : widget.autres[i].place;
      vue.placer(p.x, p.y, p.z);
      if (vue.echelle == 0) continue;
      poses.add((
        i: i,
        ou: Offset(vue.x, vue.y),
        r: _rayonDe(i) * vue.echelle,
        loin: -vue.echelle,
      ));
    }
    poses.sort((a, b) => a.loin.compareTo(b.loin));
    final pris = <Rect>[];
    for (final p in poses) {
      final nom = Rect.fromCenter(
        center: p.ou + Offset(0, _sousLaTete(p.r) + 9),
        width: _largeNom(p.i < 0 ? widget.moi : widget.autres[p.i]),
        height: 18,
      );
      final tete = Rect.fromCircle(
        center: p.ou + Offset(0, p.r * 0.9),
        radius: _tete(p.r),
      );
      final libre =
          _proche(p.i, -p.loin) > 0 &&
          !pris.any((r) => r.overlaps(nom) || r.overlaps(tete));
      pris.add(Rect.fromCircle(center: p.ou, radius: p.r * 0.8));
      if (libre) {
        pris
          ..add(nom)
          ..add(tete);
      }
      final la = _noms[p.i] ?? 0;
      _noms[p.i] = (la + (libre ? 1 : -1) * dt * 4).clamp(0.0, 1.0);
    }
  }

  Widget _scene(Size taille) {
    _taille = taille;
    final r = _recul.value;
    final vue = _vue(taille);
    final voile = _lisse(0, 0.14, r);
    final noms = _lisse(0.55, 0.95, r);

    final planetes = <({double loin, Widget quoi})>[];
    for (var i = -1; i < widget.autres.length; i++) {
      final moi = i < 0;
      final p = moi ? widget.moi : widget.autres[i];
      final ph = i * 1.7, flotte = i == _foyer ? 0.0 : 3.0 * r;
      vue.placer(
        p.place.x + flotte * math.sin(_temps * 0.5 + ph),
        p.place.y + flotte * math.sin(_temps * 0.37 + ph * 1.3),
        p.place.z,
      );
      if (vue.echelle == 0) continue;
      // Celle où l'on va reste nette jusqu'au bout.
      final vu = i == _foyer ? 1.0 : vue.vu;
      final rayon = _rayonDe(i) * vue.echelle;
      final large = rayon * PeintrePlanete.cadre;
      final ou = Offset(vue.x, vue.y);
      if (vu < 0.02 ||
          ou.dx < -large ||
          ou.dx > taille.width + large ||
          ou.dy < -large - 40 ||
          ou.dy > taille.height + large) {
        continue;
      }
      planetes.add((
        loin: vue.echelle,
        quoi: _planete(
          i,
          p,
          ou,
          rayon,
          vu: vu,
          nom: noms * (_noms[i] ?? 0) * _proche(i, vue.echelle),
          pose: _pose(i, p, vue, r, vu: vu),
          taille: taille,
        ),
      ));
    }
    planetes.sort((a, b) => a.loin.compareTo(b.loin));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: (_) {
        _elan = Offset.zero;
        _tenu = true;
      },
      onScaleUpdate: _pincer,
      onScaleEnd: _finirGeste,
      child: Opacity(
        opacity: voile,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _Espace(
                    _voie,
                    _nebuleuse,
                    vue,
                    _temps,
                    _lisse(0.45, 1, r),
                  ),
                ),
              ),
              for (final p in planetes) p.quoi,
            ],
          ),
        ),
      ),
    );
  }

  Widget _planete(
    int i,
    PlaneteVue p,
    Offset ou,
    double rayon, {
    required double vu,
    required double nom,
    required PosePlanete pose,
    required Size taille,
  }) {
    final moi = i < 0;
    final villes = _villes[i], monde = _monde;
    // Une petite planète se touche aussi bien qu'une grosse.
    final prise = math.max(rayon, 24.0);
    final large = math.max(rayon * PeintrePlanete.cadre, 64.0);
    final rt = _tete(rayon);
    void toucher() => _plonger(i);
    return Positioned(
      key: ValueKey(p.cle),
      left: ou.dx - large,
      top: ou.dy - large,
      width: large * 2,
      // La place du nom : hors du cadre, il ne se toucherait pas.
      height: large * 2 + 60,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          if (villes != null && monde != null)
            Positioned(
              left: large - rayon * PeintrePlanete.cadre,
              top: large - rayon * PeintrePlanete.cadre,
              width: rayon * PeintrePlanete.cadre * 2,
              height: rayon * PeintrePlanete.cadre * 2,
              child: CustomPaint(
                painter: PeintrePlanete(
                  rayon: rayon,
                  teinte: moi ? NuitDuCiel.maPlanete : _teinte(p),
                  pose: pose,
                  carte: monde,
                  villes: villes,
                  temps: _temps,
                ),
              ),
            ),
          if (nom > 0.01 && (!moi || p.photoUrl != null))
            Positioned(
              top: large + rayon * 0.9 - rt,
              child: Opacity(
                opacity: nom * vu,
                child: _Tete(
                  planete: p,
                  rayon: rt,
                  teinte: moi ? NuitDuCiel.maPlanete.air : _teinte(p).air,
                ),
              ),
            ),
          if (nom > 0.01)
            Positioned(
              top: large + _sousLaTete(rayon) - 8,
              child: Opacity(
                opacity: nom,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: toucher,
                  child: ExcludeSemantics(child: _nom(p)),
                ),
              ),
            ),
          Positioned(
            top: large - prise,
            child: Semantics(
              button: true,
              label: p.nom,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: toucher,
                child: SizedBox(
                  width: math.min(prise * 2, taille.width),
                  height: math.min(prise * 2, taille.height),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dans la galaxie, une planète penche et se balance, éclairée par le
  /// cœur ; celle qu'on quitte ou qu'on rejoint est exactement celle de la
  /// carte.
  PosePlanete _pose(
    int i,
    PlaneteVue p,
    VueGalaxie vue,
    double r, {
    required double vu,
  }) {
    final c = i == _foyer ? _depart : null;
    final libre = i == _foyer ? _lisse(0.1, 0.9, r) : 1.0;
    var distance = 6.0;
    if (c != null) {
      final d = 1 + 1.5 * c.hauteur / ProjectionCiel(c).rayon;
      distance = d + (distance - d) * libre;
    }
    final (x, y, z) = i < 0
        ? (-0.5, 0.6, 0.35)
        : vue.versLeCoeur(p.place.x, p.place.y, p.place.z);
    return (
      latitude: c?.latitude ?? p.centre.latitude.clamp(-40.0, 40.0) * 0.8,
      longitude:
          (c?.longitude ?? p.centre.longitude) +
          34 * math.sin(_balance * 0.16 + i * 2.1) * libre,
      cap: (c?.cap ?? 0) + (i < 0 ? 0 : (i * 47 % 60) - 30.0) * libre,
      distance: distance,
      // Un peu de lumière vient toujours de notre côté.
      lumiere: (x - 0.2, y + 0.3, z + 0.35),
      nuit: 1 - libre,
      // Au loin, une planète se perd dans la nuit.
      jour: i == _foyer && r < 1
          ? 1
          : (0.35 + 0.7 * vue.echelle * vue.recul / VueGalaxie.reculPose).clamp(
              0.5,
              1.0,
            ),
      vu: vu,
    );
  }
}

/// La photo de profil, cerclée de la couleur de sa planète.
class _Tete extends StatelessWidget {
  const _Tete({
    required this.planete,
    required this.rayon,
    required this.teinte,
  });

  final PlaneteVue planete;
  final double rayon;
  final Color teinte;

  /// Toujours chargée à cette taille : elle grandit sans se relire.
  static const _pose = 24.0;

  @override
  Widget build(BuildContext context) => Container(
    width: rayon * 2,
    height: rayon * 2,
    padding: const EdgeInsets.all(1.5),
    decoration: BoxDecoration(shape: BoxShape.circle, color: teinte),
    child: FittedBox(
      // Profil : la toucher mène à sa planète, comme le reste (la galaxie
      // est faite pour ça ; idée du propriétaire, 2026-12-17).
      child: TablAvatar(
        pseudo: planete.nom,
        photoUrl: planete.photoUrl,
        rayon: _pose,
      ),
    ),
  );
}

/// Le pseudo, sous la photo : une image, car son ombre floue, refaite à
/// chaque instant pour tout le monde, coûterait cher.
ui.Image _dessinerNom(String nom, double dpr, TextScaler echelle) {
  final texte = TextPainter(
    text: TextSpan(
      text: nom,
      style: const TextStyle(
        fontFamily: TablTokens.police,
        fontSize: NuitDuCiel.tailleDetail + 1.5,
        fontWeight: FontWeight.w600,
        color: NuitDuCiel.nom,
        shadows: [
          Shadow(color: NuitDuCiel.ombreNom, blurRadius: 3),
          Shadow(color: NuitDuCiel.ombreNom, blurRadius: 6),
        ],
      ),
    ),
    maxLines: 1,
    ellipsis: '…',
    textScaler: echelle,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: 110);
  final e = ui.PictureRecorder();
  texte.paint(Canvas(e)..scale(dpr), const Offset(8, 8));
  final dessin = e.endRecording();
  final image = dessin.toImageSync(
    ((texte.width + 16) * dpr).ceil(),
    ((texte.height + 16) * dpr).ceil(),
  );
  dessin.dispose();
  texte.dispose();
  return image;
}

/// Le fond : le noir, une Voie lactée très loin, puis la galaxie.
class _Espace extends CustomPainter {
  _Espace(this.voie, this.nebuleuse, this.vue, this.temps, this.filets);

  final ui.Image? voie;
  final Nebuleuse? nebuleuse;
  final VueGalaxie vue;
  final double temps;
  final double filets;

  @override
  void paint(Canvas c, Size taille) {
    final tout = Offset.zero & taille;
    c.drawRect(tout, Paint()..color = NuitDuCiel.espaceBas);
    if (voie case final v?) {
      final w = v.width.toDouble(), h = v.height.toDouble();
      final k = math.max((taille.width + 260) / w, (taille.height + 260) / h);
      c.drawImageRect(
        v,
        Rect.fromLTWH(0, 0, w, h),
        Rect.fromCenter(
          center:
              tout.center +
              Offset(120 * math.sin(vue.tour * 0.5), 90 * vue.penche),
          width: w * k,
          height: h * k,
        ),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..blendMode = BlendMode.plus
          ..color = const Color(0x66FFFFFF), // Couleur : sa force seulement.
      );
    }
    nebuleuse?.peindre(c, taille, vue, temps, filets);
  }

  @override
  bool shouldRepaint(_Espace ancien) => true;
}
