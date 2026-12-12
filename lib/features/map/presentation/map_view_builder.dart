import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:yolgoz/features/hazards/domain/geo_bounds.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_cluster.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Bundled Flutter asset paths for hazard map markers.
final class HazardMarkerAssets {
  const HazardMarkerAssets._();

  /// Asset path for pothole markers (resolved with 2.0x/3.0x variants).
  static const String potholeIcon = 'assets/icons/hazard_pothole.png';

  /// Asset path for speed-bump markers (resolved with 2.0x/3.0x variants).
  static const String bumpIcon = 'assets/icons/hazard_bump.png';

  /// Opacity applied to active (confirmed) road-sign markers.
  static const double activeIconOpacity = 1.0;

  /// Dimmed opacity applied to passive (`unconfirmed` and `possibly_fixed`) markers.
  static const double passiveIconOpacity = 0.45;

  /// Dimmed opacity applied to `possibly_fixed` hazard markers.
  static const double possiblyFixedIconOpacity = passiveIconOpacity;
}

/// Builds MapLibre [SymbolOptions] for rendering [hazard] on the map.
SymbolOptions symbolOptionsForHazard(Hazard hazard) {
  final bool isActive = hazard.status == HazardStatus.active;
  return SymbolOptions(
    geometry: LatLng(hazard.position.latitude, hazard.position.longitude),
    iconImage: switch (hazard.type) {
      HazardType.pothole => HazardMarkerAssets.potholeIcon,
      HazardType.bump => HazardMarkerAssets.bumpIcon,
    },
    iconOpacity: isActive
        ? HazardMarkerAssets.activeIconOpacity
        : HazardMarkerAssets.passiveIconOpacity,
    iconSize: 1.0,
    iconAnchor: 'center',
    zIndex: isActive ? 2 : 1,
  );
}

/// Builds MapLibre [SymbolOptions] for rendering a [HazardCluster] on the map.
///
/// Single-hazard clusters delegate directly to [symbolOptionsForHazard].
/// Multi-hazard clusters render the dominant road-sign icon with a count badge.
SymbolOptions symbolOptionsForCluster(HazardCluster cluster) {
  if (cluster.isSingle) {
    return symbolOptionsForHazard(cluster.hazards.first);
  }
  return SymbolOptions(
    geometry: LatLng(cluster.center.latitude, cluster.center.longitude),
    iconImage: switch (cluster.dominantType) {
      HazardType.pothole => HazardMarkerAssets.potholeIcon,
      HazardType.bump => HazardMarkerAssets.bumpIcon,
    },
    iconOpacity: cluster.hasActive ? 1.0 : 0.65,
    iconSize: 1.15,
    iconAnchor: 'center',
    textField: '${cluster.count}',
    textSize: 13.0,
    textColor: '#FFFFFF',
    textHaloColor: '#B71C1C',
    textHaloWidth: 2.0,
    textOffset: const Offset(0, -1.6),
    zIndex: 3,
  );
}

/// Snapshot of the map viewport reported when the camera becomes idle.
final class MapViewportSnapshot {
  /// Creates a [MapViewportSnapshot].
  const MapViewportSnapshot({
    required this.center,
    required this.zoom,
    this.bounds,
  });

  /// Current camera center coordinate.
  final LatLngPoint center;

  /// Current camera zoom level.
  final double zoom;

  /// Visible geographic bounds, when available from the underlying map view.
  final GeoBounds? bounds;
}

/// Abstraction over map camera and marker updates so widget tests avoid native views.
abstract interface class MapViewportController {
  /// Animates the map camera to [target] at [zoom].
  Future<void> animateTo(LatLngPoint target, {required double zoom});

  /// Replaces displayed hazard markers with [hazards].
  Future<void> setHazards(List<Hazard> hazards);
}

/// Production [MapViewportController] backed by [MapLibreMapController].
final class MapLibreViewportController implements MapViewportController {
  /// Wraps a [MapLibreMapController].
  MapLibreViewportController(
    this._controller, {
    this.onHazardTapped,
    double initialZoom = HazardClusterer.unclusteredMinZoom,
  }) : _currentZoom = initialZoom.isFinite
           ? initialZoom
           : HazardClusterer.unclusteredMinZoom;

  final MapLibreMapController _controller;

  /// Callback invoked when a hazard marker symbol is tapped.
  void Function(Hazard hazard)? onHazardTapped;

  final Map<String, Hazard> _symbolToHazard = <String, Hazard>{};
  final Map<String, HazardCluster> _symbolToCluster = <String, HazardCluster>{};
  List<Hazard> _latestHazards = const <Hazard>[];
  List<HazardCluster> _renderedClusters = const <HazardCluster>[];
  double _currentZoom;

  bool _styleLoaded = false;
  bool _isSyncingSymbols = false;
  bool _syncDirty = false;
  bool _isDisposed = false;
  bool _tapListenerRegistered = false;

