import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/tokens.dart';
import 'boutons.dart';
import 'tremblement.dart';

import '../l10n/textes.dart';

/// Où est une cible à l'écran : le trou du voile (marge comprise) et son
/// arrondi.
class ZoneCible {
  const ZoneCible(this.rect, this.rayon);

  final Rect rect;
  final double rayon;

  RRect get rrect => RRect.fromRectAndRadius(rect, Radius.circular(rayon));
}

/// Un élément que les premiers pas peuvent montrer : le voile le laisse
/// voir, la bulle le désigne. [id] est le nom que lui donne la visite
/// (`EtapeGuide.cible`).
///
/// Ne change rien à son enfant : il se signale seulement, et dit quand on
/// le touche (une bulle « Touchez » attend ce geste-là).
class TablCible extends StatefulWidget {
  const TablCible({
    super.key,
    required this.id,
    required this.child,
    this.rayon = TablTokens.arrondiM,
    this.marge = 6,
  });

  final String id;
  final Widget child;

  /// L'arrondi du trou, et l'air laissé autour de l'enfant.
  final double rayon;
  final double marge;

  /// Où est [id], sur la page du dessus et à l'écran ; `null` : pas là.
  /// Plusieurs (une publication sur deux…) : la plus haute de celles qui
  /// tiennent entières à l'écran, sinon la plus haute.
  static ZoneCible? trouver(String id) => _meilleure(id)?.zone;

