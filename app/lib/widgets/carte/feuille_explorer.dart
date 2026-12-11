import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/apercu_carte.dart';
import '../../theme/tokens.dart';
import '../guide.dart';

import '../../l10n/textes.dart';

/// Les trois crans de la liste de l'Explorer.
enum CranFeuille { repliee, entrouverte, ouverte }

/// La liste de l'Explorer, une feuille qui flotte sur la carte (le style de
/// sa maquette, [TablApercuCarte]), qu'on fait glisser du doigt entre trois
/// crans : repliée (seule sa poignée dépasse, au-dessus de la barre de
/// navigation), entrouverte (l'adresse en avant, [enAvant], tient juste),
/// ouverte (toute la liste, sous la barre du haut). Lâchée entre deux, elle
/// file au cran le plus proche, selon l'élan.
///
/// [cran] la fait glisser d'elle-même ; un glissé du doigt repart par
/// [onCran]. [onBasse] dit, dès le milieu du geste, si elle est du côté
/// replié (la barre de navigation peut alors se montrer). Quand l'adresse en
/// avant change ([cleEnAvant]), la liste remonte en haut pour la montrer. Un
/// glissé de côté sur l'adresse en avant passe à la suivante ([onSuivant],
/// vers la gauche) ou à la précédente ([onPrecedent], vers la droite).
///
/// Les autres adresses, en tuiles, deux par rangée. Quand l'une d'elles
/// passe en avant ([cleEnAvant] devient sa [cleTuile]), elle grandit jusqu'à
/// la place du haut, l'ancienne s'efface, et les autres glissent à leur
/// nouvelle case.
///
/// Composant pur : tout arrive prêt à afficher.
class TablFeuilleExplorer extends StatefulWidget {
  const TablFeuilleExplorer({
    super.key,
    required this.cran,
    required this.onCran,
    required this.enAvant,
    required this.cleEnAvant,
    required this.nombreTuiles,
    required this.cleTuile,
    required this.tuile,
    required this.margeHaut,
    required this.margeBas,
    this.onBasse,
    this.onSuivant,
    this.onPrecedent,
    this.avantLesRangees,
    this.auDessus,
  });

  final CranFeuille cran;
  final ValueChanged<CranFeuille> onCran;
  final ValueChanged<bool>? onBasse;

  /// L'adresse en avant (ou ce qu'on dit quand il n'y en a pas).
  final Widget enAvant;
  final Object? cleEnAvant;

  /// `null` : pas d'adresse de ce côté, la carte résiste au glissé.
  final VoidCallback? onSuivant;
  final VoidCallback? onPrecedent;

  /// Les autres adresses, en tuiles, sous celle en avant.
  final int nombreTuiles;

  /// La même clé que [cleEnAvant] quand l'adresse passe en avant.
  final Object Function(int i) cleTuile;
  final Widget Function(int i) tuile;

  /// Ce qui reste visible au-dessus de la liste ouverte (la barre du
  /// haut), et ce qui la couvre en bas, repliée (la barre de navigation,
  /// cachée aux autres crans).
  final double margeHaut;
  final double margeBas;

  /// Entre l'adresse en avant et les autres (le tri).
  final Widget? avantLesRangees;

  /// Posé sur la carte, à droite, juste au-dessus de la liste, qu'il suit ;
  /// il s'efface quand la liste s'ouvre (« Me recentrer »).
  final Widget? auDessus;

  /// La place qu'elle prend en bas de l'écran, entrouverte : sa hauteur, et
  /// la carte qui se voit dessous.
  static const hauteurEntrouverte =
      TablApercuCarte.hauteur + TablApercuCarte.marge;

  /// Repliée, ce qui dépasse au-dessus de [margeBas] : la poignée, et un
  /// peu d'air sous elle.
  static const hauteurRepliee =
      TablApercuCarte.hauteurPoignee + TablTokens.espaceS;

  @override
  State<TablFeuilleExplorer> createState() => _TablFeuilleExplorerState();
}

