import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';

void main() {
  test('symbolOptionsForHazard differentiates pothole/bump icons and dims possiblyFixed', () {
    const Hazard activePothole = Hazard(
      id: 'h-1',
      type: HazardType.pothole,
      position: LatLngPoint(latitude: 41.0082, longitude: 28.9784),
      confidence: 0.9,
      status: HazardStatus.active,
    );
    const Hazard dimmedBump = Hazard(
      id: 'h-2',
      type: HazardType.bump,
      position: LatLngPoint(latitude: 41.0090, longitude: 28.9790),
      confidence: 0.4,
      status: HazardStatus.possiblyFixed,
    );

    final SymbolOptions potholeOptions = symbolOptionsForHazard(activePothole);
    expect(potholeOptions.iconImage, HazardMarkerAssets.potholeIcon);
    expect(potholeOptions.iconOpacity, HazardMarkerAssets.activeIconOpacity);
    expect(potholeOptions.zIndex, 2);
    expect(potholeOptions.geometry, const LatLng(41.0082, 28.9784));

    final SymbolOptions bumpOptions = symbolOptionsForHazard(dimmedBump);
    expect(bumpOptions.iconImage, HazardMarkerAssets.bumpIcon);
    expect(
      bumpOptions.iconOpacity,
      HazardMarkerAssets.possiblyFixedIconOpacity,
    );
    expect(bumpOptions.zIndex, 1);
    expect(bumpOptions.geometry, const LatLng(41.0090, 28.9790));
  });
}
