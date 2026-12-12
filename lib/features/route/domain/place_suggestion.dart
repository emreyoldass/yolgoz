import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Immutable geocoded destination suggestion held in RAM only.
final class PlaceSuggestion {
  /// Creates an immutable [PlaceSuggestion].
  const PlaceSuggestion({required this.label, required this.position});

  /// Human-readable place name or address returned by the geocoder.
  final String label;

  /// Geographic coordinate of the suggested place.
  final LatLngPoint position;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlaceSuggestion &&
          runtimeType == other.runtimeType &&
          label == other.label &&
          position == other.position;

  @override
  int get hashCode => Object.hash(label, position);

  @override
  String toString() => 'PlaceSuggestion(label: $label, position: redacted)';
}
