import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'indicateur_page.dart';

/// Des cartes qu'on fait glisser de côté, dans les deux sens et sans fin
/// (après la dernière revient la première) : les encarts du Fil. Chacune
/// garde sa hauteur ; pendant le glissement, la hauteur passe de l'une à
/// l'autre. Des points, dans la marge du bas ([basDesPoints] depuis le
/// bas), disent combien il y en a. Une seule : elle, sans rien autour.
class TablPagesGlissantes extends StatefulWidget {
  const TablPagesGlissantes({
    super.key,
    required this.pages,
    this.basDesPoints = 8,
  });

  final List<Widget> pages;
  final double basDesPoints;

  @override
  State<TablPagesGlissantes> createState() => _TablPagesGlissantesState();
}

class _TablPagesGlissantesState extends State<TablPagesGlissantes> {
  /// Assez de tours pour ne jamais buter, d'un côté comme de l'autre.
  static const _tours = 1000;

  late final int _depart = widget.pages.length * _tours;
  late final _controleur = PageController(initialPage: _depart);
  late double _page = _depart.toDouble();

  /// La hauteur de chaque carte, mesurée une fois dessinée.
  final _hauteurs = <int, double>{};

  int get _nombre => widget.pages.length;

  @override
  void initState() {
    super.initState();
    _controleur.addListener(_suivre);
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  void _suivre() {
    final page = _controleur.page;
    if (page != null && page != _page) setState(() => _page = page);
  }

  /// Une carte mesurée (pendant la mise en page : noté juste après).
  void _noter(int carte, double hauteur) {
    if (_hauteurs[carte] == hauteur) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _hauteurs[carte] = hauteur);
    });
  }

  /// Entre celle de gauche et celle de droite, selon où en est le doigt.
  double? get _hauteur {
    final gauche = _page.floor();
    final hGauche = _hauteurs[gauche % _nombre];
    if (hGauche == null) return null;
    final hDroite = _hauteurs[(gauche + 1) % _nombre] ?? hGauche;
    return lerpDouble(hGauche, hDroite, _page - gauche);
  }

  @override
  Widget build(BuildContext context) {
    if (_nombre == 1) return widget.pages.single;
    return Stack(
      children: [
        SizedBox(
          // Avant la première mesure : presque rien, le temps d'une image.
          height: _hauteur ?? 1,
          child: PageView.builder(
            controller: _controleur,
            itemBuilder: (context, i) => OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: _Mesure(
                onHauteur: (h) => _noter(i % _nombre, h),
                child: widget.pages[i % _nombre],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: widget.basDesPoints,
          child: Center(
            child: TablIndicateurPage(
              total: _nombre,
              index: _page.round() % _nombre,
            ),
          ),
        ),
      ],
    );
  }
}

/// Dit la hauteur de son enfant après chaque mise en page.
class _Mesure extends SingleChildRenderObjectWidget {
  const _Mesure({required this.onHauteur, required super.child});

  final ValueChanged<double> onHauteur;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenduMesure(onHauteur);

  @override
  void updateRenderObject(BuildContext context, _RenduMesure renderObject) =>
      renderObject.onHauteur = onHauteur;
}

class _RenduMesure extends RenderProxyBox {
  _RenduMesure(this.onHauteur);

  ValueChanged<double> onHauteur;

  @override
  void performLayout() {
    super.performLayout();
    onHauteur(size.height);
  }
}
