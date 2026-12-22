import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/couverture.dart';
import '../guide.dart';
import 'drapeau.dart';
import 'en_tete_profil.dart';

import '../../l10n/textes.dart';

/// Une ligne d'une page de la couverture, prête à afficher.
typedef RangCouvertureVue = ({String nom, int visites, String unite});

/// Un pays de la page « Pays visités ».
typedef PaysCouvertureVue = ({String nom, String? code});

/// Une page de la couverture : « Top 3 restaurants » et ses lignes, ou
/// « Pays visités » et ses drapeaux ([pays] non `null`).
class PageCouvertureVue {
  const PageCouvertureVue({
    required this.titre,
    this.rangs = const [],
    this.pays,
    this.libellePays,
  });

  final String titre;
  final List<RangCouvertureVue> rangs;
  final List<PaysCouvertureVue>? pays;

  /// « 12 pays visités » (l'ardoise l'écrit sous le chiffre).
  final String? libellePays;
}

/// La couverture d'un profil : ses chiffres, qu'on fait glisser de page en
/// page (Top 3 restaurants, villes, pays, cuisine), dans l'un des
/// six styles ([PaletteCouverture]). Elle garde le style de sa maquette,
/// hors charte (docs/decisions.md, Profil).
///
/// Sans aucune page ([pages] vide), les places du Top 3 attendent, en
/// pointillés, avec [invitation] (son propre profil).
///
/// Composant pur : les pages arrivent prêtes à afficher.
class TablCouvertureStatistiques extends StatefulWidget {
  const TablCouvertureStatistiques({
    super.key,
    required this.palette,
    required this.pages,
    this.margeHaut = 0,
    this.reserveGauche = 0,
    this.reserveDroite = 0,
    this.invitation,
    this.onPage,
  });

  final PaletteCouverture palette;
  final List<PageCouvertureVue> pages;

  /// L'air au-dessus des pages : la barre d'état. Le titre de la page
  /// (« TOP 3 RESTAURANTS ») tient sur la ligne des boutons posés sur la
  /// couverture, à côté d'eux.
  final double margeHaut;

  /// La place que ces boutons prennent de chaque côté de la ligne du
  /// titre, depuis le bord de l'écran.
  final double reserveGauche;
  final double reserveDroite;

  /// « + Ajouter ma première adresse », sous les places vides ; `null` :
  /// aucun bouton.
  final ({String libelle, VoidCallback onPresse})? invitation;

  /// La page qu'on regarde a changé.
  final ValueChanged<int>? onPage;

  /// La ligne du titre, de la hauteur des boutons posés à côté.
  static const hauteurEntete = 38.0;

  /// La hauteur des pages, titre compris.
  static const hauteurPages = 186.0;

  /// Sous les pages : les points à gauche, la photo de profil qui mord au
  /// milieu, puis la page arrondie qui recouvre le bas.
  static const margeBas = 60.0;

  /// Toute sa hauteur, pour cette marge du haut.
  static double hauteur(double margeHaut) =>
      margeHaut + hauteurPages + margeBas;

  @override
  State<TablCouvertureStatistiques> createState() =>
      _TablCouvertureStatistiquesState();
}

