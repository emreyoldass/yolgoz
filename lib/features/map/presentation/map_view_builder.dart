import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Abstraction over map camera updates so widget tests avoid native views.
abstract interface class MapViewportController {
  /// Animates the map camera to [target] at [zoom].
  Future<void> animateTo(LatLngPoint target, {required double zoom});
}

/// Production [MapViewportController] backed by [MapLibreMapController].
final class MapLibreViewportController implements MapViewportController {
  /// Wraps a [MapLibreMapController].
  const MapLibreViewportController(this._controller);

  final MapLibreMapController _controller;

  @override
  Future<void> animateTo(LatLngPoint target, {required double zoom}) async {
    await _controller.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(target.latitude, target.longitude),
        zoom,
      ),
    );
  }
}

/// Immutable configuration passed to [MapViewBuilder].
final class MapViewConfig {
  /// Creates a [MapViewConfig].
  const MapViewConfig({
    required this.initialTarget,
    required this.initialZoom,
    required this.styleUrl,
    required this.myLocationEnabled,
    required this.onMapCreated,
  });

  /// Initial geographic center for the map camera.
  final LatLngPoint initialTarget;

  /// Initial camera zoom level.
  final double initialZoom;

  /// MapLibre style JSON URL.
  final String styleUrl;

  /// Whether the native user-location layer should be displayed.
  final bool myLocationEnabled;

  /// Callback invoked once the underlying map viewport controller is ready.
  final void Function(MapViewportController controller) onMapCreated;
}

/// Builder signature for creating the map widget behind a test seam.
typedef MapViewBuilder = Widget Function(MapViewConfig config);

/// Default [MapViewBuilder] rendering a live [MapLibreMap].
Widget buildMapLibreMapView(MapViewConfig config) {
  return MapLibreMap(
    initialCameraPosition: CameraPosition(
      target: LatLng(
        config.initialTarget.latitude,
        config.initialTarget.longitude,
      ),
      zoom: config.initialZoom,
    ),
    styleString: config.styleUrl,
    myLocationEnabled: config.myLocationEnabled,
    myLocationTrackingMode: MyLocationTrackingMode.none,
    myLocationRenderMode: MyLocationRenderMode.normal,
    compassEnabled: true,
    compassViewPosition: CompassViewPosition.topLeft,
    logoEnabled: false,
    attributionEnabled: true,
    attributionButtonPosition: AttributionButtonPosition.bottomLeft,
    onMapCreated: (MapLibreMapController controller) {
      config.onMapCreated(MapLibreViewportController(controller));
    },
  );
}