  /// Fait défiler l'écran jusqu'à [id], s'il est dans une liste.
  static Future<void> amener(String id) async {
    final trouvee = _meilleure(id);
    if (trouvee != null && trouvee.etat._entiere(trouvee.zone)) return;
    // Sous le bas de l'écran, elle n'a pas de zone : on l'amène quand même.
    final etat =
        trouvee?.etat ??
        _TablCibleState._toutes
            .where((e) => e.widget.id == id && e._devant)
            .firstOrNull;
    if (etat == null) return;
    await Scrollable.ensureVisible(
      etat.context,
      alignment: 0.3,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  static ({_TablCibleState etat, ZoneCible zone})? _meilleure(String id) {
    ({_TablCibleState etat, ZoneCible zone})? entiere, partielle;
    for (final etat in _TablCibleState._toutes) {
      if (etat.widget.id != id) continue;
      final zone = etat._zone();
      if (zone == null) continue;
      final trouvee = (etat: etat, zone: zone);
      if (etat._entiere(zone)) {
        if (entiere == null || zone.rect.top < entiere.zone.rect.top) {
          entiere = trouvee;
        }
      } else if (partielle == null || zone.rect.top < partielle.zone.rect.top) {
        partielle = trouvee;
      }
    }
    return entiere ?? partielle;
  }

  /// Appelé quand on touche une cible (un toucher, pas un glissement) :
  /// le guide s'y abonne.
  static ValueChanged<String>? surToucher;

  @override
  State<TablCible> createState() => _TablCibleState();
}

class _TablCibleState extends State<TablCible> {
  static final _toutes = <_TablCibleState>[];

  ModalRoute<Object?>? _page;
  bool _actif = true;
  Offset? _appui;
  DateTime? _debut;

  @override
  void initState() {
    super.initState();
    _toutes.add(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = ModalRoute.of(context);
    // Un onglet caché (TickerMode) ne montre rien.
    _actif = TickerMode.valuesOf(context).enabled;
  }

  @override
  void dispose() {
    _toutes.remove(this);
    super.dispose();
  }

  /// Sur la page du dessus, dans l'onglet choisi.
  bool get _devant => mounted && _actif && (_page?.isCurrent ?? true);

  ZoneCible? _zone() {
    if (!_devant) return null;
    final rendu = context.findRenderObject();
    if (rendu is! RenderBox || !rendu.attached || !rendu.hasSize) return null;
    final ecran = MediaQuery.sizeOf(context);
    final rect = (rendu.localToGlobal(Offset.zero) & rendu.size).inflate(
      widget.marge,
    );
    if (!rect.overlaps(Offset.zero & ecran)) return null;
    return ZoneCible(rect, widget.rayon);
  }

  bool _entiere(ZoneCible zone) {
    final ecran = MediaQuery.sizeOf(context);
    final haut = MediaQuery.paddingOf(context).top;
    return zone.rect.top >= haut &&
        zone.rect.bottom <= ecran.height &&
        zone.rect.left >= -1 &&
        zone.rect.right <= ecran.width + 1;
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) {
      _appui = e.position;
      _debut = DateTime.now();
    },
    onPointerUp: (e) {
      final appui = _appui, debut = _debut;
      _appui = null;
      if (appui == null || debut == null) return;
      final toucher =
          (e.position - appui).distance < 18 &&
          DateTime.now().difference(debut) < const Duration(milliseconds: 700);
      if (toucher) TablCible.surToucher?.call(widget.id);
    },
    child: widget.child,
  );
}

/// Le voile des premiers pas : tout l'écran en gris, sauf la cible, et la
/// bulle à côté.
///
/// Une bulle « Touchez » ([toucher]) laisse passer le doigt dans le trou :
/// on touche l'élément lui-même. Toucher ailleurs appelle
/// [onToucherVoile] (l'écran fait respirer l'anneau et trembler la bulle,
/// [refus]). Les autres bulles passent d'un toucher n'importe où.
class TablVoileGuide extends StatelessWidget {
  const TablVoileGuide({
    super.key,
    required this.zone,
    required this.toucher,
    required this.bulle,
    required this.onToucherVoile,
    this.bulleVisible = true,
    this.refus = 0,
  });

  /// `null` : pas de trou, la bulle au milieu.
  final ZoneCible? zone;
  final bool toucher;
  final Widget bulle;
  final VoidCallback onToucherVoile;

  /// La bulle (et sa pointe) s'efface le temps de passer à la suivante.
  final bool bulleVisible;
  final int refus;

  /// [enfant], la bulle ou sa pointe, effacée entre deux bulles.
  Widget _fondu(Widget enfant) => IgnorePointer(
    ignoring: !bulleVisible,
    child: AnimatedOpacity(
      opacity: bulleVisible ? 1 : 0,
      duration: Duration(milliseconds: bulleVisible ? 220 : 90),
      child: enfant,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    Widget avecTrou(ZoneCible? trou) => Stack(
      fit: StackFit.expand,
      children: [
        _Voile(zone: trou, traversable: toucher, onTap: onToucherVoile),
        CustomMultiChildLayout(
          delegate: _PlacementBulle(
            trou: trou?.rect,
            haut: padding.top + TablTokens.espaceS,
            bas: padding.bottom + TablTokens.espaceS,
          ),
          children: [
            LayoutId(id: _Piece.fleche, child: _fondu(const _Fleche())),
            LayoutId(
              id: _Piece.bulle,
              child: _fondu(TablTremblement(refus: refus, child: bulle)),
            ),
          ],
        ),
      ],
    );
    final zone = this.zone;
    // Le trou glisse d'une cible à la suivante.
    if (zone == null) return avecTrou(null);
    return TweenAnimationBuilder<Rect?>(
      tween: RectTween(end: zone.rect),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, rect, _) =>
          avecTrou(ZoneCible(rect ?? zone.rect, zone.rayon)),
    );
  }
}

enum _Piece { bulle, fleche }

/// La bulle sous la cible, ou au-dessus s'il n'y a pas la place ; sa
/// pointe vers la cible. Rien ne tient : la bulle en bas, sans pointe.
class _PlacementBulle extends MultiChildLayoutDelegate {
  _PlacementBulle({required this.trou, required this.haut, required this.bas});

  final Rect? trou;
  final double haut;
  final double bas;

  static const _ecart = 14.0;
  static const _bord = TablTokens.margeEcran;

  @override
  void performLayout(Size size) {
    final largeur = math.min(340.0, size.width - 2 * _bord);
    final taille = layoutChild(
      _Piece.bulle,
      BoxConstraints(
        minWidth: largeur,
        maxWidth: largeur,
        maxHeight: math.max(0, size.height - haut - bas),
      ),
    );
    layoutChild(_Piece.fleche, BoxConstraints.tight(_Fleche.taille));
    final t = trou;
    if (t == null) {
      positionChild(
        _Piece.bulle,
        Offset((size.width - largeur) / 2, (size.height - taille.height) / 2),
      );
      positionChild(_Piece.fleche, const Offset(-100, -100));
      return;
    }
    final dessous = t.bottom + _ecart;
    final dessus = t.top - _ecart - taille.height;
    final tientDessous = dessous + taille.height <= size.height - bas;
    final tientDessus = dessus >= haut;
    final preferDessous = t.center.dy < size.height / 2;
    final double y;
    bool? enDessous;
    if (tientDessous && (preferDessous || !tientDessus)) {
      y = dessous;
      enDessous = true;
    } else if (tientDessus) {
      y = dessus;
      enDessous = false;
    } else {
      y = size.height - bas - taille.height;
    }
    final x = (t.center.dx - largeur / 2).clamp(
      _bord,
      size.width - _bord - largeur,
    );
    positionChild(_Piece.bulle, Offset(x, y));
    final f = _Fleche.taille;
    positionChild(
      _Piece.fleche,
      enDessous == null
          ? const Offset(-100, -100)
          : Offset(
              t.center.dx.clamp(x + 28, x + largeur - 28) - f.width / 2,
              enDessous
                  ? y - f.height / 2 + 2
                  : y + taille.height - f.height / 2 - 2,
            ),
    );
  }

  @override
  bool shouldRelayout(_PlacementBulle ancien) =>
      ancien.trou != trou || ancien.haut != haut || ancien.bas != bas;
}

/// La pointe de la bulle : un carré tourné, à moitié caché sous elle.
class _Fleche extends StatelessWidget {
  const _Fleche();

  static const taille = Size(16, 16);

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi / 4,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: TablCouleurs.of(context).plein,
        borderRadius: BorderRadius.circular(3),
      ),
    ),
  );
}

