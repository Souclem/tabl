import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Les onglets de la barre de navigation principale.
enum TablOnglet { feed, tables, carte, profil }

/// La barre de navigation : une capsule sombre qui flotte au-dessus du
/// contenu, dans toutes les chartes. Dans l'ordre : le Fil, l'Explorer,
/// publier (« + »), les Tables, le Profil. L'onglet choisi est dans une
/// pilule claire, son icône suivie de son nom ; les autres, l'icône
/// seule. La pilule glisse d'un onglet à l'autre.
///
/// [compacte] : la barre se tasse un peu pendant qu'on fait défiler vers
/// le bas, et reprend sa taille dès qu'on s'arrête.
///
/// Composant pur : reçoit l'onglet actif et des callbacks, ne décide rien.
class TablBarreNavigation extends StatelessWidget {
  const TablBarreNavigation({
    super.key,
    required this.ongletActif,
    required this.onSelection,
    required this.onPublier,
    this.compacte = false,
    this.pastilleTables = false,
    this.brouillonATerminer = false,
  });

  final TablOnglet ongletActif;
  final ValueChanged<TablOnglet> onSelection;
  final VoidCallback onPublier;
  final bool compacte;

  /// Petit point d'accent sur les Tables : du nouveau y attend.
  final bool pastilleTables;

  /// Petit point d'accent sur le « + » : un moment commencé attend d'être
  /// terminé.
  final bool brouillonATerminer;

  static const _hauteur = 60.0;
  static const _hauteurCompacte = 54.0;

  /// Le tour de la pilule, dans la capsule.
  static const _bord = 9.0;

  /// La place d'une icône seule.
  static const _case = 47.0;

  /// Distance au bas de l'écran : juste au-dessus du trait de l'iPhone.
  static double _marge(BuildContext context) {
    final securite = MediaQuery.paddingOf(context).bottom;
    return securite > 0 ? securite - 6 : TablTokens.espaceM;
  }

  /// Hauteur qu'occupe la barre en bas de l'écran (marge et zone de
  /// sécurité du téléphone comprises) — pour qu'un écran place ses
  /// éléments du bas juste au-dessus.
  static double hauteurOccupee(BuildContext context) =>
      _hauteur + _marge(context);

