import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/menu_fiche.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';
import '../nombre_qui_monte.dart';
import 'fiche_infos.dart';

import '../../l10n/textes.dart';

/// Une ligne du classement : combien de fois, et sa place dans toute l'app
/// (« 65e · Top 5 % »).
typedef RangHabitue = ({
  String? id,
  String pseudo,
  String? photoUrl,
  int fois,
  bool moi,
  bool premier,
  String? place,
});

/// Le plus fidèle : « Ici, c'est chez Mathieu ».
typedef RoiHabitue = ({
  String pseudo,
  String? photoUrl,
  String detail,
  int fois,
});

/// Ma place : « 313e », « sur 48 210 personnes », « Top 1 % ».
typedef MaPlaceHabitue = ({String rang, String sur, String? top});

/// Le classement (maquette « 39a ») : le plus fidèle dans un bloc de nuit
/// et d'or, puis chacun sur sa piste, qui avance de son nombre de visites ;
/// en bas, ma place dans toute l'app. Tout s'anime quand on y arrive.
class TablClassementFiche extends StatelessWidget {
  const TablClassementFiche({
    super.key,
    required this.rangs,
    this.roi,
    this.maPlace,
    this.onPresse,
    this.onPresseRoi,
  });

  /// Sa tête ou son nom, en or : son profil.
  final VoidCallback? onPresseRoi;

  /// Du plus fidèle au moins fidèle.
  final List<RangHabitue> rangs;
  final RoiHabitue? roi;
  final MaPlaceHabitue? maPlace;

  /// Ouvre le profil d'un habitué ; le mien (sans id), mon onglet
  /// Profil.
  final void Function(RangHabitue rang)? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final roi = this.roi;
    final maPlace = this.maPlace;
    final plus = rangs.fold(1, (m, r) => math.max(m, r.fois));
    return TablCarteFiche(
      arrondi: 26,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (roi != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: TablAuRegard(
                builder: (context, vu) => TablVersProfil(
                  pseudo: roi.pseudo,
                  onPresse: onPresseRoi,
                  child: _BlocRoi(roi: roi, vu: vu),
                ),
              ),
            ),
          if (rangs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TablAuRegard(
                builder: (context, vu) => Column(
                  children: [
                    for (final (i, r) in rangs.indexed)
                      _Piste(
                        rang: r,
                        part: r.fois / plus,
                        vu: vu,
                        retard: Duration(milliseconds: 120 * i),
                        onPresse: onPresse == null ? null : () => onPresse!(r),
                      ),
                  ],
                ),
              ),
            ),
          if (maPlace != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CustomPaint(
                size: const Size(double.infinity, 1),
                painter: _Tirets(c.bordFort, epaisseur: 1),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: _MaPlace(place: maPlace),
            ),
          ],
        ],
      ),
    );
  }
}

/// « Ici, c'est chez Mathieu », 8 visites : sa tête dans un anneau d'or qui
/// tourne et scintille, une fois à l'arrivée puis de loin en loin.
class _BlocRoi extends StatefulWidget {
  const _BlocRoi({required this.roi, required this.vu});

  final RoiHabitue roi;
  final bool vu;

  @override
  State<_BlocRoi> createState() => _BlocRoiState();
}