/// Le voile, son trou et l'anneau autour ; laisse passer le doigt dans le
/// trou si [traversable].
class _Voile extends StatefulWidget {
  const _Voile({
    required this.zone,
    required this.traversable,
    required this.onTap,
  });

  final ZoneCible? zone;
  final bool traversable;
  final VoidCallback onTap;

  @override
  State<_Voile> createState() => _VoileState();
}

class _VoileState extends State<_Voile> with SingleTickerProviderStateMixin {
  /// L'anneau d'une bulle « Touchez » respire.
  late final _souffle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didUpdateWidget(_Voile ancien) {
    super.didUpdateWidget(ancien);
    _majSouffle();
  }

  /// Animations réduites : l'anneau ne respire pas.
  bool _calme = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calme = MediaQuery.disableAnimationsOf(context);
    _majSouffle();
  }

  void _majSouffle() {
    if (_calme) {
      _souffle.stop();
    } else if (widget.traversable && !_souffle.isAnimating) {
      _souffle.repeat();
    } else if (!widget.traversable) {
      _souffle.stop();
    }
  }

  @override
  void dispose() {
    _souffle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return _Traversable(
      trou: widget.traversable ? widget.zone?.rrect : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _souffle,
          builder: (_, _) => CustomPaint(
            size: Size.infinite,
            painter: _PeintreVoile(
              zone: widget.zone,
              voile: c.voileGuide,
              anneau: c.plein,
              souffle: widget.traversable && !_calme ? _souffle.value : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _PeintreVoile extends CustomPainter {
  _PeintreVoile({
    required this.zone,
    required this.voile,
    required this.anneau,
    required this.souffle,
  });

  final ZoneCible? zone;
  final Color voile;
  final Color anneau;

  /// 0 → 1, en boucle ; `null` : l'anneau ne respire pas.
  final double? souffle;

  @override
  void paint(Canvas canvas, Size size) {
    final tout = Path()..addRect(Offset.zero & size);
    final z = zone;
    if (z == null) {
      canvas.drawPath(tout, Paint()..color = voile);
      return;
    }
    canvas.drawPath(
      Path.combine(PathOperation.difference, tout, Path()..addRRect(z.rrect)),
      Paint()..color = voile,
    );
    canvas.drawRRect(
      z.rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = anneau.withValues(alpha: 0.9),
    );
    final s = souffle;
    if (s != null) {
      final ecart = 2 + 12 * Curves.easeOut.transform(s);
      canvas.drawRRect(
        z.rrect.inflate(ecart),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = anneau.withValues(alpha: 0.7 * (1 - s)),
      );
    }
  }

  @override
  bool shouldRepaint(_PeintreVoile ancien) =>
      ancien.zone?.rect != zone?.rect ||
      ancien.zone?.rayon != zone?.rayon ||
      ancien.souffle != souffle ||
      ancien.voile != voile;
}

/// Ne retient pas le doigt posé dans [trou] : il va à l'écran dessous.
class _Traversable extends SingleChildRenderObjectWidget {
  const _Traversable({required this.trou, super.child});

  final RRect? trou;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenduTraversable(trou);

  @override
  void updateRenderObject(BuildContext context, _RenduTraversable rendu) =>
      rendu.trou = trou;
}

class _RenduTraversable extends RenderProxyBox {
  _RenduTraversable(this.trou);

  RRect? trou;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (trou?.contains(position) ?? false) return false;
    return super.hitTest(result, position: position);
  }
}

/// La bulle des premiers pas : où l'on en est, le film de l'écran plus
/// tard (s'il y en a un), une phrase, et de quoi continuer.
///
/// Composant pur : reçoit ses textes prêts. Sans [libelleSuivant], la
/// bulle attend qu'on touche la cible : [indice] le dit.
class TablBulleGuide extends StatelessWidget {
  const TablBulleGuide({
    super.key,
    required this.titre,
    required this.texte,
    required this.libellePasser,
    required this.onPasser,
    this.etiquette,
    this.points = 0,
    this.point = 0,
    this.apercu,
    this.libelleSuivant,
    this.onSuivant,
    this.indice,
  });

  final String titre;
  final String texte;

  /// « Premiers pas · 3/7 », « Ensuite · 5/7 » ; `null` : rien.
  final String? etiquette;

  /// Les bulles de cette visite ([points], moins de deux : aucun point),
  /// et celle-ci ([point], à partir de 0).
  final int points;
  final int point;

  /// Le film de l'écran tel qu'il sera.
  final Widget? apercu;

  /// « Passer », « Plus tard ».
  final String libellePasser;
  final VoidCallback onPasser;

  /// « Suivant », « Compris » ; `null` : la bulle attend un toucher.
  final String? libelleSuivant;
  final VoidCallback? onSuivant;

  /// « Touchez Ma carte ».
  final String? indice;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final apercu = this.apercu;
    final tete = etiquette != null || points > 1;
    return Semantics(
      container: true,
      liveRegion: true,
      label: titre,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            TablTokens.espaceM,
            TablTokens.espaceM - 2,
            TablTokens.espaceM,
            TablTokens.espaceS,
          ),
          decoration: BoxDecoration(
            color: c.plein,
            borderRadius: BorderRadius.circular(22),
            boxShadow: c.ombreFlottant,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (apercu != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: apercu,
                ),
                const SizedBox(height: TablTokens.espaceM - 4),
              ],
              if (tete) ...[
                Row(
                  children: [
                    if (etiquette case final etiquette?)
                      Flexible(
                        child: Text(
                          etiquette.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: c.rubrique.copyWith(
                            color: c.accentTexte,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (points > 1) _Points(nombre: points, actif: point),
                  ],
                ),
                const SizedBox(height: TablTokens.espaceXs),
              ],
              Text(titre, style: c.titreFeuille),
              const SizedBox(height: TablTokens.espaceXs),
              Text(texte, style: c.corps.copyWith(color: c.texteDoux)),
              const SizedBox(height: TablTokens.espaceXs),
              // Aux deux bouts ; l'un sous l'autre si le texte du téléphone
              // est trop grand pour les deux.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: TablTokens.espaceXs,
                children: [
                  TablBoutonTexte(
                    libelle: libellePasser,
                    discret: true,
                    onPresse: onPasser,
                  ),
                  if (libelleSuivant case final libelle?)
                    TablPetitBouton(
                      libelle: libelle,
                      plein: true,
                      onPresse: onSuivant,
                    )
                  else
                    _Indice(texte: indice ?? tr.touchez),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points({required this.nombre, required this.actif});

  final int nombre;
  final int actif;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < nombre; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            margin: const EdgeInsets.only(left: 5),
            width: i == actif ? 16 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i <= actif ? c.accent : c.bord,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

/// « • Touchez Ma carte » : le point respire, comme l'anneau.
class _Indice extends StatefulWidget {
  const _Indice({required this.texte});

  final String texte;

  @override
  State<_Indice> createState() => _IndiceState();
}

class _IndiceState extends State<_Indice> with SingleTickerProviderStateMixin {
  late final _souffle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _souffle.value = 1;
    } else if (!_souffle.isAnimating) {
      _souffle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _souffle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: Tween(begin: 0.35, end: 1.0).animate(_souffle),
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: c.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: TablTokens.espaceS),
          Text(
            widget.texte,
            style: c.detail.copyWith(
              color: c.accentTexte,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
