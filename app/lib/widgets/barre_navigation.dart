import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/barre.dart';
import '../theme/tokens.dart';
import 'bulle_loupe.dart';
import 'guide.dart';

import '../l10n/textes.dart';

/// Les onglets de la barre de navigation principale.
enum TablOnglet { feed, tables, carte, profil }

/// La barre de navigation : une capsule de verre qui flotte au-dessus du
/// contenu, exactement comme dans sa maquette ([TablStyleBarre]). Dans
/// l'ordre : le Fil, les Tables, publier (« + »), l'Explorer, le Profil.
/// L'onglet choisi est dans une pilule d'encre, son icône suivie de son nom ;
/// les autres, l'icône seule.
///
/// Le doigt posé sur un onglet (ou qui glisse le long de la barre) fait
/// apparaître une bulle de verre, comme sur l'iPhone : elle suit le doigt
/// d'un onglet à l'autre en grossissant ce qu'elle survole ; lâchée, elle
/// choisit l'onglet dessous.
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

  /// Distance au bas de l'écran : juste au-dessus du trait de l'iPhone,
  /// et jamais moins que sans lui. Le clavier qui monte fait fondre la
  /// zone de sécurité point par point jusqu'à 0 : sans ce plancher, la
  /// distance passait sous zéro en chemin (écran d'erreur).
  static double margeBas(BuildContext context) =>
      math.max(MediaQuery.paddingOf(context).bottom - 8, TablTokens.espaceM);

  /// Hauteur qu'occupe la barre en bas de l'écran (marge et zone de
  /// sécurité du téléphone comprises) — pour qu'un écran place ses
  /// éléments du bas juste au-dessus.
  static double hauteurOccupee(BuildContext context) =>
      TablStyleBarre.hauteur + margeBas(context);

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
  TablOnglet.feed => tr.fil,
  TablOnglet.tables => tr.tables,
  TablOnglet.carte => tr.explorer,
  TablOnglet.profil => tr.profil,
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

  /// Quand elle suit le doigt : là où le doigt l'amène, rejoint à une
  /// vitesse bornée ([TablStyleBarre.dureeTassementMin]).
  late double _tassementVise = widget.tassement;
  late final Ticker _poursuite = createTicker(_poursuivre);
  Duration _imagePrecedente = Duration.zero;

  void _poursuivre(Duration ecoule) {
    final secondes = (ecoule - _imagePrecedente).inMicroseconds / 1e6;
    _imagePrecedente = ecoule;
    final pasMax =
        secondes / (TablStyleBarre.dureeTassementMin.inMicroseconds / 1e6);
    final ecart = _tassementVise - _tassement.value;
    if (ecart.abs() <= pasMax) {
      _tassement.value = _tassementVise;
      _poursuite.stop();
    } else {
      _tassement.value += pasMax * ecart.sign;
    }
  }

  /// D'un onglet à l'autre.
  late final _passage = AnimationController(
    vsync: this,
    duration: TablStyleBarre.duree,
    value: 1,
  );

  /// D'où part la pilule, et où elle en est (prises à chaque image).
  _Places? _depart;
  _Places? _vues;

  /// La capsule, à la dernière image : sa largeur, sa hauteur, son
  /// tassement.
  ({double largeur, double hauteur, double q}) _capsuleVue = (
    largeur: TablStyleBarre.largeur,
    hauteur: TablStyleBarre.hauteur,
    q: 0,
  );

  /// La bulle : 0, absente ; 1, sous le doigt.
  /// Vrai le temps que l'onglet lâché par la bulle soit pris.
  bool _choisiParLaBulle = false;

  late final _bulle = AnimationController(
    vsync: this,
    duration: TablStyleBarre.dureeBulle,
  );

  /// Le doigt est posé ; où il est dans la capsule ; d'où vient la bulle
  /// (la pilule) et où elle s'en va une fois lâchée (l'onglet choisi).
  bool _tient = false;
  double _doigt = 0;
  double _ancre = 0;
  TablOnglet? _survole;

  bool get _sansMouvement => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(TablBarreNavigation ancien) {
    super.didUpdateWidget(ancien);
    if (widget.tassement != ancien.tassement ||
        widget.suitLeDoigt != ancien.suitLeDoigt) {
      if (_sansMouvement) {
        _poursuite.stop();
        _tassement.value = widget.tassement;
      } else if (widget.suitLeDoigt) {
        _tassementVise = widget.tassement;
        _tassement.stop();
        if (!_poursuite.isActive) {
          _imagePrecedente = Duration.zero;
          _poursuite.start();
        }
      } else {
        _poursuite.stop();
        _tassement.animateTo(
          widget.tassement,
          duration: TablStyleBarre.duree,
          curve: TablStyleBarre.courbe,
        );
      }
    }
    if (widget.ongletActif != ancien.ongletActif) {
      _depart = _vues;
      // Choisi par la bulle : la pilule renaît là où elle a été lâchée,
      // sans glisser depuis l'ancien onglet.
      if (_sansMouvement || _choisiParLaBulle) {
        _passage.value = 1;
      } else {
        _passage.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _poursuite.dispose();
    _tassement.dispose();
    _passage.dispose();
    _bulle.dispose();
    super.dispose();
  }

  /// L'onglet sous [x] ; entre deux (sur le « + »), le plus proche.
  TablOnglet _ongletSous(double x, _Places places) {
    var proche = 0;
    var ecart = double.infinity;
    for (final (i, o) in places.onglets.indexed) {
      if (x >= o.x && x < o.x + o.largeur) return _ordre[i];
      final d = (x - (o.x + o.largeur / 2)).abs();
      if (d < ecart) {
        ecart = d;
        proche = i;
      }
    }
    return _ordre[proche];
  }

  /// Le « + » garde ses gestes : la bulle ne part pas de lui.
  bool _horsDuPlus(Offset local) {
    final disque = _capsuleVue.hauteur - TablStyleBarre.retraitPublier;
    return (local.dx - _capsuleVue.largeur / 2).abs() > disque / 2;
  }

  void _poser(Offset local) {
    final places = _vues;
    if (places == null) return;
    _tient = true;
    _ancre = places.piluleX + places.piluleLargeur / 2;
    _doigt = local.dx;
    _survole = _ongletSous(_doigt, places);
    HapticFeedback.selectionClick();
    if (_sansMouvement) {
      _bulle.value = 1;
    } else {
      _bulle.forward();
    }
  }

  void _glisser(Offset local) {
    final places = _vues;
    if (!_tient || places == null) return;
    setState(() => _doigt = local.dx.clamp(0.0, _capsuleVue.largeur));
    final sous = _ongletSous(_doigt, places);
    if (sous != _survole) {
      _survole = sous;
      HapticFeedback.selectionClick();
    }
  }

  void _lacher() {
    if (!_tient) return;
    _tient = false;
    final choisi = _survole ?? widget.ongletActif;
    _choisiParLaBulle = true;
    // La bulle finit là où la pilule va se poser.
    final v = _capsuleVue;
    final cible = _Places.pour(choisi, v.largeur, v.hauteur, v.q);
    _ancre = cible.piluleX + cible.piluleLargeur / 2;
    _survole = null;
    widget.onSelection(choisi);
    // L'onglet est pris à l'image suivante (ou pas du tout).
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _choisiParLaBulle = false,
    );
    _rentrerBulle();
  }

  void _annuler() {
    if (!_tient) return;
    _tient = false;
    _survole = null;
    _rentrerBulle();
  }

  void _rentrerBulle() {
    if (_sansMouvement) {
      _bulle.value = 0;
    } else {
      _bulle.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final marge = TablBarreNavigation.margeBas(context);
    final ecran = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: Listenable.merge([_tassement, _passage, _bulle]),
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
        _capsuleVue = (largeur: largeur, hauteur: hauteur, q: q);
        return Padding(
          padding: EdgeInsets.only(bottom: marge - TablStyleBarre.descente * q),
          child: Center(
            heightFactor: 1,
            child: TablCible(
              id: 'barre',
              rayon: TablTokens.arrondiBouton,
              marge: 5,
              child: RawGestureDetector(
                gestures: _gestesBulle(),
                child: SizedBox(
                  width: largeur,
                  height: hauteur,
                  child: _capsule(context, places, largeur, hauteur, q),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Le doigt qui reste posé, ou qui glisse le long de la barre : la
  /// bulle. Un toucher reste un toucher (l'onglet le prend).
  Map<Type, GestureRecognizerFactory> _gestesBulle() => {
    _AppuiBulle: GestureRecognizerFactoryWithHandlers<_AppuiBulle>(
      () => _AppuiBulle(permis: _horsDuPlus),
      (r) => r
        ..onLongPressStart = ((d) => _poser(d.localPosition))
        ..onLongPressMoveUpdate = ((d) => _glisser(d.localPosition))
        ..onLongPressEnd = ((_) => _lacher())
        ..onLongPressCancel = _annuler,
    ),
    _GlisseBulle: GestureRecognizerFactoryWithHandlers<_GlisseBulle>(
      () => _GlisseBulle(permis: _horsDuPlus),
      (r) => r
        ..onStart = ((d) => _poser(d.localPosition))
        ..onUpdate = ((d) => _glisser(d.localPosition))
        ..onEnd = ((_) => _lacher())
        ..onCancel = _annuler,
    ),
  };

  /// La bulle de verre, sous le doigt : elle grossit ce qu'elle survole.
  Widget _bulleSousLeDoigt(
    TablStyleBarre style,
    double largeur,
    double hauteur,
  ) {
    final b = _bulle.value;
    final x = lerpDouble(_ancre, _doigt, Curves.easeOut.transform(b))!;
    const l = TablStyleBarre.largeurBulle;
    return Positioned(
      left: (x - l / 2).clamp(
        -TablStyleBarre.debordBulle,
        largeur - l + TablStyleBarre.debordBulle,
      ),
      top: -TablStyleBarre.debordBulle,
      width: l,
      height: hauteur + 2 * TablStyleBarre.debordBulle,
      child: TablBulleLoupe(apparition: b, matiere: style.bulle),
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
    // Une seule bulle (2026-12-07) : tant que celle de verre est sous le
    // doigt, la pilule s'efface, et l'onglet choisi avec elle ; lâchée,
    // elle revient sous l'onglet choisi.
    final pilule = 1 - _bulle.value.clamp(0.0, 1.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: PeintreMatiereBarre(style.capsule, dedans: false),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(hauteur / 2),
              // Un fond plein (le jour) : rien à flouter derrière.
              child: style.capsule.fond.a < 1
                  ? BackdropFilter(
                      filter: TablStyleBarre.verre,
                      child: CustomPaint(
                        painter: PeintreMatiereBarre(
                          style.capsule,
                          dehors: false,
                        ),
                      ),
                    )
                  : CustomPaint(
                      painter: PeintreMatiereBarre(
                        style.capsule,
                        dehors: false,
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
          child: Opacity(
            opacity: pilule,
            child: CustomPaint(painter: PeintreMatiereBarre(style.pilule)),
          ),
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
                actif: places.onglets[i].actif * pilule,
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
        if (_bulle.value > 0) _bulleSousLeDoigt(style, largeur, hauteur),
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

/// Le doigt resté posé sur la barre, hors du « + ».
class _AppuiBulle extends LongPressGestureRecognizer {
  _AppuiBulle({required this.permis})
    : super(duration: TablStyleBarre.delaiBulle);

  final bool Function(Offset local) permis;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      permis(event.localPosition) && super.isPointerAllowed(event);
}

/// Le doigt qui glisse le long de la barre, parti d'ailleurs que du « + ».
class _GlisseBulle extends HorizontalDragGestureRecognizer {
  _GlisseBulle({required this.permis});

  final bool Function(Offset local) permis;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      permis(event.localPosition) && super.isPointerAllowed(event);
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
    // Un nom un peu long (« Entdecken ») se resserre pour tenir ; au-delà,
    // l'icône seule.
    final libre =
        widget.place - TablStyleBarre.icone - TablStyleBarre.ecartNom - 8;
    final reduction = largeurNom <= libre
        ? 1.0
        : ((libre - 6) / largeurNom).clamp(0.0, 1.0);
    final tient = reduction >= TablStyleBarre.reductionMaxNom;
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
                        width: largeurNom * reduction,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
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
          ? tr.publierUnMomentUnBrouillon
          : tr.publierUnMoment,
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
        // Une carte pliée en trois (la boussole d'avant ne disait pas
        // « carte » : retour d'un testeur, 2026-12-20).
        canvas
          ..drawPath(
            Path()
              ..moveTo(3.5, 6.5)
              ..lineTo(9, 4.5)
              ..lineTo(15, 6.5)
              ..lineTo(20.5, 4.5)
              ..lineTo(20.5, 17.5)
              ..lineTo(15, 19.5)
              ..lineTo(9, 17.5)
              ..lineTo(3.5, 19.5)
              ..close(),
            trait,
          )
          ..drawLine(const Offset(9, 4.5), const Offset(9, 17.5), trait)
          ..drawLine(const Offset(15, 6.5), const Offset(15, 19.5), trait);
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
