// La carte native n'existe pas hors d'un appareil : une carte factice,
// partagée par les tests des écrans qui en montrent une.
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart';

/// Mapbox sans vue native : la place de la carte, vide. Le test appelle
/// lui-même ce que la carte signalerait (zone, tap). À poser avant :
/// `MapboxMapsFlutterPlatform.instance = CarteFactice()`.
final class CarteFactice extends MapboxMapsFlutterPlatform {
  @override
  Widget buildView({
    required String styleUri,
    PlatformMapCreatedCallback? onMapCreated,
    ViewportState? viewport,
    ViewportTransition? viewportTransition,
    void Function(bool)? viewportTransitionCompletion,
    void Function(MapEvent)? onMapEvent,
    MapOptions? mapOptions,
    bool? textureView,
    // ignore: experimental_member_use
    required AndroidPlatformViewHostingMode androidHostingMode,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    bool? isOpaque = true,
  }) => const SizedBox.expand();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('carte factice');
}
