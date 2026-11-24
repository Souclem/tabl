import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../avatar.dart';

/// Les trois crans de la liste de l'Explorer.
enum CranFeuille { repliee, entrouverte, ouverte }

/// La liste de l'Explorer, posée sur la carte, qu'on fait glisser du doigt
/// entre trois crans : repliée (seule sa poignée dépasse), entrouverte
/// (l'adresse en avant, [enAvant], tient juste), ouverte (toute la liste,
/// sous la barre du haut). Lâchée entre deux, elle file au cran le plus
/// proche, selon l'élan.
///
/// [cran] la fait glisser d'elle-même ; un glissé du doigt repart par
/// [onCran]. Quand l'adresse en avant change ([cleEnAvant]), la liste
/// remonte en haut pour la montrer. Un glissé de côté sur l'adresse en
/// avant passe à la suivante ([onSuivant], vers la gauche) ou à la
/// précédente ([onPrecedent], vers la droite).
///
/// Composant pur : tout arrive prêt à afficher.
class TablFeuilleExplorer extends StatefulWidget {
  const TablFeuilleExplorer({
    super.key,
    required this.cran,
    required this.onCran,
    required this.enAvant,
    required this.cleEnAvant,
    required this.nombreRangees,
    required this.rangee,
    required this.margeHaut,
    required this.margeBas,
    this.onSuivant,
    this.onPrecedent,
    this.actionOuverte,
    this.auDessus,
  });

  final CranFeuille cran;
  final ValueChanged<CranFeuille> onCran;

  /// L'adresse en avant (ou ce qu'on dit quand il n'y en a pas).
  final Widget enAvant;
  final Object? cleEnAvant;

  /// `null` : pas d'adresse de ce côté, la carte résiste au glissé.
  final VoidCallback? onSuivant;
  final VoidCallback? onPrecedent;

  /// Les autres adresses, rangée par rangée, sous celle en avant.
  final int nombreRangees;
  final IndexedWidgetBuilder rangee;

  /// Ce qui reste visible au-dessus de la liste ouverte (la barre du
  /// haut), et ce qui la couvre en bas (la barre de navigation).
  final double margeHaut;
  final double margeBas;

  /// Dans le coin de la poignée, seulement quand la liste est ouverte (le
  /// tri).
  final Widget? actionOuverte;

  /// Posé sur la carte, à droite, juste au-dessus de la liste, qu'il suit ;
  /// il s'efface quand la liste s'ouvre (« Me recentrer »).
  final Widget? auDessus;

  /// La poignée, en haut de la liste : ce qui dépasse quand elle est
  /// repliée.
  static const hauteurPoignee = 46.0;

  @override
  State<TablFeuilleExplorer> createState() => _TablFeuilleExplorerState();
}

class _TablFeuilleExplorerState extends State<TablFeuilleExplorer> {
  static const _duree = Duration(milliseconds: 380);
  static const _arrondi = 26.0;

  final _controleur = DraggableScrollableController();
  final _cleEnAvant = GlobalKey();
  ScrollController? _defilement;

  /// Mesurée après chaque image : la liste entrouverte la montre en
  /// entier.
  double _hauteurEnAvant = 220;
  double _hauteur = 800;

  /// Le dernier cran demandé ou atteint : un glissé ne le signale qu'une
  /// fois, et un cran déjà atteint ne relance pas d'animation.
  late CranFeuille _cranVu = widget.cran;
  bool _anime = false;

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
      final defilement = _defilement;
      if (defilement != null &&
          defilement.hasClients &&
          defilement.offset > 0) {
        defilement.animateTo(0, duration: _duree, curve: Curves.easeOutCubic);
      }
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  double get _repliee =>
      (TablFeuilleExplorer.hauteurPoignee + widget.margeBas) / _hauteur;

  double get _ouverte => (_hauteur - widget.margeHaut) / _hauteur;

  double get _entrouverte =>
      ((TablFeuilleExplorer.hauteurPoignee +
                  _hauteurEnAvant +
                  TablTokens.espaceM +
                  widget.margeBas) /
              _hauteur)
          .clamp(_repliee + 0.02, _ouverte - 0.02);

  double _taille(CranFeuille cran) => switch (cran) {
    CranFeuille.repliee => _repliee,
    CranFeuille.entrouverte => _entrouverte,
    CranFeuille.ouverte => _ouverte,
  };

