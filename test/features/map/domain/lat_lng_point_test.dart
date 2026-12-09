import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

void main() {
  test('LatLngPoint compares by latitude and longitude', () {
    const LatLngPoint a = LatLngPoint(latitude: 41.0082, longitude: 28.9784);
    const LatLngPoint b = LatLngPoint(latitude: 41.0082, longitude: 28.9784);
    const LatLngPoint c = LatLngPoint(latitude: 39.9334, longitude: 32.8597);

    expect(a, equals(b));
    expect(a.hashCode, equals(b.hashCode));
    expect(a, isNot(equals(c)));
  });

  test('LatLngPoint.toString does not expose raw coordinates', () {
    const LatLngPoint point = LatLngPoint(
      latitude: 41.0082,
      longitude: 28.9784,
    );

    final String rendered = point.toString();
    expect(rendered, isNot(contains('41.0082')));
    expect(rendered, isNot(contains('28.9784')));
  });
}
