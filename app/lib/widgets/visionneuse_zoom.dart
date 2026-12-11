import 'package:flutter/material.dart';

import '../theme/apparence.dart';
import '../theme/tokens.dart';
import 'bouton_verre.dart';
import 'verre.dart';

import '../l10n/textes.dart';

/// Des photos à lire en grand, sur fond noir : une recette, une page
/// écrite à la main. On agrandit à deux doigts (ou d'un double toucher)
/// et la photo reste agrandie le temps de la lire — à la différence de
/// [TablZoomPhoto], qui la rend à sa place quand on lève les doigts. On
/// feuillette en glissant, « 2 / 3 » en haut ; la croix ferme.
class TablVisionneuseZoom extends StatefulWidget {
  const TablVisionneuseZoom({
    super.key,
    required this.nombre,
    required this.photo,
    this.depart = 0,
  });

  final int nombre;

  /// La photo [index], en entier (`BoxFit.contain`).
  final Widget Function(BuildContext context, int index) photo;
  final int depart;

  /// Agrandie jusqu'à six fois : de quoi lire une écriture fine.
  static const double echelleMax = 6;

  static Future<void> ouvrir(
    BuildContext context, {
    required int nombre,
    required Widget Function(BuildContext context, int index) photo,
    int depart = 0,
  }) => Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: TablSurPhoto.fondVisionneuse,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) =>
          TablVisionneuseZoom(nombre: nombre, photo: photo, depart: depart),
      transitionsBuilder: (_, animation, _, enfant) =>
          FadeTransition(opacity: animation, child: enfant),
    ),
  );

  @override
  State<TablVisionneuseZoom> createState() => _TablVisionneuseZoomState();
}

class _TablVisionneuseZoomState extends State<TablVisionneuseZoom>
    with SingleTickerProviderStateMixin {
  late int _index = widget.depart.clamp(0, widget.nombre - 1);
  late final _pages = PageController(initialPage: _index);
  final _zoom = TransformationController();
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  Animation<Matrix4>? _vers;
  Offset _doubleToucher = Offset.zero;

  /// Agrandie : glisser déplace la photo, plus de feuilleter.
  bool _agrandie = false;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_suivreZoom);
    _animation.addListener(() {
      if (_vers case final vers?) _zoom.value = vers.value;
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    _animation.dispose();
    super.dispose();
  }

  void _suivreZoom() {
    final agrandie = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (agrandie != _agrandie) setState(() => _agrandie = agrandie);
  }

  /// Double toucher : agrandit trois fois autour du doigt, ou revient.
  void _basculerZoom() {
    final cible = _agrandie
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_doubleToucher.dx * 2,
              -_doubleToucher.dy * 2,
              0,
              1,
            )
            ..scaleByDouble(3, 3, 1, 1));
    _vers = Matrix4Tween(
      begin: _zoom.value,
      end: cible,
    ).animate(CurvedAnimation(parent: _animation, curve: Curves.easeOutCubic));
    _animation.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return TablNuit(
      ecranEntier: true,
      child: Material(
        color: TablSurPhoto.fondVisionneuse,
        child: Stack(
          children: [
            Positioned.fill(
              child: PageView.builder(
                controller: _pages,
                itemCount: widget.nombre,
                physics: _agrandie
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
                onPageChanged: (i) {
                  _zoom.value = Matrix4.identity();
                  setState(() => _index = i);
                },
                itemBuilder: (context, i) => GestureDetector(
                  onDoubleTapDown: (d) => _doubleToucher = d.localPosition,
                  onDoubleTap: _basculerZoom,
                  child: InteractiveViewer(
                    // Seule la photo affichée garde le zoom.
                    transformationController: i == _index ? _zoom : null,
                    maxScale: TablVisionneuseZoom.echelleMax,
                    child: Center(child: widget.photo(context, i)),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TablTokens.espaceM,
                    vertical: TablTokens.espaceS,
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 44),
                      Expanded(
                        // Sur du verre : lisible même sur une photo claire
                        // agrandie.
                        child: widget.nombre > 1
                            ? Center(
                                child: TablVerre(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  child: Text(
                                    '${_index + 1} / ${widget.nombre}',
                                    style: TablCouleurs.nuit.detail.copyWith(
                                      color: TablSurPhoto.ivoire,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox(),
                      ),
                      TablBoutonVerre(
                        icone: Icons.close_rounded,
                        libelle: tr.fermer,
                        onPresse: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
