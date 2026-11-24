import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Le flou du verre de création (prototype « Création V5 ») : flou de 20,
/// puis couleurs saturées à 1,5 pour que la photo dessous reste vivante.
final flouVerre = ImageFilter.compose(
  outer: const ColorFilter.matrix([
    1.3937, -0.3576, -0.0361, 0, 0, //
    -0.1063, 1.1424, -0.0361, 0, 0, //
    -0.1063, -0.3576, 1.4639, 0, 0, //
    0, 0, 0, 1, 0,
  ]),
  inner: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
);

/// La teinte nuit posée sur le flou : assez légère pour voir la photo.
const teinteVerre = 0.36;

/// Une surface de verre dépoli posée sur une photo ou sur le viseur :
/// toujours le verre sombre de la nuit, quelle que soit la charte, pour
/// rester lisible sur n'importe quelle image.
class VerreCamera extends StatelessWidget {
  const VerreCamera({
    super.key,
    required this.child,
    this.arrondi = TablTokens.arrondiM,
    this.padding = EdgeInsets.zero,
    this.teinte = TablSurPhoto.verre,
  });

  final Widget child;
  final double arrondi;
  final EdgeInsetsGeometry padding;

  /// La teinte posée sur le flou : `TablSurPhoto.verre` (36 %), ou
  /// `TablSurPhoto.verreRond` pour un rond, `verreChaud` hors restaurant.
  final Color teinte;

  @override
  Widget build(BuildContext context) {
    final forme = BorderRadius.circular(arrondi);
    return ClipRRect(
      borderRadius: forme,
      child: BackdropFilter(
        filter: flouVerre,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: teinte,
            borderRadius: forme,
            border: Border.all(color: TablSurPhoto.ivoire12),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
