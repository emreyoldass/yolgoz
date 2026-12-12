import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_cluster.dart';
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

  test('symbolOptionsForCluster delegates single-hazard clusters and formats multi-hazard clusters', () {
    const Hazard activePothole = Hazard(
      id: 'h-1',
      type: HazardType.pothole,
      position: LatLngPoint(latitude: 41.0082, longitude: 28.9784),
      confidence: 0.9,
      status: HazardStatus.active,
      uniqueDevices: 5,
    );
    const Hazard passivePothole = Hazard(
      id: 'h-2',
      type: HazardType.pothole,
      position: LatLngPoint(latitude: 41.0084, longitude: 28.9786),
      confidence: 0.5,
      status: HazardStatus.unconfirmed,
      uniqueDevices: 2,
    );
    const Hazard passiveBump = Hazard(
      id: 'h-3',
      type: HazardType.bump,
      position: LatLngPoint(latitude: 41.0086, longitude: 28.9788),
      confidence: 0.4,
      status: HazardStatus.possiblyFixed,
    );

    final HazardCluster singleCluster = HazardCluster(
      center: activePothole.position,
      hazards: const <Hazard>[activePothole],
    );
    final SymbolOptions singleOptions = symbolOptionsForCluster(singleCluster);
    expect(singleOptions.iconImage, HazardMarkerAssets.potholeIcon);
    expect(singleOptions.iconOpacity, HazardMarkerAssets.activeIconOpacity);
    expect(singleOptions.iconSize, 1.0);
    expect(singleOptions.textField, isNull);
    expect(singleOptions.zIndex, 2);

    final HazardCluster activeCluster = HazardCluster(
      center: const LatLngPoint(latitude: 41.0084, longitude: 28.9786),
      hazards: const <Hazard>[activePothole, passivePothole, passiveBump],
    );
    final SymbolOptions activeClusterOptions = symbolOptionsForCluster(
      activeCluster,
    );
    expect(activeClusterOptions.geometry, const LatLng(41.0084, 28.9786));
    expect(activeClusterOptions.iconImage, HazardMarkerAssets.potholeIcon);
    expect(activeClusterOptions.iconOpacity, 1.0);
    expect(activeClusterOptions.iconSize, 1.15);
    expect(activeClusterOptions.textField, '3');
    expect(activeClusterOptions.textSize, 13.0);
    expect(activeClusterOptions.textColor, '#FFFFFF');
    expect(activeClusterOptions.textHaloColor, '#B71C1C');
    expect(activeClusterOptions.textHaloWidth, 2.0);
    expect(activeClusterOptions.textOffset, const Offset(0, -1.6));
    expect(activeClusterOptions.zIndex, 3);

    final HazardCluster passiveBumpCluster = HazardCluster(
      center: const LatLngPoint(latitude: 41.0085, longitude: 28.9787),
      hazards: const <Hazard>[passiveBump, passiveBump],
    );
    final SymbolOptions passiveClusterOptions = symbolOptionsForCluster(
      passiveBumpCluster,
    );
    expect(passiveClusterOptions.iconImage, HazardMarkerAssets.bumpIcon);
    expect(passiveClusterOptions.iconOpacity, 0.65);
    expect(passiveClusterOptions.textField, '2');
    expect(passiveClusterOptions.zIndex, 3);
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