class _BlocRoiState extends State<_BlocRoi>
    with SingleTickerProviderStateMixin {
  late final _eclat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  /// Un minuteur, pas une boucle : rien n'est redessiné entre deux éclats.
  Timer? _minuteur;
  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _demarrer();
  }

  @override
  void didUpdateWidget(_BlocRoi ancien) {
    super.didUpdateWidget(ancien);
    _demarrer();
  }

  void _demarrer() {
    if (!widget.vu || _minuteur != null) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _eclat.forward(from: 0);
    _minuteur = Timer.periodic(const Duration(seconds: 7), (_) {
      if (mounted && _visible) _eclat.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    _eclat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roi = widget.roi;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TablMenuFicheStyles.bordBloc),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [TablMenuFicheStyles.blocHaut, TablMenuFicheStyles.blocBas],
        ),
      ),
      child: Row(
        children: [
          _TeteRoi(roi: roi, eclat: _eclat),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr.iciCEstChez, style: TablMenuFicheStyles.chez),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    roi.pseudo,
                    maxLines: 1,
                    style: TablMenuFicheStyles.nomRoi,
                  ),
                ),
                const SizedBox(height: 3),
                Text(roi.detail, style: TablMenuFicheStyles.detailRoi),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TablNombreQuiMonte(
                '${roi.fois}',
                actif: widget.vu,
                style: TablMenuFicheStyles.foisRoi,
              ),
              const SizedBox(height: 3),
              Text(tr.visitesMajuscule, style: TablMenuFicheStyles.visites),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeteRoi extends StatelessWidget {
  const _TeteRoi({required this.roi, required this.eclat});

  final RoiHabitue roi;
  final Animation<double> eclat;

  static const _taille = 64.0;

  /// Où scintille chaque étoile, sa taille, et quand.
  static const _etoiles = [
    (Offset(-6, 6), 14.0, 0.0),
    (Offset(72, 14), 10.0, 0.25),
    (Offset(62, -6), 8.0, 0.5),
    (Offset(2, 62), 9.0, 0.38),
  ];

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _taille,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _PeintreOr(eclat)),
          ),
        ),
        // Profil : tout le bloc d'or est dans TablVersProfil
        // (TablClassementFiche).
        TablAvatar(
          pseudo: roi.pseudo,
          photoUrl: roi.photoUrl,
          rayon: _taille / 2,
        ),
        for (final (place, taille, debut) in _etoiles)
          Positioned(
            left: place.dx - taille / 2,
            top: place.dy - taille / 2,
            child: AnimatedBuilder(
              animation: eclat,
              builder: (context, _) {
                final t = ((eclat.value - debut) / 0.5).clamp(0.0, 1.0);
                final force = math.sin(math.pi * t);
                return Opacity(
                  opacity: force,
                  child: Transform.rotate(
                    angle: t * math.pi / 2,
                    child: Transform.scale(
                      scale: 0.2 + 0.8 * force,
                      child: Icon(
                        Icons.star_rate_rounded,
                        size: taille,
                        color: TablMenuFicheStyles.orClair,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        Positioned(
          right: -8,
          bottom: -4,
          child: AnimatedBuilder(
            animation: eclat,
            builder: (context, texte) => Container(
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(
                    color: TablMenuFicheStyles.blocHaut,
                    spreadRadius: 2,
                  ),
                ],
                // Un reflet qui passe.
                gradient: LinearGradient(
                  begin: Alignment(-3 + 4 * eclat.value, -0.4),
                  end: Alignment(-1 + 4 * eclat.value, 0.4),
                  colors: const [
                    TablMenuFicheStyles.or,
                    TablMenuFicheStyles.orClair,
                    TablMenuFicheStyles.or,
                  ],
                ),
              ),
              child: texte,
            ),
            child: Text(tr.n1, style: TablMenuFicheStyles.numeroUn),
          ),
        ),
      ],
    ),
  );
}

/// La lueur et l'anneau d'or autour de la tête.
class _PeintreOr extends CustomPainter {
  _PeintreOr(this.eclat) : super(repaint: eclat);

  final Animation<double> eclat;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final rayon = size.width / 2;
    final t = eclat.value;
    final lueur = rayon + 10 * (0.8 + 0.4 * math.sin(math.pi * t));
    canvas.drawCircle(
      centre,
      lueur,
      Paint()
        ..shader = const RadialGradient(
          colors: [TablMenuFicheStyles.lueur, TablMenuFicheStyles.sansLueur],
        ).createShader(Rect.fromCircle(center: centre, radius: lueur)),
    );
    final bord = Rect.fromCircle(center: centre, radius: rayon + 3);
    canvas.drawCircle(
      centre,
      rayon + 3,
      Paint()
        ..shader = SweepGradient(
          transform: GradientRotation(
            2 * math.pi * Curves.easeInOutCubic.transform(t),
          ),
          colors: const [
            TablMenuFicheStyles.or,
            TablMenuFicheStyles.orClair,
            TablMenuFicheStyles.orSombre,
            TablMenuFicheStyles.or,
            TablMenuFicheStyles.orClair,
            TablMenuFicheStyles.or,
          ],
        ).createShader(bord),
    );
    canvas.drawCircle(
      centre,
      rayon + 1.5,
      Paint()..color = TablMenuFicheStyles.blocHaut,
    );
  }

  @override
  bool shouldRepaint(_PeintreOr ancien) => ancien.eclat != eclat;
}