  static const _duree = Duration(milliseconds: 340);
  static const _courbe = Cubic(0.32, 1.05, 0.3, 1);

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final hauteur = compacte ? _hauteurCompacte : _hauteur;
    final bord = compacte ? _bord - 2 : _bord;
    final echelle = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    Widget onglet(
      TablOnglet o,
      String libelle,
      _Icone icone, {
      bool pastille = false,
    }) => _Onglet(
      libelle: libelle,
      icone: icone,
      actif: o == ongletActif,
      pastille: pastille,
      echelle: echelle,
      onPresse: () => onSelection(o),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: _marge(context)),
      child: Center(
        heightFactor: 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: const Cubic(0.2, 0.8, 0.2, 1),
          height: hauteur,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
            boxShadow: TablCouleurs.of(context).ombreBarre,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.plein.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
                  border: Border.all(color: c.bordFin),
                ),
                child: Padding(
                  padding: EdgeInsets.all(bord),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      onglet(TablOnglet.feed, 'Fil', _Icone.fil),
                      onglet(TablOnglet.carte, 'Explorer', _Icone.explorer),
                      _BoutonPublier(
                        onPresse: onPublier,
                        pastille: brouillonATerminer,
                      ),
                      onglet(
                        TablOnglet.tables,
                        'Tables',
                        _Icone.tables,
                        pastille: pastilleTables,
                      ),
                      onglet(TablOnglet.profil, 'Profil', _Icone.profil),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Un onglet : l'icône seule, ou, choisi, l'icône et son nom dans une
/// pilule claire.
class _Onglet extends StatefulWidget {
  const _Onglet({
    required this.libelle,
    required this.icone,
    required this.actif,
    required this.pastille,
    required this.echelle,
    required this.onPresse,
  });

  final String libelle;
  final _Icone icone;
  final bool actif;
  final bool pastille;
  final TextScaler echelle;
  final VoidCallback onPresse;

  @override
  State<_Onglet> createState() => _OngletState();
}

class _OngletState extends State<_Onglet> {
  bool _enfonce = false;

  static const _icone = 22.0;
  static const _ecart = 7.0;
  static const _retrait = 15.0;

  /// La largeur de la pilule : l'icône, son nom et leurs marges.
  double _largeurActive(TextStyle style) {
    final mesure = TextPainter(
      text: TextSpan(text: widget.libelle, style: style),
      textDirection: TextDirection.ltr,
      textScaler: widget.echelle,
      maxLines: 1,
    )..layout();
    final largeur = mesure.width;
    mesure.dispose();
    return _retrait + _icone + _ecart + largeur.ceilToDouble() + _retrait;
  }

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final actif = widget.actif;
    final style = c.ongletActif.copyWith(color: c.surTexte);
    final couleurIcone = actif ? c.surTexte : c.texteDetail;
    return Semantics(
      button: true,
      selected: actif,
      label: widget.libelle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _enfonce = true),
        onTapCancel: () => setState(() => _enfonce = false),
        onTapUp: (_) => setState(() => _enfonce = false),
        onTap: widget.onPresse,
        child: AnimatedScale(
          scale: _enfonce ? 0.92 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: TablBarreNavigation._duree,
            curve: TablBarreNavigation._courbe,
            width: actif ? _largeurActive(style) : TablBarreNavigation._case,
            decoration: BoxDecoration(
              color: actif ? c.texte : c.texte.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
            ),
            child: ClipRect(
              child: OverflowBox(
                maxWidth: double.infinity,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        TweenAnimationBuilder<Color?>(
                          tween: ColorTween(end: couleurIcone),
                          duration: TablBarreNavigation._duree,
                          builder: (_, couleur, _) => CustomPaint(
                            size: const Size.square(_icone),
                            painter: _PeintreIcone(widget.icone, couleur!),
                          ),
                        ),
                        if (widget.pastille)
                          const Positioned(top: -1, right: -3, child: _Point()),
                      ],
                    ),
                    if (actif) ...[
                      const SizedBox(width: _ecart),
                      Text(
                        widget.libelle,
                        maxLines: 1,
                        softWrap: false,
                        textScaler: widget.echelle,
                        style: style,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le petit point d'accent : quelque chose attend derrière.
class _Point extends StatelessWidget {
  const _Point();

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return SizedBox(
      width: 7,
      height: 7,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.accent,
          border: Border.all(color: c.plein, width: 1),
        ),
      ),
    );
  }
}

/// Le « + » de publication, comme une icône de la barre.
class _BoutonPublier extends StatefulWidget {
  const _BoutonPublier({required this.onPresse, this.pastille = false});

  final VoidCallback onPresse;
  final bool pastille;

  @override
  State<_BoutonPublier> createState() => _BoutonPublierState();
}

class _BoutonPublierState extends State<_BoutonPublier> {
  bool _enfonce = false;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Semantics(
      button: true,
      label: widget.pastille
          ? 'Publier un moment, un brouillon à terminer'
          : 'Publier un moment',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _enfonce = true),
        onTapCancel: () => setState(() => _enfonce = false),
        onTapUp: (_) => setState(() => _enfonce = false),
        onTap: widget.onPresse,
        child: AnimatedScale(
          scale: _enfonce ? 0.88 : 1,
          duration: const Duration(milliseconds: 120),
          child: SizedBox(
            width: TablBarreNavigation._case,
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CustomPaint(
                    size: const Size.square(24),
                    painter: _PeintrePlus(c.texte),
                  ),
                  Positioned(
                    top: 0,
                    right: -1,
                    child: AnimatedScale(
                      scale: widget.pastille ? 1 : 0,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      child: const _Point(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Icone { fil, tables, explorer, profil }

/// Les icônes de la barre, au trait (grille de 24, trait arrondi).
class _PeintreIcone extends CustomPainter {
  const _PeintreIcone(this.icone, this.couleur);

  final _Icone icone;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final trait = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = couleur;

    switch (icone) {
      case _Icone.fil:
        // Une carte : un cadre arrondi, son en-tête marqué d'un trait.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(4, 4.5, 20, 19.5),
            const Radius.circular(4.2),
          ),
          trait,
        );
        canvas.drawLine(const Offset(4, 10), const Offset(20, 10), trait);
      case _Icone.explorer:
        // Une boussole.
        canvas.drawCircle(const Offset(12, 12), 8.6, trait);
        final aiguille = Path()
          ..moveTo(15.4, 8.6)
          ..lineTo(13.4, 13.4)
          ..lineTo(8.6, 15.4)
          ..lineTo(10.6, 10.6)
          ..close();
        canvas.drawPath(aiguille, trait);
      case _Icone.tables:
        canvas.drawCircle(const Offset(9.3, 8.5), 3, trait);
        canvas.drawPath(
          Path()
            ..moveTo(3.7, 18.8)
            ..cubicTo(4.3, 15.4, 6.5, 13.5, 9.3, 13.5)
            ..cubicTo(12.1, 13.5, 14.3, 15.4, 14.9, 18.8)
            ..close(),
          trait,
        );
        canvas.drawCircle(const Offset(17.2, 9.6), 2.15, trait);
        canvas.drawPath(
          Path()
            ..moveTo(15.6, 14.2)
            ..cubicTo(18, 14.4, 19.6, 16.1, 20.2, 18.8),
          trait,
        );
      case _Icone.profil:
        canvas.drawCircle(const Offset(12, 8.1), 3.5, trait);
        canvas.drawPath(
          Path()
            ..moveTo(4.9, 19.8)
            ..cubicTo(5.8, 15.5, 8.5, 13.4, 12, 13.4)
            ..cubicTo(15.5, 13.4, 18.2, 15.5, 19.1, 19.8),
          trait,
        );
    }
  }

  @override
  bool shouldRepaint(_PeintreIcone ancien) =>
      ancien.icone != icone || ancien.couleur != couleur;
}

class _PeintrePlus extends CustomPainter {
  const _PeintrePlus(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final trait = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = couleur;
    canvas.drawLine(const Offset(12, 5), const Offset(12, 19), trait);
    canvas.drawLine(const Offset(5, 12), const Offset(19, 12), trait);
  }

  @override
  bool shouldRepaint(_PeintrePlus ancien) => ancien.couleur != couleur;
}