  @override
  Future<void> animateTo(LatLngPoint target, {required double zoom}) async {
    if (_isDisposed || _controller.isDisposed) {
      return;
    }
    if (zoom.isFinite) {
      _currentZoom = zoom;
    }
    await _controller.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(target.latitude, target.longitude),
        zoom,
      ),
    );
  }

  @override
  Future<void> setHazards(List<Hazard> hazards) async {
    _latestHazards = List<Hazard>.unmodifiable(hazards);
    await _syncSymbols();
  }

  /// Switches the active MapLibre style without recreating the map view.
  Future<void> setStyle(String styleUrl) async {
    if (_isDisposed || _controller.isDisposed) {
      return;
    }
    _styleLoaded = false;
    try {
      await _controller.setStyle(styleUrl);
    } on PlatformException {
      // Style reloads or map teardown can interrupt platform calls safely.
    }
  }

  /// Must be called whenever the MapLibre style finishes loading.
  Future<void> handleStyleLoaded() async {
    if (_isDisposed || _controller.isDisposed) {
      return;
    }
    _styleLoaded = true;
    _renderedClusters = const <HazardCluster>[];

    if (!_tapListenerRegistered) {
      _controller.onSymbolTapped.add(_handleSymbolTap);
      _tapListenerRegistered = true;
    }

    try {
      await _controller.setSymbolIconAllowOverlap(true);
      await _controller.setSymbolIconIgnorePlacement(true);
      await _controller.setSymbolTextAllowOverlap(true);
      await _controller.setSymbolTextIgnorePlacement(true);
    } on PlatformException {
      // Style may reload concurrently; next style load re-applies settings.
    }

    await _syncSymbols();
  }

  /// Reads the current camera position and visible bounds from MapLibre.
  Future<MapViewportSnapshot?> readViewportSnapshot() async {
    if (_isDisposed || _controller.isDisposed) {
      return null;
    }

    CameraPosition? position = _controller.cameraPosition;
    if (!_isFiniteCameraPosition(position)) {
      try {
        position = await _controller.queryCameraPosition();
      } on PlatformException {
        return null;
      }
    }
    if (!_isFiniteCameraPosition(position) || position == null) {
      return null;
    }

    final double previousZoom = _currentZoom;
    _currentZoom = position.zoom;
    if (_latestHazards.isNotEmpty && previousZoom != _currentZoom) {
      unawaited(_syncSymbols());
    }

    GeoBounds? bounds;
    try {
      final LatLngBounds region = await _controller.getVisibleRegion();
      if (region.southwest.latitude.isFinite &&
          region.southwest.longitude.isFinite &&
          region.northeast.latitude.isFinite &&
          region.northeast.longitude.isFinite) {
        bounds = GeoBounds(
          southwest: LatLngPoint(
            latitude: region.southwest.latitude,
            longitude: region.southwest.longitude,
          ),
          northeast: LatLngPoint(
            latitude: region.northeast.latitude,
            longitude: region.northeast.longitude,
          ),
        );
      }
    } on PlatformException {
      bounds = null;
    }

    return MapViewportSnapshot(
      center: LatLngPoint(
        latitude: position.target.latitude,
        longitude: position.target.longitude,
      ),
      zoom: position.zoom,
      bounds: bounds,
    );
  }

  /// Releases registered listeners when the host widget disposes.
  void dispose() {
    _isDisposed = true;
    if (_tapListenerRegistered && !_controller.isDisposed) {
      _controller.onSymbolTapped.remove(_handleSymbolTap);
    }
    _tapListenerRegistered = false;
    _symbolToHazard.clear();
    _symbolToCluster.clear();
  }

  void _handleSymbolTap(Symbol symbol) {
    final Hazard? hazard = _symbolToHazard[symbol.id];
    if (hazard != null) {
      onHazardTapped?.call(hazard);
      return;
    }
    final HazardCluster? cluster = _symbolToCluster[symbol.id];
    if (cluster != null && !cluster.isSingle) {
      final double targetZoom = (_currentZoom + 2.0).clamp(14.0, 17.0);
      unawaited(animateTo(cluster.center, zoom: targetZoom));
    }
  }

  static bool _isFiniteCameraPosition(CameraPosition? position) {
    if (position == null) {
      return false;
    }
    return position.zoom.isFinite &&
        position.bearing.isFinite &&
        position.tilt.isFinite &&
        position.target.latitude.isFinite &&
        position.target.longitude.isFinite;
  }

  Future<void> _syncSymbols() async {
    if (!_styleLoaded || _isDisposed || _controller.isDisposed) {
      return;
    }
    if (_isSyncingSymbols) {
      _syncDirty = true;
      return;
    }

    _isSyncingSymbols = true;
    try {
      do {
        _syncDirty = false;
        final List<Hazard> target = _latestHazards;
        final List<HazardCluster> clusters = HazardClusterer.cluster(
          target,
          zoom: _currentZoom,
        );
        if (listEquals(_renderedClusters, clusters)) {
          continue;
        }
        if (_isDisposed || _controller.isDisposed) {
          return;
        }

        await _controller.clearSymbols();
        _symbolToHazard.clear();
        _symbolToCluster.clear();

        if (clusters.isEmpty) {
          _renderedClusters = const <HazardCluster>[];
          continue;
        }
        if (_isDisposed || _controller.isDisposed) {
          return;
        }

        final List<SymbolOptions> options = <SymbolOptions>[
          for (final HazardCluster cluster in clusters)
            symbolOptionsForCluster(cluster),
        ];
        final List<Map<String, dynamic>> data = <Map<String, dynamic>>[
          for (final HazardCluster cluster in clusters)
            cluster.isSingle
                ? <String, dynamic>{'hazardId': cluster.hazards.first.id}
                : <String, dynamic>{'clusterCount': cluster.count},
        ];

        final List<Symbol> created = await _controller.addSymbols(
          options,
          data,
        );
        for (int i = 0; i < created.length && i < clusters.length; i++) {
          final HazardCluster cluster = clusters[i];
          if (cluster.isSingle) {
            _symbolToHazard[created[i].id] = cluster.hazards.first;
          } else {
            _symbolToCluster[created[i].id] = cluster;
          }
        }
        _renderedClusters = clusters;
      } while (_syncDirty && !_isDisposed && !_controller.isDisposed);
    } on PlatformException {
      // Style reloads or map teardown can interrupt platform calls safely.
    } finally {
      _isSyncingSymbols = false;
    }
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
    this.onCameraIdle,
    this.onHazardTapped,
    this.onMapLongPressed,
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

  /// Callback invoked whenever the map camera becomes idle.
  final void Function(MapViewportSnapshot snapshot)? onCameraIdle;

  /// Callback invoked when the user taps a rendered hazard marker.
  final void Function(Hazard hazard)? onHazardTapped;

  /// Callback invoked when the user long-presses on the map surface.
  final void Function(LatLngPoint point)? onMapLongPressed;
}