class _TablCouvertureStatistiquesState
    extends State<TablCouvertureStatistiques> {
  final _pages = PageController();
  int _active = 0;

  /// Change à chaque arrivée sur une page : ses animations repartent.
  int _passage = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final pages = widget.pages;
    final reserve = EdgeInsets.only(
      left: math.max(0.0, widget.reserveGauche - _marge),
      right: math.max(0.0, widget.reserveDroite - _marge),
    );
    // La part de la marge du bas que la page arrondie laisse voir.
    const visible =
        TablCouvertureStatistiques.margeBas - TablEnTeteProfil.morsure;
    // Aucun style hérité de l'app : la couverture a les siens.
    return MediaQuery.withNoTextScaling(
      child: DefaultTextStyle(
        style: const TextStyle(decoration: TextDecoration.none),
        child: ColoredBox(
          color: p.fond,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: widget.margeHaut,
                height: TablCouvertureStatistiques.hauteurPages,
                child: pages.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: _marge),
                        child: _PageVide(
                          palette: p,
                          reserve: reserve,
                          invitation: widget.invitation,
                        ),
                      )
                    : PageView.builder(
                        controller: _pages,
                        itemCount: pages.length,
                        onPageChanged: (i) {
                          setState(() {
                            _active = i;
                            _passage++;
                          });
                          widget.onPage?.call(i);
                        },
                        itemBuilder: (context, i) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: _marge,
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(
                              i == _active ? 'active-$_passage' : 'repos-$i',
                            ),
                            child: p.affiche
                                ? _PageAffiche(
                                    palette: p,
                                    page: pages[i],
                                    reserve: reserve,
                                  )
                                : _PageArdoise(
                                    palette: p,
                                    page: pages[i],
                                    reserve: reserve,
                                  ),
                          ),
                        ),
                      ),
              ),
              if (pages.length > 1)
                Positioned(
                  left: _marge - 3,
                  bottom: TablEnTeteProfil.morsure,
                  height: visible,
                  child: Row(
                    children: [
                      for (var i = 0; i < pages.length; i++)
                        Semantics(
                          button: true,
                          selected: i == _active,
                          label: pages[i].titre,
                          excludeSemantics: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _pages.animateToPage(
                              i,
                              duration: const Duration(milliseconds: 420),
                              curve: _courbe,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 8,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                curve: _courbe,
                                width: i == _active ? 18 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: p.encre.withValues(
                                    alpha: i == _active ? 1 : 0.3,
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La marge de chaque côté des pages.
const _marge = 20.0;

const _courbe = Cubic(0.2, 0.8, 0.2, 1);

// ---------------------------------------------------------------
//  Les styles de texte de la maquette
// ---------------------------------------------------------------

/// Petites capitales espacées (« TOP 3 RESTAURANTS »).
TextStyle _mono(double taille, Color couleur, {FontWeight? poids}) => TextStyle(
  fontFamily: PaletteCouverture.mono,
  fontSize: taille,
  letterSpacing: taille * 0.16,
  color: couleur,
  fontWeight: poids,
  fontVariations: [FontVariation('wght', (poids?.value ?? 400).toDouble())],
  height: 1.2,
);

/// Archivo resserrée.
TextStyle _archivo(double taille, double graisse, {Color? couleur}) =>
    TextStyle(
      fontFamily: PaletteCouverture.archivo,
      fontSize: taille,
      color: couleur,
      fontVariations: [
        FontVariation('wght', graisse),
        const FontVariation('wdth', 66),
      ],
    );

/// La craie de l'ardoise.
TextStyle _craie(double taille, Color couleur) => TextStyle(
  fontFamily: PaletteCouverture.serif,
  fontStyle: FontStyle.italic,
  fontSize: taille,
  color: couleur,
  height: 1.02,
  shadows: [Shadow(color: couleur, blurRadius: 1)],
);

/// La ligne du titre : « TOP 3 RESTAURANTS », à gauche des boutons ;
/// l'ardoise le prolonge d'un trait de craie.
class _Entete extends StatelessWidget {
  const _Entete({
    required this.palette,
    required this.titre,
    required this.reserve,
  });

  final PaletteCouverture palette;
  final String titre;
  final EdgeInsets reserve;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SizedBox(
      height: TablCouvertureStatistiques.hauteurEntete,
      child: Padding(
        padding: reserve,
        child: Row(
          children: [
            Flexible(
              child: Text(
                titre.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _mono(11, p.encre, poids: FontWeight.w500),
              ),
            ),
            if (!p.affiche) ...[
              const SizedBox(width: 8),
              Container(
                width: 22,
                height: 1,
                color: p.encre.withValues(alpha: 0.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
//  L'affiche
// ---------------------------------------------------------------

class _PageAffiche extends StatelessWidget {
  const _PageAffiche({
    required this.palette,
    required this.page,
    required this.reserve,
  });

  final PaletteCouverture palette;
  final PageCouvertureVue page;
  final EdgeInsets reserve;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final pays = page.pays;
    final entete = _Entete(palette: p, titre: page.titre, reserve: reserve);
    if (pays != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          entete,
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Arrivee(
                child: _Compte(
                  valeur: pays.length,
                  style: _archivo(
                    76,
                    850,
                    couleur: p.accent,
                  ).copyWith(height: 0.8),
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: _Arrivee(
                  retard: 200,
                  child: Text(
                    tr.pays,
                    style: _archivo(
                      26,
                      850,
                      couleur: p.encre,
                    ).copyWith(height: 0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 9),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.encre, width: 1.5)),
              ),
              child: ClipRect(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: _Drapeaux(palette: p, pays: pays, centre: false),
                ),
              ),
            ),
          ),
        ],
      );
    }
    final premier = page.rangs.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        entete,
        if (premier != null) _PremierAffiche(palette: p, rang: premier),
        for (var i = 1; i < page.rangs.length && i < 3; i++)
          _Arrivee(
            retard: 400 + (i - 1) * 120,
            child: Container(
              margin: EdgeInsets.only(top: i == 1 ? 10 : 0),
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.encre, width: 1.5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  SizedBox(
                    width: 20,
                    child: Text(
                      '${i + 1}',
                      style: _archivo(13, 700, couleur: p.encre),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      page.rangs[i].nom.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _archivo(17, 700, couleur: p.encre),
                    ),
                  ),
                  _Compte(
                    valeur: page.rangs[i].visites,
                    retard: 400 + (i - 1) * 120,
                    style: _archivo(17, 700, couleur: p.accent),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Le premier de l'affiche : « N°1 · 33 VISITES », son nom en grand, mot
/// par mot, et son chiffre en contour derrière.
class _PremierAffiche extends StatelessWidget {
  const _PremierAffiche({required this.palette, required this.rang});

  final PaletteCouverture palette;
  final RangCouvertureVue rang;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final mots = rang.nom.toUpperCase().split(RegExp(r'\s+'));
    const taille = 46.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -6,
          top: -10,
          child: _Arrivee(
            retard: 500,
            duree: 1000,
            child: _Compte(
              valeur: rang.visites,
              retard: 500,
              style: _archivo(124, 900).copyWith(
                height: 1,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.5
                  ..color = p.fantome,
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Arrivee(
              retard: 250,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(tr.n1, style: _archivo(13, 700, couleur: p.encre)),
                  const SizedBox(width: 10),
                  _Compte(
                    valeur: rang.visites,
                    retard: 250,
                    style: _archivo(13, 800, couleur: p.accent),
                  ),
                  const SizedBox(width: 5),
                  Text(rang.unite.toUpperCase(), style: _mono(9.5, p.accent)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            // Sur une ligne : un nom trop long rapetisse.
            SizedBox(
              height: taille * 0.95,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    for (var i = 0; i < mots.length; i++) ...[
                      if (i > 0) const SizedBox(width: taille * 0.2),
                      _Monte(
                        retard: i * 110,
                        child: Text(
                          mots[i],
                          maxLines: 1,
                          softWrap: false,
                          style: _archivo(
                            taille,
                            850,
                            couleur: p.encre,
                          ).copyWith(height: 0.95, letterSpacing: -0.5),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------
//  L'ardoise
// ---------------------------------------------------------------

class _PageArdoise extends StatelessWidget {
  const _PageArdoise({
    required this.palette,
    required this.page,
    required this.reserve,
  });

  final PaletteCouverture palette;
  final PageCouvertureVue page;
  final EdgeInsets reserve;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final entete = _Entete(palette: p, titre: page.titre, reserve: reserve);
    final pays = page.pays;
    if (pays != null) {
      return Column(
        children: [
          entete,
          _Craie(
            child: _Compte(
              valeur: pays.length,
              style: _craie(62, p.accent).copyWith(height: 0.95),
            ),
          ),
          Text(
            (page.libellePays ?? '').toUpperCase(),
            style: _mono(10, p.encre.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                child: _Drapeaux(palette: p, pays: pays, centre: true),
              ),
            ),
          ),
        ],
      );
    }
    Widget place(int i) {
      final r = page.rangs[i];
      final grand = i == 0;
      final rond = grand ? 34.0 : 24.0;
      return Column(
        children: [
          Text(
            tr.nRang(i + 1),
            style: _mono(9.5, p.encre.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: _Craie(
                  retard: i * 260,
                  child: Text(
                    r.nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _craie(grand ? 36 : 19, p.encre),
                  ),
                ),
              ),
              SizedBox(width: grand ? 10 : 6),
              _Arrivee(
                retard: i * 260 + 500,
                child: _Rond(
                  palette: p,
                  taille: rond,
                  child: _Compte(
                    valeur: r.visites,
                    retard: i * 260 + 550,
                    style: TextStyle(
                      fontFamily: PaletteCouverture.serif,
                      fontSize: rond * 0.56,
                      color: p.accent,
                      height: 1,
                    ),
                  ),
                ),
              ),
              if (grand) ...[
                const SizedBox(width: 6),
                Text(
                  r.unite.toUpperCase(),
                  style: _mono(9, p.encre.withValues(alpha: 0.65)),
                ),
              ],
            ],
          ),
        ],
      );
    }

    return Column(
      children: [
        entete,
        if (page.rangs.isNotEmpty) ...[const SizedBox(height: 6), place(0)],
        if (page.rangs.length > 1) ...[
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: place(1)),
              const SizedBox(width: 12),
              Expanded(
                child: page.rangs.length > 2
                    ? place(2)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Le chiffre de l'ardoise, entouré à la craie d'un rond qui n'est pas
/// tout à fait rond.
class _Rond extends StatelessWidget {
  const _Rond({
    required this.palette,
    required this.taille,
    required this.child,
  });

  final PaletteCouverture palette;
  final double taille;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -5 * math.pi / 180,
      child: CustomPaint(
        painter: _PeintreRond(palette.accent),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: taille, minHeight: taille),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Center(widthFactor: 1, heightFactor: 1, child: child),
          ),
        ),
      ),
    );
  }
}

class _PeintreRond extends CustomPainter {
  _PeintreRond(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size t) {
    final w = t.width, h = t.height;
    // « 52% 48% 55% 45% / 50% 56% 44% 50% », comme la maquette.
    final forme = RRect.fromLTRBAndCorners(
      0.75,
      0.75,
      w - 0.75,
      h - 0.75,
      topLeft: Radius.elliptical(w * 0.52, h * 0.50),
      topRight: Radius.elliptical(w * 0.48, h * 0.56),
      bottomRight: Radius.elliptical(w * 0.55, h * 0.44),
      bottomLeft: Radius.elliptical(w * 0.45, h * 0.50),
    );
    canvas.drawRRect(
      forme,
      Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_PeintreRond ancien) => ancien.couleur != couleur;
}

// ---------------------------------------------------------------
//  Commun
// ---------------------------------------------------------------

class _Drapeaux extends StatelessWidget {
  const _Drapeaux({
    required this.palette,
    required this.pays,
    required this.centre,
  });

  final PaletteCouverture palette;
  final List<PaysCouvertureVue> pays;
  final bool centre;

  @override
  Widget build(BuildContext context) {
    final n = pays.length;
    final hauteur = n <= 8
        ? 12.0
        : n <= 20
        ? 11.0
        : 10.0;
    final contour = palette.sombre
        ? palette.encre.withValues(alpha: 0.35)
        : palette.encre.withValues(alpha: 0.25);
    return Wrap(
      alignment: centre ? WrapAlignment.center : WrapAlignment.start,
      spacing: 6,
      runSpacing: 7,
      children: [
        for (var i = 0; i < n; i++)
          _Arrivee(
            retard: 500 + i * 18,
            duree: 500,
            child: Semantics(
              label: pays[i].nom,
              child: TablDrapeau(
                code: pays[i].code,
                hauteur: hauteur,
                contour: contour,
              ),
            ),
          ),
      ],
    );
  }
}

/// Les places du Top 3, en pointillés, tant qu'il n'y a aucun restaurant.
class _PageVide extends StatelessWidget {
  const _PageVide({
    required this.palette,
    required this.reserve,
    required this.invitation,
  });

  final PaletteCouverture palette;
  final EdgeInsets reserve;
  final ({String libelle, VoidCallback onPresse})? invitation;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    Widget pointilles(double largeur, {double opacite = 0.3}) => SizedBox(
      width: largeur,
      height: 2,
      child: CustomPaint(
        painter: _PeintrePointilles(p.encre.withValues(alpha: opacite)),
      ),
    );
    final entete = _Entete(
      palette: p,
      titre: tr.top3Restaurants,
      reserve: reserve,
    );
    final invitation = this.invitation;
    final bouton = invitation == null
        ? null
        : _Arrivee(
            retard: 500,
            child: TablCible(
              id: 'ajouter-souvenir',
              rayon: 24,
              marge: 5,
              child: Semantics(
                button: true,
                child: GestureDetector(
                  onTap: invitation.onPresse,
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: p.affiche
                        ? BoxDecoration(
                            color: p.encre,
                            borderRadius: BorderRadius.circular(19),
                          )
                        : BoxDecoration(
                            borderRadius: BorderRadius.circular(19),
                            border: Border.all(color: p.encre, width: 1.5),
                          ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        invitation.libelle,
                        style: TextStyle(
                          fontFamily: PaletteCouverture.archivo,
                          fontSize: 14,
                          fontVariations: const [FontVariation('wght', 600)],
                          color: p.affiche ? p.fond : p.encre,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
    if (p.affiche) {
      Widget ligne(int i, int retard) => _Arrivee(
        retard: retard,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: p.encre, width: 1.5)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: Text('$i', style: _archivo(13, 700, couleur: p.encre)),
              ),
              Expanded(
                child: LayoutBuilder(builder: (_, c) => pointilles(c.maxWidth)),
              ),
            ],
          ),
        ),
      );
      return TablCible(
        id: 'top3',
        rayon: 12,
        marge: 8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            entete,
            SizedBox(
              height: 70,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -3,
                    top: -8,
                    child: _Arrivee(
                      duree: 1000,
                      child: Text(
                        '1',
                        style: _archivo(96, 900).copyWith(
                          height: 1,
                          foreground: Paint()
                            ..style = PaintingStyle.stroke
                            ..strokeWidth = 1.5
                            ..color = p.encre.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 64,
                    right: 0,
                    bottom: bouton == null ? 16 : 10,
                    child: bouton == null
                        ? LayoutBuilder(
                            builder: (_, c) =>
                                pointilles(c.maxWidth, opacite: 0.35),
                          )
                        : Align(alignment: Alignment.centerLeft, child: bouton),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            ligne(2, 300),
            ligne(3, 400),
          ],
        ),
      );
    }
    Widget place(int i, {required bool grand, required int retard}) => _Arrivee(
      retard: retard,
      child: Column(
        children: [
          Text(tr.nRang(i), style: _mono(9.5, p.encre.withValues(alpha: 0.6))),
          const SizedBox(height: 10),
          pointilles(grand ? 170 : 90, opacite: 0.4),
        ],
      ),
    );
    return TablCible(
      id: 'top3',
      rayon: 12,
      marge: 8,
      child: Column(
        children: [
          entete,
          const SizedBox(height: 6),
          place(1, grand: true, retard: 0),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: place(2, grand: false, retard: 250)),
              Expanded(child: place(3, grand: false, retard: 350)),
            ],
          ),
          if (bouton != null) ...[const SizedBox(height: 16), bouton],
        ],
      ),
    );
  }
}

class _PeintrePointilles extends CustomPainter {
  _PeintrePointilles(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size t) {
    final pinceau = Paint()
      ..color = couleur
      ..strokeWidth = 2;
    for (var x = 0.0; x < t.width; x += 10) {
      canvas.drawLine(
        Offset(x, t.height / 2),
        Offset(math.min(x + 5, t.width), t.height / 2),
        pinceau,
      );
    }
  }

  @override
  bool shouldRepaint(_PeintrePointilles ancien) => ancien.couleur != couleur;
}

/// Une animation qui démarre après [retard] millisecondes.
abstract class _AnimationRetardee extends StatefulWidget {
  const _AnimationRetardee({
    required this.child,
    this.retard = 0,
    this.duree = 600,
  });

  final Widget child;
  final int retard;
  final int duree;
}

abstract class _EtatAnimationRetardee<T extends _AnimationRetardee>
    extends State<T>
    with SingleTickerProviderStateMixin {
  // Le retard fait partie de l'animation (pas de minuterie à part) : elle
  // tourne dès l'arrivée et ne démarre vraiment qu'après lui.
  late final controleur = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.retard + widget.duree),
  )..forward();

  @override
  void dispose() {
    controleur.dispose();
    super.dispose();
  }

  Interval _apresRetard(Curve courbe) => Interval(
    widget.retard / (widget.retard + widget.duree),
    1,
    curve: courbe,
  );

  Animation<double> get avancee =>
      CurvedAnimation(parent: controleur, curve: _apresRetard(_courbe));
}

/// Arrive en fondu, en remontant un peu.
class _Arrivee extends _AnimationRetardee {
  const _Arrivee({required super.child, super.retard, super.duree});

  @override
  State<_Arrivee> createState() => _ArriveeState();
}

class _ArriveeState extends _EtatAnimationRetardee<_Arrivee> {
  @override
  Widget build(BuildContext context) {
    final a = avancee;
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(a),
        child: widget.child,
      ),
    );
  }
}

/// Monte de sous sa ligne, comme un mot d'affiche.
class _Monte extends _AnimationRetardee {
  const _Monte({required super.child, super.retard}) : super(duree: 800);

  @override
  State<_Monte> createState() => _MonteState();
}

class _MonteState extends _EtatAnimationRetardee<_Monte> {
  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(avancee),
        child: widget.child,
      ),
    );
  }
}

/// S'écrit à la craie : un fondu un peu flou.
class _Craie extends _AnimationRetardee {
  const _Craie({required super.child, super.retard}) : super(duree: 900);

  @override
  State<_Craie> createState() => _CraieState();
}

class _CraieState extends _EtatAnimationRetardee<_Craie> {
  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CurvedAnimation(
      parent: controleur,
      curve: _apresRetard(Curves.easeOut),
    ),
    child: widget.child,
  );
}

/// Un chiffre qui monte jusqu'à sa valeur.
class _Compte extends StatelessWidget {
  const _Compte({required this.valeur, required this.style, this.retard = 0});

  final int valeur;
  final TextStyle style;
  final int retard;

  @override
  Widget build(BuildContext context) {
    final duree = math.min(900, 300 + valeur * 30) + retard;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: valeur.toDouble()),
      duration: Duration(milliseconds: duree),
      curve: Interval(retard / duree, 1, curve: Curves.easeOutCubic),
      builder: (context, v, _) => Text(
        '${v.round()}',
        style: style.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
