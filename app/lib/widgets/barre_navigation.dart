import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/barre.dart';
import '../theme/tokens.dart';
import 'guide.dart';

/// Les onglets de la barre de navigation principale.
enum TablOnglet { feed, tables, carte, profil }

/// La barre de navigation : une capsule de verre qui flotte au-dessus du
/// contenu, exactement comme dans sa maquette ([TablStyleBarre]). Dans
/// l'ordre : le Fil, les Tables, publier (« + »), l'Explorer, le Profil.
/// L'onglet choisi est dans une pilule d'encre, son icône suivie de son nom ;
/// les autres, l'icône seule.
///
/// Le « + » ne bouge jamais : il est au milieu exact de l'écran. La pilule
/// ne fait de la place que dans sa moitié, d'un côté ou de l'autre.
///
/// [tassement] : de 0 (pleine) à 1 (resserrée autour du « + », sans le nom
/// de l'onglet) ; elle y va d'elle-même, sauf quand elle [suitLeDoigt].
///
/// Composant pur : reçoit l'onglet actif et des callbacks, ne décide rien.
class TablBarreNavigation extends StatefulWidget {
  const TablBarreNavigation({
    super.key,
    required this.ongletActif,
    required this.onSelection,
    required this.onPublier,
    this.tassement = 0,
    this.suitLeDoigt = false,
    this.pastilleTables = false,
    this.brouillonATerminer = false,
  });

  final TablOnglet ongletActif;
  final ValueChanged<TablOnglet> onSelection;
  final VoidCallback onPublier;
  final double tassement;
  final bool suitLeDoigt;

  /// Petit point d'accent sur les Tables : du nouveau y attend.
  final bool pastilleTables;

  /// Petit point sur le « + » : un moment commencé attend d'être
  /// terminé.
  final bool brouillonATerminer;

  /// Distance au bas de l'écran : juste au-dessus du trait de l'iPhone.
  static double _marge(BuildContext context) {
    final securite = MediaQuery.paddingOf(context).bottom;
    return securite > 0 ? securite - 8 : TablTokens.espaceM;
  }

  /// Hauteur qu'occupe la barre en bas de l'écran (marge et zone de
  /// sécurité du téléphone comprises) — pour qu'un écran place ses
  /// éléments du bas juste au-dessus.
  static double hauteurOccupee(BuildContext context) =>
      TablStyleBarre.hauteur + _marge(context);

  @override
  State<TablBarreNavigation> createState() => _TablBarreNavigationState();
}

/// Les onglets, dans l'ordre de la barre : deux de chaque côté du « + ».
const _ordre = [
  TablOnglet.feed,
  TablOnglet.tables,
  TablOnglet.carte,
  TablOnglet.profil,
];

String _nom(TablOnglet onglet) => switch (onglet) {
  TablOnglet.feed => 'Fil',
  TablOnglet.tables => 'Tables',
  TablOnglet.carte => 'Explorer',
  TablOnglet.profil => 'Profil',
};

/// Où est chaque onglet, et la pilule, dans la capsule.
class _Places {
  const _Places(this.onglets, this.piluleX, this.piluleLargeur);

  /// Les places pour [actif] dans une capsule de [largeur] × [hauteur],
  /// tassée de [q]. Le « + » garde la sienne, au milieu ; l'onglet choisi
  /// prend sur son voisin, dans sa moitié.
  factory _Places.pour(
    TablOnglet actif,
    double largeur,
    double hauteur,
    double q,
  ) {
    final milieu = hauteur + TablStyleBarre.placePublier;
    final moitie = (largeur - 2 * TablStyleBarre.bord - milieu) / 2;
    final large = math.min(
      lerpDouble(TablStyleBarre.pilulePleine, TablStyleBarre.piluleTassee, q)!,
      moitie - TablStyleBarre.voisin,
    );
    final onglets = <({double x, double largeur, double actif})>[];
    var piluleX = 0.0;
    for (final cote in [0, 1]) {
      final deux = _ordre.sublist(2 * cote, 2 * cote + 2);
      var x = TablStyleBarre.bord + cote * (moitie + milieu);
      for (final o in deux) {
        final l = !deux.contains(actif)
            ? moitie / 2
            : o == actif
            ? large
            : moitie - large;
        if (o == actif) piluleX = x;
        onglets.add((x: x, largeur: l, actif: o == actif ? 1 : 0));
        x += l;
      }
    }
    return _Places(onglets, piluleX, large);
  }

  static _Places entre(_Places a, _Places b, double t) => _Places(
    [
      for (final (i, o) in a.onglets.indexed)
        (
          x: lerpDouble(o.x, b.onglets[i].x, t)!,
          largeur: lerpDouble(o.largeur, b.onglets[i].largeur, t)!,
          actif: lerpDouble(o.actif, b.onglets[i].actif, t)!,
        ),
    ],
    lerpDouble(a.piluleX, b.piluleX, t)!,
    lerpDouble(a.piluleLargeur, b.piluleLargeur, t)!,
  );