  /// Lâchée du doigt, la feuille file à un cran : on le signale.
  void _suivre() {
    if (_anime || !_controleur.isAttached) return;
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
        .animateTo(_taille(cran), duration: _duree, curve: Curves.easeOutCubic)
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
    final h = boite.size.height;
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
    final c = TablCouleurs.of(context);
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
              snapAnimationDuration: _duree,
              builder: (context, defilement) {
                _defilement = defilement;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.fond,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(_arrondi),
                    ),
                    border: Border(top: BorderSide(color: c.bordFin)),
                    boxShadow: c.ombreFlottant,
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(_arrondi),
                    ),
                    child: CustomScrollView(
                      controller: defilement,
                      slivers: [
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _Poignee(
                            fond: c.fond,
                            trait: c.bordFort,
                            ouverte: _cranVu == CranFeuille.ouverte,
                            action: widget.actionOuverte,
                            onPresse: _basculer,
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: TablTokens.espaceM,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _Glissable(
                              onSuivant: widget.onSuivant,
                              onPrecedent: widget.onPrecedent,
                              child: KeyedSubtree(
                                key: _cleEnAvant,
                                child: widget.enAvant,
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            TablTokens.espaceM,
                            TablTokens.espaceS + 4,
                            TablTokens.espaceM,
                            widget.margeBas + TablTokens.espaceM,
                          ),
                          sliver: SliverList.builder(
                            itemCount: widget.nombreRangees,
                            itemBuilder: widget.rangee,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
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
    required this.action,
    required this.onPresse,
  });

  final Color fond;
  final Color trait;
  final bool ouverte;
  final Widget? action;
  final VoidCallback onPresse;

  @override
  double get minExtent => TablFeuilleExplorer.hauteurPoignee;

  @override
  double get maxExtent => TablFeuilleExplorer.hauteurPoignee;

  @override
  Widget build(BuildContext context, double decalage, bool chevauche) {
    final action = this.action;
    return ColoredBox(
      color: fond,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: Semantics(
              button: true,
              label: ouverte ? 'Rabaisser la liste' : 'Agrandir la liste',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onPresse,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 72,
                  height: 30,
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: trait,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (ouverte && action != null)
            Positioned(right: TablTokens.espaceS, top: 1, child: action),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_Poignee ancien) =>
      ancien.fond != fond ||
      ancien.trait != trait ||
      ancien.ouverte != ouverte ||
      ancien.action != action ||
      ancien.onPresse != onPresse;
}

/// L'adresse en avant de l'Explorer, en grand sur toute la largeur : son
/// nom et sa note, sa cuisine et sa distance, les visages de ceux qui y
/// sont allés avec une phrase, puis l'itinéraire et le marque-page. Pas de
/// photo : un restaurant n'en a pas. Un tap ouvre sa fiche.
///
/// Composant pur : tout arrive prêt à afficher.
class TablCarteEnAvant extends StatelessWidget {
  const TablCarteEnAvant({
    super.key,
    required this.nom,
    required this.detail,
    required this.envie,
    required this.onPresse,
    required this.onEnvie,
    this.note,
    this.visages = const [],
    this.autres,
    this.signal,
    this.onItineraire,
  });

  final String nom;

  /// "Italien · 1,2 km".
  final String detail;

  /// "4,6" ; `null` : pas de note.
  final String? note;

  /// Trois au plus.
  final List<({String pseudo, String? photoUrl})> visages;

  /// "+3" ; `null` : personne de plus.
  final String? autres;

  /// "Emma y était il y a 3 jours".
  final String? signal;
  final bool envie;
  final VoidCallback onPresse;
  final VoidCallback onEnvie;

  /// `null` : on ne sait pas où il est, pas d'itinéraire.
  final VoidCallback? onItineraire;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final fond = c.carteEnAvant;
    final note = this.note;
    final autres = this.autres;
    final signal = this.signal;
    final onItineraire = this.onItineraire;
    return Semantics(
      container: true,
      child: Material(
        color: fond,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TablTokens.arrondiL),
          side: BorderSide(color: c.bordEnAvant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPresse,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.espaceM + 2,
              TablTokens.espaceM + 2,
              TablTokens.espaceM,
              TablTokens.espaceM,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        nom,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: c.titreEcran.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    if (note != null) ...[
                      const SizedBox(width: TablTokens.espaceS),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: c.accentTexte,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              note,
                              style: c.nom.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: c.pastille.copyWith(color: c.texteDetail),
                  ),
                ],
                if (visages.isNotEmpty || signal != null) ...[
                  const SizedBox(height: TablTokens.espaceM - 2),
                  Row(
                    children: [
                      for (var i = 0; i < visages.length; i++)
                        // Chaque visage mord de 9 points sur le précédent.
                        Align(
                          widthFactor: i == 0 ? 1 : 27 / 36,
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: fond,
                              shape: BoxShape.circle,
                            ),
                            child: TablAvatar(
                              pseudo: visages[i].pseudo,
                              photoUrl: visages[i].photoUrl,
                              rayon: 16,
                            ),
                          ),
                        ),
                      if (autres != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Container(
                            height: 26,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.bord,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Text(
                              autres,
                              style: c.rubrique.copyWith(
                                letterSpacing: 0,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      if (signal != null)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: visages.isEmpty && autres == null ? 0 : 10,
                            ),
                            child: Text(
                              signal,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: c.pastille.copyWith(color: c.texteDoux),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: TablTokens.espaceM - 2),
                Row(
                  children: [
                    if (onItineraire != null)
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: 'Itinéraire',
                          excludeSemantics: true,
                          child: GestureDetector(
                            onTap: onItineraire,
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(
                                color: c.bord,
                                borderRadius: BorderRadius.circular(
                                  TablTokens.arrondiBouton,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.directions_rounded,
                                    size: 20,
                                    color: c.texte,
                                  ),
                                  const SizedBox(width: TablTokens.espaceS),
                                  Text('Itinéraire', style: c.bouton),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    const SizedBox(width: TablTokens.espaceS),
                    Semantics(
                      button: true,
                      label: envie
                          ? 'Retirer de mes envies'
                          : 'Garder pour plus tard',
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: onEnvie,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: c.bord,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            envie
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 20,
                            color: envie ? c.accentTexte : c.texte,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
