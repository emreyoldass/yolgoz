import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:yolgoz/features/map/data/geolocator_location_repository.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';

class _FakeGeolocatorPlatform extends GeolocatorPlatform {
  LocationPermission permissionToReturn = LocationPermission.denied;
  LocationPermission requestResult = LocationPermission.whileInUse;
  bool throwInProgressOnRequest = false;
  bool serviceEnabled = true;
  Position? currentPosition;
  Position? lastKnownPosition;
  Object? positionError;
  bool openSettingsResult = true;
  int openSettingsCalls = 0;

  @override
  Future<LocationPermission> checkPermission() async => permissionToReturn;

  @override
  Future<LocationPermission> requestPermission() async {
    if (throwInProgressOnRequest) {
      throw const PermissionRequestInProgressException('Request in progress');
    }
    return requestResult;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    if (positionError != null) {
      throw positionError!;
    }
    return currentPosition!;
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async {
    return lastKnownPosition;
  }

  @override
  Future<bool> openAppSettings() async {
    openSettingsCalls += 1;
    return openSettingsResult;
  }
}

Position _position(double lat, double lng) {
  return Position(
    longitude: lng,
    latitude: lat,
    timestamp: DateTime.utc(2026, 12, 9),
    accuracy: 5.0,
    altitude: 0.0,
    altitudeAccuracy: 0.0,
    heading: 0.0,
    headingAccuracy: 0.0,
    speed: 0.0,
    speedAccuracy: 0.0,
  );
}

void main() {
  late _FakeGeolocatorPlatform fakePlatform;
  late GeolocatorLocationRepository repository;

  setUp(() {
    fakePlatform = _FakeGeolocatorPlatform();
    repository = GeolocatorLocationRepository(platform: fakePlatform);
  });

  test('maps Geolocator permission states accurately', () async {
    fakePlatform.permissionToReturn = LocationPermission.whileInUse;
    expect(
      await repository.checkPermission(),
      LocationPermissionStatus.granted,
    );

    fakePlatform.permissionToReturn = LocationPermission.always;
    expect(
      await repository.checkPermission(),
      LocationPermissionStatus.granted,
    );

    fakePlatform.permissionToReturn = LocationPermission.denied;
    expect(await repository.checkPermission(), LocationPermissionStatus.denied);

    fakePlatform.permissionToReturn = LocationPermission.unableToDetermine;
    expect(await repository.checkPermission(), LocationPermissionStatus.denied);

    fakePlatform.permissionToReturn = LocationPermission.deniedForever;
    expect(
      await repository.checkPermission(),
      LocationPermissionStatus.deniedForever,
    );
  });

  test(
    'requestPermission falls back to checkPermission when already in progress',
    () async {
      fakePlatform.throwInProgressOnRequest = true;
      fakePlatform.permissionToReturn = LocationPermission.whileInUse;

      expect(
        await repository.requestPermission(),
        LocationPermissionStatus.granted,
      );
    },
  );

  test(
    'getCurrentPosition returns coordinates when service and permission are on',
    () async {
      fakePlatform.serviceEnabled = true;
      fakePlatform.permissionToReturn = LocationPermission.whileInUse;
      fakePlatform.currentPosition = _position(41.0082, 28.9784);

      final LocationFixResult result = await repository.getCurrentPosition();

      expect(result, isA<LocationFixSuccess>());
      final LocationFixSuccess success = result as LocationFixSuccess;
      expect(
        success.point,
        const LatLngPoint(latitude: 41.0082, longitude: 28.9784),
      );
    },
  );

  test(
    'getCurrentPosition returns serviceDisabled when GPS is turned off',
    () async {
      fakePlatform.serviceEnabled = false;
      fakePlatform.permissionToReturn = LocationPermission.whileInUse;

      final LocationFixResult result = await repository.getCurrentPosition();

      expect(result, isA<LocationFixFailure>());
      expect(
        (result as LocationFixFailure).reason,
        LocationFailureReason.serviceDisabled,
      );
    },
  );

  test(
    'getCurrentPosition returns permissionDenied when permission is missing',
    () async {
      fakePlatform.serviceEnabled = true;
      fakePlatform.permissionToReturn = LocationPermission.denied;

      final LocationFixResult result = await repository.getCurrentPosition();

      expect(result, isA<LocationFixFailure>());
      expect(
        (result as LocationFixFailure).reason,
        LocationFailureReason.permissionDenied,
      );
    },
  );

  test(
    'getCurrentPosition falls back to last known position on timeout',
    () async {
      fakePlatform.serviceEnabled = true;
      fakePlatform.permissionToReturn = LocationPermission.whileInUse;
      fakePlatform.positionError = TimeoutException('timed out');
      fakePlatform.lastKnownPosition = _position(39.9334, 32.8597);

      final LocationFixResult result = await repository.getCurrentPosition();

      expect(result, isA<LocationFixSuccess>());
      expect(
        (result as LocationFixSuccess).point,
        const LatLngPoint(latitude: 39.9334, longitude: 32.8597),
      );
    },
  );

  test(
    'getCurrentPosition returns unavailable when timeout has no cached fix',
    () async {
      fakePlatform.serviceEnabled = true;
      fakePlatform.permissionToReturn = LocationPermission.whileInUse;
      fakePlatform.positionError = TimeoutException('timed out');
      fakePlatform.lastKnownPosition = null;

      final LocationFixResult result = await repository.getCurrentPosition();

      expect(result, isA<LocationFixFailure>());
      expect(
        (result as LocationFixFailure).reason,
        LocationFailureReason.unavailable,
      );
    },
  );

  test('openAppSettings delegates to GeolocatorPlatform', () async {
    expect(await repository.openAppSettings(), isTrue);
    expect(fakePlatform.openSettingsCalls, 1);
  });
}