/// Une ligne : le nom et sa place, la piste où la tête avance de son nombre
/// de visites, ce nombre.
class _Piste extends StatelessWidget {
  const _Piste({
    required this.rang,
    required this.part,
    required this.vu,
    required this.retard,
    required this.onPresse,
  });

  final RangHabitue rang;

  /// Sa part des visites du premier.
  final double part;
  final bool vu;
  final Duration retard;
  final VoidCallback? onPresse;

  static const _rayon = 15.0;
  static const _duree = Duration(milliseconds: 1100);

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final encre = rang.moi ? c.accentTexte : c.texte;
    final trait = rang.premier
        ? TablMenuFicheStyles.anneau
        : rang.moi
        ? c.accent
        : c.texte;
    final total = retard + _duree;
    return Semantics(
      button: onPresse != null,
      label: [rang.pseudo, tr.nbVisites(rang.fois), ?rang.place].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rang.pseudo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.pastille.copyWith(
                        fontWeight: FontWeight.w600,
                        color: encre,
                        height: 1.2,
                      ),
                    ),
                    if (rang.place case final place?)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          place,
                          style: TablMenuFicheStyles.place.copyWith(
                            color: rang.moi ? c.accentTexte : c.texteDetail,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: LayoutBuilder(
                    builder: (context, contraintes) {
                      final longueur = contraintes.maxWidth - 2 * _rayon;
                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: vu ? part : 0),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : total,
                        curve: Interval(
                          retard.inMicroseconds / total.inMicroseconds,
                          1,
                          curve: const Cubic(0.2, 0.9, 0.3, 1),
                        ),
                        builder: (context, avance, tete) => Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Positioned(
                              left: _rayon,
                              right: _rayon,
                              child: CustomPaint(
                                size: const Size(double.infinity, 2),
                                painter: _Tirets(c.bord),
                              ),
                            ),
                            Positioned(
                              left: _rayon,
                              child: Container(
                                width: longueur * avance,
                                height: 2,
                                color: trait,
                              ),
                            ),
                            Positioned(left: longueur * avance, child: tete!),
                          ],
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              if (rang.premier || rang.moi)
                                BoxShadow(color: trait, spreadRadius: 3.5),
                              BoxShadow(color: c.plein, spreadRadius: 2),
                            ],
                          ),
                          // Profil : toute la ligne ouvre son profil
                          // (TablClassementFiche.onPresse).
                          child: TablAvatar(
                            pseudo: rang.pseudo,
                            photoUrl: rang.photoUrl,
                            rayon: _rayon,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 34,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TablNombreQuiMonte(
                    '${rang.fois}',
                    actif: vu,
                    retard: retard,
                    duree: _duree,
                    style: TablMenuFicheStyles.fois.copyWith(color: encre),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Dans toute l'app, sur 48 210 personnes : 313e, Top 1 % ».
class _MaPlace extends StatelessWidget {
  const _MaPlace({required this.place});

  final MaPlaceHabitue place;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final top = place.top;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.dansTouteLApp,
                style: c.pastille.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              Text(place.sur, style: c.petit.copyWith(height: 1.3)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          height: 32,
          padding: EdgeInsets.only(left: 12, right: top == null ? 12 : 4),
          decoration: BoxDecoration(
            color: c.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                place.rang,
                style: c.pastille.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.accentTexte,
                ),
              ),
              if (top != null) ...[
                const SizedBox(width: 8),
                Container(
                  height: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    top,
                    style: c.petit.copyWith(
                      fontWeight: FontWeight.w600,
                      color: c.surAccent,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Tirets extends CustomPainter {
  _Tirets(this.couleur, {this.epaisseur = 2});

  final Color couleur;
  final double epaisseur;

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = couleur
      ..strokeWidth = epaisseur;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 4, size.width), y),
        trait,
      );
    }
  }

  @override
  bool shouldRepaint(_Tirets ancien) =>
      ancien.couleur != couleur || ancien.epaisseur != epaisseur;
}
