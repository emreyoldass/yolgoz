import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Default map configuration constants for YolGöz.
final class MapConstants {
  const MapConstants._();

  /// Fallback geographic center over Türkiye when location is unavailable.
  static const LatLngPoint turkiyeCenter = LatLngPoint(
    latitude: 39.0,
    longitude: 35.0,
  );

  /// Fallback zoom level showing Türkiye.
  static const double turkiyeDefaultZoom = 5.5;

  /// Target zoom level when centering on the user's current position.
  static const double userLocationZoom = 15.0;

  /// Free, API-keyless OpenFreeMap Liberty vector tile style URL.
  static const String openFreeMapStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';

  /// Free, API-keyless CARTO Dark Matter vector tile style URL for night driving.
  static const String darkMapStyleUrl =
      'https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json';

  /// Returns the map style URL matching the active theme brightness.
  static String styleUrlForBrightness(bool isDark) =>
      isDark ? darkMapStyleUrl : openFreeMapStyleUrl;
}