  final List<({double x, double largeur, double actif})> onglets;
  final double piluleX;
  final double piluleLargeur;
}

class _TablBarreNavigationState extends State<TablBarreNavigation>
    with TickerProviderStateMixin {
  late final _tassement = AnimationController(
    vsync: this,
    value: widget.tassement,
  );

  /// D'un onglet à l'autre.
  late final _passage = AnimationController(
    vsync: this,
    duration: TablStyleBarre.duree,
    value: 1,
  );

  /// D'où part la pilule, et où elle en est (prises à chaque image).
  _Places? _depart;
  _Places? _vues;

  bool get _sansMouvement => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(TablBarreNavigation ancien) {
    super.didUpdateWidget(ancien);
    if (widget.tassement != ancien.tassement ||
        widget.suitLeDoigt != ancien.suitLeDoigt) {
      if (widget.suitLeDoigt || _sansMouvement) {
        _tassement.value = widget.tassement;
      } else {
        _tassement.animateTo(
          widget.tassement,
          duration: TablStyleBarre.duree,
          curve: TablStyleBarre.courbe,
        );
      }
    }
    if (widget.ongletActif != ancien.ongletActif) {
      _depart = _vues;
      if (_sansMouvement) {
        _passage.value = 1;
      } else {
        _passage.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _tassement.dispose();
    _passage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final marge = TablBarreNavigation._marge(context);
    final ecran = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: Listenable.merge([_tassement, _passage]),
      builder: (context, _) {
        final q = _tassement.value;
        final hauteur = lerpDouble(
          TablStyleBarre.hauteur,
          TablStyleBarre.hauteurTassee,
          q,
        )!;
        final largeur = math.min(
          lerpDouble(TablStyleBarre.largeur, TablStyleBarre.largeurTassee, q)!,
          ecran - 2 * TablTokens.espaceM,
        );
        final cible = _Places.pour(widget.ongletActif, largeur, hauteur, q);
        final depart = _depart;
        final places = depart == null || _passage.isCompleted
            ? cible
            : _Places.entre(
                depart,
                cible,
                TablStyleBarre.courbe.transform(_passage.value),
              );
        _vues = places;
        return Padding(
          padding: EdgeInsets.only(bottom: marge - TablStyleBarre.descente * q),
          child: Center(
            heightFactor: 1,
            child: TablCible(
              id: 'barre',
              rayon: TablTokens.arrondiBouton,
              marge: 5,
              child: SizedBox(
                width: largeur,
                height: hauteur,
                child: _capsule(context, places, largeur, hauteur, q),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _capsule(
    BuildContext context,
    _Places places,
    double largeur,
    double hauteur,
    double q,
  ) {
    final style = TablStyleBarre.of(context);
    final disque = hauteur - TablStyleBarre.retraitPublier;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: PeintreMatiereBarre(style.capsule, dedans: false),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(hauteur / 2),
              child: BackdropFilter(
                filter: TablStyleBarre.verre,
                child: CustomPaint(
                  painter: PeintreMatiereBarre(style.capsule, dehors: false),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: places.piluleX,
          top: TablStyleBarre.bord,
          width: places.piluleLargeur,
          height: hauteur - 2 * TablStyleBarre.bord,
          child: CustomPaint(painter: PeintreMatiereBarre(style.pilule)),
        ),
        for (final (i, onglet) in _ordre.indexed)
          Positioned(
            left: places.onglets[i].x,
            top: 0,
            width: places.onglets[i].largeur,
            height: hauteur,
            child: _cible(
              onglet,
              _Onglet(
                onglet: onglet,
                choisi: onglet == widget.ongletActif,
                actif: places.onglets[i].actif,
                tassement: q,
                // La pilule, une fois en place : le nom y tient-il ?
                place: math.min(
                  TablStyleBarre.pilulePleine,
                  (largeur -
                              2 * TablStyleBarre.bord -
                              hauteur -
                              TablStyleBarre.placePublier) /
                          2 -
                      TablStyleBarre.voisin,
                ),
                style: style,
                pastille: onglet == TablOnglet.tables && widget.pastilleTables,
                onPresse: () => widget.onSelection(onglet),
              ),
            ),
          ),
        Positioned(
          left: (largeur - disque) / 2,
          top: TablStyleBarre.retraitPublier / 2,
          width: disque,
          height: disque,
          child: TablCible(
            id: 'publier-barre',
            rayon: TablTokens.arrondiBouton,
            marge: 2,
            child: _BoutonPublier(
              style: style,
              onPresse: widget.onPublier,
              pastille: widget.brouillonATerminer,
            ),
          ),
        ),
      ],
    );
  }

  /// Les premiers pas montrent l'Explorer et le Profil.
  static Widget _cible(TablOnglet onglet, Widget enfant) => switch (onglet) {
    TablOnglet.carte => TablCible(
      id: 'onglet-explorer',
      rayon: TablTokens.arrondiBouton,
      marge: -TablStyleBarre.bord,
      child: enfant,
    ),
    TablOnglet.profil => TablCible(
      id: 'onglet-profil',
      rayon: TablTokens.arrondiBouton,
      marge: -TablStyleBarre.bord,
      child: enfant,
    ),
    _ => enfant,
  };
}

/// Un onglet : l'icône seule, ou, choisi, l'icône et son nom.
class _Onglet extends StatefulWidget {
  const _Onglet({
    required this.onglet,
    required this.choisi,
    required this.actif,
    required this.tassement,
    required this.place,
    required this.style,
    required this.pastille,
    required this.onPresse,
  });

  final TablOnglet onglet;
  final bool choisi;

  /// De 0 à 1, pendant que la pilule arrive.
  final double actif;
  final double tassement;

  /// La largeur de la pilule autour de lui.
  final double place;
  final TablStyleBarre style;
  final bool pastille;
  final VoidCallback onPresse;

  @override
  State<_Onglet> createState() => _OngletState();
}

class _OngletState extends State<_Onglet> {
  bool _enfonce = false;

  @override
  Widget build(BuildContext context) {
    final nom = _nom(widget.onglet);
    final echelle = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.15);
    final mesure = TextPainter(
      text: TextSpan(text: nom, style: TablStyleBarre.nom),
      textDirection: TextDirection.ltr,
      textScaler: echelle,
      maxLines: 1,
    )..layout();
    final largeurNom = mesure.width.ceilToDouble();
    mesure.dispose();
    final tient =
        TablStyleBarre.icone + TablStyleBarre.ecartNom + largeurNom + 8 <=
        widget.place;
    // Tassée, le nom s'efface avant d'être à l'étroit.
    final montre = tient
        ? widget.actif * (1 - widget.tassement * 1.6).clamp(0.0, 1.0)
        : 0.0;
    final couleur = Color.lerp(
      widget.style.inactif,
      widget.style.nomActif,
      widget.actif,
    )!;
    return Semantics(
      button: true,
      selected: widget.choisi,
      label: nom,
      onTap: widget.onPresse,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _enfonce = true),
        onTapCancel: () => setState(() => _enfonce = false),
        onTapUp: (_) => setState(() => _enfonce = false),
        onTap: widget.onPresse,
        child: AnimatedScale(
          scale: _enfonce ? TablStyleBarre.appuiOnglet : 1,
          duration: _enfonce ? TablStyleBarre.dureeAppui : TablStyleBarre.duree,
          curve: _enfonce ? Curves.easeOut : TablStyleBarre.courbe,
          child: OverflowBox(
            minWidth: 0,
            maxWidth: double.infinity,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CustomPaint(
                      size: const Size.square(TablStyleBarre.icone),
                      painter: _PeintreIcone(
                        widget.onglet,
                        couleur,
                        lerpDouble(
                          TablStyleBarre.trait,
                          TablStyleBarre.traitActif,
                          widget.actif,
                        )!,
                      ),
                    ),
                    if (widget.pastille)
                      const Positioned(top: -1, right: -3, child: _Point()),
                  ],
                ),
                SizedBox(width: TablStyleBarre.ecartNom * montre),
                if (montre > 0)
                  ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: montre,
                      child: SizedBox(
                        width: largeurNom,
                        child: Text(
                          nom,
                          maxLines: 1,
                          softWrap: false,
                          textScaler: echelle,
                          style: TablStyleBarre.nom.copyWith(
                            color: couleur.withValues(
                              alpha: couleur.a * montre,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Le petit point : quelque chose attend derrière.
class _Point extends StatelessWidget {
  const _Point({this.encre = false});

  /// En encre plutôt qu'en accent : sur le « + », qui l'a déjà.
  final bool encre;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return SizedBox(
      width: 8,
      height: 8,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: encre ? c.texte : c.accent,
          border: Border.all(color: c.plein, width: 1),
        ),
      ),
    );
  }
}

/// Le « + » de publication : un disque d'accent. À l'appui, il s'enfonce à
/// peine et une auréole se dessine autour, tant que le doigt est
/// posé ; puis elle s'efface lentement.
class _BoutonPublier extends StatefulWidget {
  const _BoutonPublier({
    required this.style,
    required this.onPresse,
    this.pastille = false,
  });

  final TablStyleBarre style;
  final VoidCallback onPresse;
  final bool pastille;

  @override
  State<_BoutonPublier> createState() => _BoutonPublierState();
}

class _BoutonPublierState extends State<_BoutonPublier> {
  bool _enfonce = false;

  @override
  Widget build(BuildContext context) {
    final dureeAureole = _enfonce
        ? TablStyleBarre.dureeAureole
        : TablStyleBarre.dureeRetourAureole;
    return Semantics(
      button: true,
      label: widget.pastille
          ? 'Publier un moment, un brouillon à terminer'
          : 'Publier un moment',
      onTap: widget.onPresse,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _enfonce = true),
        onTapCancel: () => setState(() => _enfonce = false),
        onTapUp: (_) => setState(() => _enfonce = false),
        onTap: widget.onPresse,
        child: AnimatedScale(
          scale: _enfonce ? TablStyleBarre.appuiPublier : 1,
          duration: _enfonce
              ? TablStyleBarre.dureeAppui
              : TablStyleBarre.dureeRetourPublier,
          curve: _enfonce ? Curves.easeOut : TablStyleBarre.courbe,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: PeintreMatiereBarre(widget.style.publier),
                ),
              ),
              Positioned(
                left: -TablStyleBarre.debordAureole,
                top: -TablStyleBarre.debordAureole,
                right: -TablStyleBarre.debordAureole,
                bottom: -TablStyleBarre.debordAureole,
                child: AnimatedScale(
                  scale: _enfonce ? 1 : TablStyleBarre.echelleAureole,
                  duration: dureeAureole,
                  curve: TablStyleBarre.courbe,
                  child: AnimatedOpacity(
                    opacity: _enfonce ? 1 : 0,
                    duration: _enfonce
                        ? const Duration(milliseconds: 200)
                        : dureeAureole,
                    curve: Curves.ease,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: widget.style.aureole),
                      ),
                    ),
                  ),
                ),
              ),
              CustomPaint(
                size: const Size.square(TablStyleBarre.iconePlus),
                painter: _PeintrePlus(widget.style.plus),
              ),
              Positioned(
                top: 3,
                right: 3,
                child: AnimatedScale(
                  scale: widget.pastille ? 1 : 0,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  child: const _Point(encre: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Les icônes de la barre, au trait (grille de 24, trait arrondi).
class _PeintreIcone extends CustomPainter {
  const _PeintreIcone(this.onglet, this.couleur, this.epaisseur);

  final TablOnglet onglet;
  final Color couleur;
  final double epaisseur;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final trait = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = couleur;

    switch (onglet) {
      case TablOnglet.feed:
        // Une carte : un cadre arrondi, son en-tête marqué d'un trait.
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTRB(4, 4, 20, 20),
              const Radius.circular(4),
            ),
            trait,
          )
          ..drawLine(const Offset(4, 10), const Offset(20, 10), trait);
      case TablOnglet.carte:
        // Une boussole, son aiguille pleine.
        final aiguille = Path()
          ..moveTo(15.5, 8.5)
          ..relativeLineTo(-2, 5)
          ..relativeLineTo(-5, 2)
          ..relativeLineTo(2, -5)
          ..close();
        canvas
          ..drawCircle(const Offset(12, 12), 8.5, trait)
          ..drawPath(aiguille, Paint()..color = couleur)
          ..drawPath(aiguille, trait);
      case TablOnglet.tables:
        canvas
          ..drawCircle(const Offset(9, 9), 3.2, trait)
          ..drawCircle(const Offset(16.5, 10), 2.6, trait)
          ..drawPath(
            Path()
              ..moveTo(3.5, 19)
              ..relativeCubicTo(0.8, -3, 3, -4.5, 5.5, -4.5)
              ..relativeCubicTo(2.5, 0, 4.7, 1.5, 5.5, 4.5)
              ..moveTo(15, 15)
              ..relativeCubicTo(2.6, 0, 4.4, 1.2, 5.2, 3.8),
            trait,
          );
      case TablOnglet.profil:
        canvas
          ..drawCircle(const Offset(12, 9), 3.6, trait)
          ..drawPath(
            Path()
              ..moveTo(5, 20)
              ..relativeCubicTo(1, -3.6, 3.8, -5.4, 7, -5.4)
              ..relativeCubicTo(3.2, 0, 6, 1.8, 7, 5.4),
            trait,
          );
    }
  }

  @override
  bool shouldRepaint(_PeintreIcone ancien) =>
      ancien.onglet != onglet ||
      ancien.couleur != couleur ||
      ancien.epaisseur != epaisseur;
}

class _PeintrePlus extends CustomPainter {
  const _PeintrePlus(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final trait = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = TablStyleBarre.traitPlus
      ..strokeCap = StrokeCap.round
      ..color = couleur;
    canvas
      ..drawLine(const Offset(12, 5), const Offset(12, 19), trait)
      ..drawLine(const Offset(5, 12), const Offset(19, 12), trait);
  }

  @override
  bool shouldRepaint(_PeintrePlus ancien) => ancien.couleur != couleur;
}