class _TablFeuilleExplorerState extends State<TablFeuilleExplorer>
    with SingleTickerProviderStateMixin {
  /// Lâchée du doigt, elle finit plus vite sa course.
  static const _dureeLachee = Duration(milliseconds: 380);
  static const _hauteurCarte =
      TablApercuCarte.hauteur - TablApercuCarte.hauteurPoignee;

  final _controleur = DraggableScrollableController();
  final _cleEnAvant = GlobalKey();
  ScrollController? _defilement;

  /// Où sont les tuiles, pour les faire glisser d'une case à l'autre.
  final _places = _PlacesTuiles();

  /// Une tuile touchée vole jusqu'à la place du haut.
  late final _trajet = AnimationController(
    vsync: this,
    duration: TablApercuCarte.dureePassage,
  );
  _Vol? _vol;

  /// Le changement vient d'un glissé de côté, qui a déjà son mouvement.
  bool _glisse = false;

  /// Mesurée après chaque image : la liste entrouverte la montre en entier
  /// (de grands textes la rendent plus haute que la maquette), jamais moins
  /// haute que la maquette.
  double _hauteurEnAvant = _hauteurCarte;
  double _hauteur = 800;

  /// Le dernier cran demandé ou atteint : un glissé ne le signale qu'une
  /// fois, et un cran déjà atteint ne relance pas d'animation.
  late CranFeuille _cranVu = widget.cran;
  bool _anime = false;
  late bool _basse = widget.cran == CranFeuille.repliee;

  /// Gardée d'une image à l'autre : une nouvelle liste ferait re-caler la
  /// feuille à chaque reconstruction, même au milieu d'un glissé.
  List<double> _crans = const [];

  @override
  void initState() {
    super.initState();
    _controleur.addListener(_suivre);
  }

  @override
  void didUpdateWidget(TablFeuilleExplorer ancien) {
    super.didUpdateWidget(ancien);
    if (widget.cran != _cranVu) {
      _cranVu = widget.cran;
      _allerA(widget.cran);
    }
    if (widget.cleEnAvant != ancien.cleEnAvant) {
      _faireGlisser(ancien);
      final defilement = _defilement;
      if (defilement != null &&
          defilement.hasClients &&
          defilement.offset > 0) {
        defilement.animateTo(
          0,
          duration: TablApercuCarte.duree,
          curve: TablApercuCarte.courbe,
        );
      }
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    _trajet.dispose();
    super.dispose();
  }

  /// Une autre adresse passe en avant : les tuiles glissent, et celle qu'on
  /// a touchée vole jusqu'à la place du haut. Rien ne bouge quand l'appareil
  /// demande moins d'animations.
  void _faireGlisser(TablFeuilleExplorer ancien) {
    _vol = null;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _places.commencer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _places.finir());
    if (_glisse || _cranVu != CranFeuille.ouverte) return;
    final tuile = _places.montees[widget.cleEnAvant];
    final feuille = context.findRenderObject();
    final boite = tuile?.context.findRenderObject();
    if (tuile == null ||
        boite is! RenderBox ||
        !boite.hasSize ||
        feuille is! RenderBox) {
      return;
    }
    final de = boite.localToGlobal(Offset.zero, ancestor: feuille) & boite.size;
    if (de.bottom < widget.margeHaut || de.top > _hauteur) return;
    _vol = _Vol(de: de, tuile: tuile.widget.child, ancienne: ancien.enAvant);
    _trajet.forward(from: 0).whenComplete(() {
      if (mounted && !_trajet.isAnimating) setState(() => _vol = null);
    });
  }

  /// Un glissé de côté : l'adresse a déjà son mouvement.
  VoidCallback? _enGlissant(VoidCallback? action) => action == null
      ? null
      : () {
          _glisse = true;
          action();
          WidgetsBinding.instance.addPostFrameCallback((_) => _glisse = false);
        };

  double get _repliee =>
      (TablFeuilleExplorer.hauteurRepliee + widget.margeBas) / _hauteur;

  double get _ouverte => (_hauteur - widget.margeHaut) / _hauteur;

  double get _entrouverte =>
      ((TablApercuCarte.hauteurPoignee +
                  _hauteurEnAvant +
                  TablApercuCarte.marge) /
              _hauteur)
          .clamp(_repliee + 0.02, _ouverte - 0.02);

  double _taille(CranFeuille cran) => switch (cran) {
    CranFeuille.repliee => _repliee,
    CranFeuille.entrouverte => _entrouverte,
    CranFeuille.ouverte => _ouverte,
  };

  /// Où elle en est entre repliée (0) et entrouverte (1 et au-delà).
  double get _leve {
    if (!_controleur.isAttached) {
      return widget.cran == CranFeuille.repliee ? 0 : 1;
    }
    return ((_controleur.size - _repliee) / (_entrouverte - _repliee)).clamp(
      0.0,
      1.0,
    );
  }

  /// Au-delà d'entrouverte (0), vite déployée (1) : ce qui vient sous
  /// l'adresse en avant ne se voit pas avant.
  double get _deploye {
    if (!_controleur.isAttached) {
      return widget.cran == CranFeuille.ouverte ? 1 : 0;
    }
    return ((_controleur.size - _entrouverte) / (_ouverte - _entrouverte) * 3)
        .clamp(0.0, 1.0);
  }

  /// Lâchée du doigt, la feuille file à un cran : on le signale.
  void _suivre() {
    if (!_controleur.isAttached) return;
    final basse = _leve < 0.5;
    if (basse != _basse) {
      _basse = basse;
      widget.onBasse?.call(basse);
    }
    if (_anime) return;
    final taille = _controleur.size;
    for (final cran in CranFeuille.values) {
      if ((taille - _taille(cran)).abs() < 0.003 && cran != _cranVu) {
        _cranVu = cran;
        widget.onCran(cran);
        return;
      }
    }
  }

  void _allerA(CranFeuille cran) {
    if (!_controleur.isAttached) return;
    _anime = true;
    _controleur
        .animateTo(
          _taille(cran),
          duration: TablApercuCarte.duree,
          curve: TablApercuCarte.courbe,
        )
        .whenComplete(() => _anime = false);
  }

  /// La poignée : repliée → entrouverte → ouverte → entrouverte.
  void _basculer() {
    final suivant = switch (_cranVu) {
      CranFeuille.repliee => CranFeuille.entrouverte,
      CranFeuille.entrouverte => CranFeuille.ouverte,
      CranFeuille.ouverte => CranFeuille.entrouverte,
    };
    _cranVu = suivant;
    widget.onCran(suivant);
    _allerA(suivant);
  }

  void _mesurer() {
    final boite = _cleEnAvant.currentContext?.findRenderObject() as RenderBox?;
    if (!mounted || boite == null || !boite.hasSize) return;
    final h = math.max(boite.size.height, _hauteurCarte);
    if ((h - _hauteurEnAvant).abs() <= 1) return;
    setState(() => _hauteurEnAvant = h);
    if (_cranVu == CranFeuille.entrouverte) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _allerA(CranFeuille.entrouverte);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _mesurer());
    final a = TablApercuCarte.of(context);
    final arrondi = BorderRadius.circular(TablApercuCarte.arrondi);
    // Sous la liste ouverte, le trait de l'iPhone.
    final dessous = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, contraintes) {
        _hauteur = contraintes.maxHeight;
        final entrouverte = _entrouverte;
        if (_crans.isEmpty || (_crans.first - entrouverte).abs() > 0.0005) {
          _crans = [entrouverte];
        }
        final auDessus = widget.auDessus;
        return Stack(
          children: [
            if (auDessus != null)
              AnimatedBuilder(
                animation: _controleur,
                builder: (context, enfant) {
                  final taille = _controleur.isAttached
                      ? _controleur.size
                      : _taille(_cranVu);
                  final visible = taille <= entrouverte + 0.02;
                  return Positioned(
                    right: TablTokens.espaceM,
                    bottom: taille * _hauteur + TablTokens.espaceS + 4,
                    child: IgnorePointer(
                      ignoring: !visible,
                      child: AnimatedOpacity(
                        opacity: visible ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: enfant,
                      ),
                    ),
                  );
                },
                child: auDessus,
              ),
            DraggableScrollableSheet(
              controller: _controleur,
              initialChildSize: _taille(_cranVu),
              minChildSize: _repliee,
              maxChildSize: _ouverte,
              snap: true,
              snapSizes: _crans,
              snapAnimationDuration: _dureeLachee,
              builder: (context, defilement) {
                _defilement = defilement;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablApercuCarte.marge,
                    0,
                    TablApercuCarte.marge,
                    TablApercuCarte.marge,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: a.fond,
                      borderRadius: arrondi,
                      boxShadow: a.ombres,
                    ),
                    child: ClipRRect(
                      borderRadius: arrondi,
                      child: CustomScrollView(
                        controller: defilement,
                        slivers: [
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _Poignee(
                              fond: a.fond,
                              trait: a.poignee,
                              ouverte: _cranVu == CranFeuille.ouverte,
                              onPresse: _basculer,
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: _EnMontant(
                              animation: _controleur,
                              part: () => _leve,
                              child: _Glissable(
                                onSuivant: _enGlissant(widget.onSuivant),
                                onPrecedent: _enGlissant(widget.onPrecedent),
                                child: _placeDuHaut(),
                              ),
                            ),
                          ),
                          if (widget.avantLesRangees case final avant?)
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: TablTokens.espaceM,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: _EnMontant(
                                  animation: _controleur,
                                  part: () => _deploye,
                                  child: avant,
                                ),
                              ),
                            ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              TablTokens.espaceM,
                              TablTokens.espaceXs,
                              TablTokens.espaceM,
                              dessous + TablTokens.espaceS,
                            ),
                            sliver: SliverList.builder(
                              itemCount: (widget.nombreTuiles + 1) ~/ 2,
                              itemBuilder: (_, i) => _rangee(i),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            if (_vol case final vol?) _enVol(vol, a, contraintes.maxWidth),
          ],
        );
      },
    );
  }

  /// L'adresse en avant. Pendant qu'une tuile y vole, elle attend, et
  /// l'ancienne s'efface.
  Widget _placeDuHaut() {
    final vol = _vol;
    return Stack(
      children: [
        KeyedSubtree(
          key: _cleEnAvant,
          child: Opacity(opacity: vol == null ? 1 : 0, child: widget.enAvant),
        ),
        if (vol != null)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: FadeTransition(
                  opacity: _trajet.drive(
                    Tween(
                      begin: 1.0,
                      end: 0.0,
                    ).chain(CurveTween(curve: const Interval(0, 0.35))),
                  ),
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: double.infinity,
                    child: vol.ancienne,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// La tuile touchée, de sa case à la place du haut : elle grandit, son
  /// contenu se fond dans celui de l'adresse en avant.
  Widget _enVol(_Vol vol, TablApercuCarte a, double largeur) {
    const marge = TablApercuCarte.marge;
    final haut = _hauteur * (1 - _ouverte);
    final vers = Rect.fromLTWH(
      marge,
      haut + TablApercuCarte.hauteurPoignee,
      largeur - 2 * marge,
      _hauteurEnAvant,
    );
    return Positioned.fromRect(
      rect: Rect.fromLTRB(marge, haut, largeur - marge, _hauteur - marge),
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(TablApercuCarte.arrondi),
            child: AnimatedBuilder(
              animation: _trajet,
              builder: (context, _) {
                final t = TablApercuCarte.courbe.transform(_trajet.value);
                final ou = Rect.lerp(vol.de, vers, t)!.translate(-marge, -haut);
                double part(double debut, double fin) =>
                    ((t - debut) / (fin - debut)).clamp(0.0, 1.0);
                // Le fond et l'ombre, un peu plus hauts que le contenu ; à
                // l'arrivée ils s'effacent, sans rien cacher dessous.
                final enRoute = math.sin(math.pi * t);
                return Stack(
                  children: [
                    Positioned(
                      left: ou.left,
                      top: ou.top - 14 * enRoute,
                      width: ou.width,
                      height: ou.height + 14 * enRoute,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color.lerp(
                            a.pastille,
                            a.fond,
                            part(0.3, 0.8),
                          )!.withValues(alpha: 1 - part(0.8, 1)),
                          borderRadius: BorderRadius.circular(
                            TablApercuCarte.arrondiTuile,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: a.ombre.withValues(
                                alpha:
                                    a.ombre.a *
                                    math.min(enRoute, 1 - part(0.6, 0.85)),
                              ),
                              blurRadius: 28,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned.fromRect(
                      rect: ou,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          TablApercuCarte.arrondiTuile,
                        ),
                        child: Stack(
                          children: [
                            _fondu(
                              vol.tuile,
                              vol.de.size,
                              opacite: 1 - part(0, 0.45),
                              echelle: 1,
                            ),
                            _fondu(
                              widget.enAvant,
                              vers.size,
                              opacite: part(0.25, 0.85),
                              echelle: ou.width / vers.width,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _fondu(
    Widget enfant,
    Size taille, {
    required double opacite,
    required double echelle,
  }) => Positioned.fill(
    child: Opacity(
      opacity: opacite,
      child: Transform.scale(
        scale: echelle,
        alignment: Alignment.topLeft,
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: taille.width,
          maxWidth: taille.width,
          minHeight: 0,
          maxHeight: double.infinity,
          child: enfant,
        ),
      ),
    ),
  );

  /// Une rangée de deux tuiles carrées.
  Widget _rangee(int i) => Padding(
    padding: const EdgeInsets.only(bottom: _PlacesTuiles.ecart),
    child: Row(
      children: [
        Expanded(child: _case(2 * i)),
        const SizedBox(width: _PlacesTuiles.ecart),
        Expanded(
          child: 2 * i + 1 < widget.nombreTuiles
              ? _case(2 * i + 1)
              : const SizedBox.shrink(),
        ),
      ],
    ),
  );

  Widget _case(int rang) {
    final cle = widget.cleTuile(rang);
    return _TuileQuiGlisse(
      key: ValueKey(cle),
      cle: cle,
      rang: rang,
      places: _places,
      child: widget.tuile(rang),
    );
  }
}

/// Une tuile touchée, qui vole jusqu'à la place du haut : d'où elle part,
/// son dessin, et l'adresse qu'elle remplace.
class _Vol {
  const _Vol({required this.de, required this.tuile, required this.ancienne});

  final Rect de;
  final Widget tuile;
  final Widget ancienne;
}

/// La case de chaque tuile à l'écran : au changement d'adresse en avant,
/// chacune sait d'où elle vient.
class _PlacesTuiles {
  static const ecart = TablTokens.espaceS;

  final rangs = <Object, int>{};
  final montees = <Object, _TuileQuiGlisseState>{};

  /// Le temps d'une image : les tuiles qui changent de case glissent.
  bool enCours = false;

  void commencer() {
    enCours = true;
    // Une tuile sortie de l'écran a pu changer de case sans qu'on le voie.
    rangs.removeWhere((cle, _) => !montees.containsKey(cle));
  }

  void finir() => enCours = false;
}

/// Une tuile à sa case. Quand elle en change, elle y glisse ; nouvelle (celle
/// qui était en avant), elle apparaît.
class _TuileQuiGlisse extends StatefulWidget {
  const _TuileQuiGlisse({
    super.key,
    required this.cle,
    required this.rang,
    required this.places,
    required this.child,
  });

  final Object cle;
  final int rang;
  final _PlacesTuiles places;
  final Widget child;

  @override
  State<_TuileQuiGlisse> createState() => _TuileQuiGlisseState();
}

class _TuileQuiGlisseState extends State<_TuileQuiGlisse>
    with SingleTickerProviderStateMixin {
  late final _mouvement = AnimationController(
    vsync: this,
    duration: TablApercuCarte.dureePassage,
    value: 1,
  );

  /// D'où elle vient, en cases (une colonne, une rangée).
  Offset _de = Offset.zero;
  bool _neuve = false;

  double get _reste => 1 - TablApercuCarte.courbe.transform(_mouvement.value);

  @override
  void initState() {
    super.initState();
    _placer();
  }

  @override
  void didUpdateWidget(_TuileQuiGlisse ancien) {
    super.didUpdateWidget(ancien);
    _placer();
  }

  void _placer() {
    final places = widget.places;
    final avant = places.rangs[widget.cle];
    places.rangs[widget.cle] = widget.rang;
    places.montees[widget.cle] = this;
    if (!places.enCours || avant == widget.rang) return;
    _neuve = avant == null;
    if (avant != null) {
      // Interrompue, elle repart d'où on la voit.
      _de =
          _de * _reste +
          Offset(
            (avant % 2 - widget.rang % 2).toDouble(),
            (avant ~/ 2 - widget.rang ~/ 2).toDouble(),
          );
    }
    _mouvement.forward(from: 0);
  }

  @override
  void dispose() {
    final places = widget.places;
    if (places.montees[widget.cle] == this) places.montees.remove(widget.cle);
    _mouvement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final pas = contraintes.maxWidth + _PlacesTuiles.ecart;
      return AnimatedBuilder(
        animation: _mouvement,
        builder: (context, enfant) => Opacity(
          opacity: _neuve ? 1 - _reste : 1,
          child: Transform.translate(
            offset: _neuve ? Offset.zero : _de * _reste * pas,
            child: Transform.scale(
              scale: _neuve ? 1 - 0.12 * _reste : 1,
              child: enfant,
            ),
          ),
        ),
        child: widget.child,
      );
    },
  );
}

/// Ce qui apparaît à mesure que la liste monte d'un cran : l'adresse en
/// avant ne se voit (ni ne se touche) derrière la barre de navigation, ni le
/// tri sous la liste entrouverte.
class _EnMontant extends StatelessWidget {
  const _EnMontant({
    required this.animation,
    required this.part,
    required this.child,
  });

  final Listenable animation;

  /// De 0 (rien) à 1 (en entier).
  final double Function() part;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, enfant) {
      final part = this.part();
      return ExcludeSemantics(
        excluding: part == 0,
        child: IgnorePointer(
          ignoring: part < 0.5,
          child: Opacity(opacity: part, child: enfant),
        ),
      );
    },
    child: child,
  );
}

/// L'adresse en avant suit le doigt de côté. Lâchée assez loin (ou d'un
/// geste vif), elle part, et sa voisine arrive de l'autre côté ; sans
/// voisine de ce côté, elle résiste et revient.
class _Glissable extends StatefulWidget {
  const _Glissable({
    required this.child,
    required this.onSuivant,
    required this.onPrecedent,
  });

  final Widget child;
  final VoidCallback? onSuivant;
  final VoidCallback? onPrecedent;

  @override
  State<_Glissable> createState() => _GlissableState();
}

class _GlissableState extends State<_Glissable>
    with SingleTickerProviderStateMixin {
  late final _dx = AnimationController.unbounded(vsync: this);

  /// Prise à chaque mise en page.
  double _largeur = 360;

  @override
  void dispose() {
    _dx.dispose();
    super.dispose();
  }

  void _suivre(DragUpdateDetails d) {
    final versSuivant = _dx.value + d.delta.dx < 0;
    final possible = versSuivant
        ? widget.onSuivant != null
        : widget.onPrecedent != null;
    // Sans voisine de ce côté, la carte résiste.
    _dx.value += d.delta.dx * (possible ? 1 : 0.25);
  }

  Future<void> _lacher(DragEndDetails d) async {
    final vitesse = d.primaryVelocity ?? 0;
    final seuil = _largeur * 0.25;
    final action = (_dx.value < -seuil || vitesse < -600)
        ? widget.onSuivant
        : (_dx.value > seuil || vitesse > 600)
        ? widget.onPrecedent
        : null;
    if (action == null) {
      await _dx.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    // Elle part de son côté ; sa voisine arrive de l'autre.
    final sens = _dx.value < 0 || (_dx.value == 0 && vitesse < 0) ? -1 : 1;
    await _dx.animateTo(
      sens * _largeur,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeIn,
    );
    if (!mounted) return;
    action();
    _dx.value = -sens * _largeur * 0.6;
    await _dx.animateTo(
      0,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final glissable = GestureDetector(
      // Entre deux lignes aussi.
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _dx.stop(),
      onHorizontalDragUpdate: _suivre,
      onHorizontalDragEnd: _lacher,
      child: AnimatedBuilder(
        animation: _dx,
        builder: (context, enfant) {
          final part = (_dx.value.abs() / _largeur).clamp(0.0, 1.0);
          return Opacity(
            opacity: 1 - 0.6 * part,
            child: Transform.translate(
              offset: Offset(_dx.value, 0),
              child: enfant,
            ),
          );
        },
        child: widget.child,
      ),
    );
    return LayoutBuilder(
      builder: (context, contraintes) {
        _largeur = contraintes.maxWidth;
        return glissable;
      },
    );
  }
}

/// La poignée de la liste, qui reste en haut quand on fait défiler.
class _Poignee extends SliverPersistentHeaderDelegate {
  const _Poignee({
    required this.fond,
    required this.trait,
    required this.ouverte,
    required this.onPresse,
  });

  final Color fond;
  final Color trait;
  final bool ouverte;
  final VoidCallback onPresse;

  @override
  double get minExtent => TablApercuCarte.hauteurPoignee;

  @override
  double get maxExtent => TablApercuCarte.hauteurPoignee;

  @override
  Widget build(BuildContext context, double decalage, bool chevauche) {
    return TablCible(
      id: 'liste-explorer',
      rayon: TablApercuCarte.arrondi,
      marge: 4,
      child: Semantics(
        button: true,
        label: ouverte ? tr.rabaisserLaListe : tr.agrandirLaListe,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: ColoredBox(
            color: fond,
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(top: 10),
                decoration: BoxDecoration(
                  color: trait,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_Poignee ancien) =>
      ancien.fond != fond ||
      ancien.trait != trait ||
      ancien.ouverte != ouverte ||
      ancien.onPresse != onPresse;
}
