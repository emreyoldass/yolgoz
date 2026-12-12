import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/map_constants.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';

void main() {
  test('symbolOptionsForHazard renders active signs at full opacity and dims unconfirmed/possiblyFixed', () {
    const Hazard activePothole = Hazard(
      id: 'h-1',
      type: HazardType.pothole,
      position: LatLngPoint(latitude: 41.0082, longitude: 28.9784),
      confidence: 0.9,
      status: HazardStatus.active,
      uniqueDevices: 5,
    );
    const Hazard unconfirmedPothole = Hazard(
      id: 'h-unconfirmed',
      type: HazardType.pothole,
      position: LatLngPoint(latitude: 41.0085, longitude: 28.9788),
      confidence: 0.5,
      status: HazardStatus.unconfirmed,
      uniqueDevices: 2,
    );
    const Hazard dimmedBump = Hazard(
      id: 'h-2',
      type: HazardType.bump,
      position: LatLngPoint(latitude: 41.0090, longitude: 28.9790),
      confidence: 0.4,
      status: HazardStatus.possiblyFixed,
    );

    final SymbolOptions activeOptions = symbolOptionsForHazard(activePothole);
    expect(activeOptions.iconImage, HazardMarkerAssets.potholeIcon);
    expect(activeOptions.iconOpacity, HazardMarkerAssets.activeIconOpacity);
    expect(activeOptions.iconOpacity, 1.0);
    expect(activeOptions.zIndex, 2);
    expect(activeOptions.geometry, const LatLng(41.0082, 28.9784));

    final SymbolOptions unconfirmedOptions = symbolOptionsForHazard(
      unconfirmedPothole,
    );
    expect(unconfirmedOptions.iconImage, HazardMarkerAssets.potholeIcon);
    expect(
      unconfirmedOptions.iconOpacity,
      HazardMarkerAssets.passiveIconOpacity,
    );
    expect(unconfirmedOptions.iconOpacity, 0.45);
    expect(unconfirmedOptions.zIndex, 1);
    expect(unconfirmedOptions.geometry, const LatLng(41.0085, 28.9788));

    final SymbolOptions bumpOptions = symbolOptionsForHazard(dimmedBump);
    expect(bumpOptions.iconImage, HazardMarkerAssets.bumpIcon);
    expect(
      bumpOptions.iconOpacity,
      HazardMarkerAssets.possiblyFixedIconOpacity,
    );
    expect(bumpOptions.iconOpacity, 0.45);
    expect(bumpOptions.zIndex, 1);
    expect(bumpOptions.geometry, const LatLng(41.0090, 28.9790));
  });

  test(
    'MapConstants.styleUrlForBrightness selects light and dark style URLs',
    () {
      expect(
        MapConstants.darkMapStyleUrl,
        'https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json',
      );
      expect(
        MapConstants.styleUrlForBrightness(false),
        MapConstants.openFreeMapStyleUrl,
      );
      expect(
        MapConstants.styleUrlForBrightness(true),
        MapConstants.darkMapStyleUrl,
      );
    },
  );
}