/// Builder signature for creating the map widget behind a test seam.
typedef MapViewBuilder = Widget Function(MapViewConfig config);

/// Default [MapViewBuilder] rendering a live [MapLibreMap].
Widget buildMapLibreMapView(MapViewConfig config) {
  return _MapLibreMapHost(config: config);
}

class _MapLibreMapHost extends StatefulWidget {
  const _MapLibreMapHost({required this.config});

  final MapViewConfig config;

  @override
  State<_MapLibreMapHost> createState() => _MapLibreMapHostState();
}

class _MapLibreMapHostState extends State<_MapLibreMapHost> {
  MapLibreViewportController? _viewportController;

  @override
  void didUpdateWidget(_MapLibreMapHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _viewportController?.onHazardTapped = widget.config.onHazardTapped;
    if (oldWidget.config.styleUrl != widget.config.styleUrl) {
      final MapLibreViewportController? viewport = _viewportController;
      if (viewport != null) {
        unawaited(viewport.setStyle(widget.config.styleUrl));
      }
    }
  }

  @override
  void dispose() {
    _viewportController?.dispose();
    _viewportController = null;
    super.dispose();
  }

  Future<void> _emitViewportIdle() async {
    final MapLibreViewportController? controller = _viewportController;
    final void Function(MapViewportSnapshot snapshot)? onCameraIdle =
        widget.config.onCameraIdle;
    if (controller == null || onCameraIdle == null) {
      return;
    }
    final MapViewportSnapshot? snapshot = await controller
        .readViewportSnapshot();
    if (!mounted || snapshot == null) {
      return;
    }
    widget.config.onCameraIdle?.call(snapshot);
  }

  @override
  Widget build(BuildContext context) {
    return MapLibreMap(
      initialCameraPosition: CameraPosition(
        target: LatLng(
          widget.config.initialTarget.latitude,
          widget.config.initialTarget.longitude,
        ),
        zoom: widget.config.initialZoom,
      ),
      styleString: widget.config.styleUrl,
      trackCameraPosition: true,
      myLocationEnabled: widget.config.myLocationEnabled,
      myLocationTrackingMode: MyLocationTrackingMode.none,
      myLocationRenderMode: MyLocationRenderMode.normal,
      compassEnabled: true,
      compassViewPosition: CompassViewPosition.topLeft,
      compassViewMargins: const Point<num>(14, 60),
      logoEnabled: false,
      attributionEnabled: false,
      onMapCreated: (MapLibreMapController controller) {
        final MapLibreViewportController viewport = MapLibreViewportController(
          controller,
          onHazardTapped: widget.config.onHazardTapped,
          initialZoom: widget.config.initialZoom,
        );
        _viewportController = viewport;
        widget.config.onMapCreated(viewport);
      },
      onStyleLoadedCallback: () {
        final MapLibreViewportController? viewport = _viewportController;
        if (viewport == null) {
          return;
        }
        unawaited(
          viewport.handleStyleLoaded().then((_) => _emitViewportIdle()),
        );
      },
      onCameraIdle: () => unawaited(_emitViewportIdle()),
      onMapLongClick: (Point<double> _, LatLng coords) {
        if (!coords.latitude.isFinite || !coords.longitude.isFinite) {
          return;
        }
        widget.config.onMapLongPressed?.call(
          LatLngPoint(latitude: coords.latitude, longitude: coords.longitude),
        );
      },
    );
  }
}
