import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/route/domain/place_suggestion.dart';
import 'package:yolgoz/features/route/domain/route_path.dart';
import 'package:yolgoz/features/route/domain/route_repository.dart';

/// Minimal HTTP response model used by [OpenRouteServiceRepository].
final class RouteHttpResponse {
  /// Creates a [RouteHttpResponse].
  const RouteHttpResponse({required this.statusCode, required this.body});

  /// HTTP status code returned by the server.
  final int statusCode;

  /// Decoded UTF-8 response body.
  final String body;
}

/// Injectable HTTP executor callback so unit tests can mock OpenRouteService
/// without live network calls or extra pubspec dependencies.
typedef RouteHttpExecutor = Future<RouteHttpResponse> Function({
  required String method,
  required Uri uri,
  Map<String, String> headers,
  String? body,
});

/// OpenRouteService free-tier implementation of [RouteRepository].
///
/// Uses `dart:io` [HttpClient] directly (zero extra dependencies) and keeps all
/// route queries strictly in RAM without persisting any history.
final class OpenRouteServiceRepository implements RouteRepository {
  /// Creates an [OpenRouteServiceRepository].
  ///
  /// When [apiKey] is blank, all calls immediately return a
  /// [BackendUnavailableFailure] without making network requests.
  OpenRouteServiceRepository({
    required String apiKey,
    this.httpExecutor,
    this.timeout = const Duration(seconds: 15),
  }) : _apiKey = apiKey.trim();

  static const String _host = 'api.heigit.org';
  static const String _autocompletePath = '/pelias/v1/autocomplete';
  static const String _directionsPath =
      '/openrouteservice/v2/directions/driving-car/geojson';

  final String _apiKey;

  /// Request timeout applied to OpenRouteService HTTP calls.
  final Duration timeout;

  /// Optional injected HTTP executor for testing.
  final RouteHttpExecutor? httpExecutor;

  /// Whether a non-empty API key is configured.
  bool get isConfigured => _apiKey.isNotEmpty;

  @override
  Future<PlaceSearchResult> searchPlaces(
    String query, {
    LatLngPoint? focusPoint,
  }) async {
    if (!isConfigured) {
      return const PlaceSearchFailure(
        BackendUnavailableFailure(
          'OpenRouteService API key is not configured.',
        ),
      );
    }

    final String trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const PlaceSearchSuccess(<PlaceSuggestion>[]);
    }

    final Map<String, String> params = <String, String>{
      'api_key': _apiKey,
      'text': trimmed,
      'size': '5',
      'boundary.country': 'TR',
    };
    if (focusPoint != null &&
        focusPoint.latitude.isFinite &&
        focusPoint.longitude.isFinite) {
      params['focus.point.lat'] = focusPoint.latitude.toStringAsFixed(5);
      params['focus.point.lon'] = focusPoint.longitude.toStringAsFixed(5);
    }

    final Uri uri = Uri.https(_host, _autocompletePath, params);

    try {
      final RouteHttpResponse response = await _execute(
        method: 'GET',
        uri: uri,
        headers: const <String, String>{'Accept': 'application/json'},
      );

      final Failure? statusFailure = _mapStatusFailure(response.statusCode);
      if (statusFailure != null) {
        return PlaceSearchFailure(statusFailure);
      }

      final List<PlaceSuggestion> suggestions = _parseSuggestions(
        response.body,
      );
      return PlaceSearchSuccess(suggestions);
    } on FormatException catch (e) {
      return PlaceSearchFailure(
        UnexpectedFailure('Malformed geocoding response.', cause: e),
      );
    } catch (e) {
      return PlaceSearchFailure(_mapException(e));
    }
  }

  @override
  Future<DrivingRouteResult> fetchDrivingRoute({
    required LatLngPoint origin,
    required LatLngPoint destination,
  }) async {
    if (!isConfigured) {
      return const DrivingRouteFailure(
        BackendUnavailableFailure(
          'OpenRouteService API key is not configured.',
        ),
      );
    }

    final Uri uri = Uri.https(_host, _directionsPath);
    final String requestBody = jsonEncode(<String, Object>{
      'coordinates': <List<double>>[
        <double>[origin.longitude, origin.latitude],
        <double>[destination.longitude, destination.latitude],
      ],
    });

    try {
      final RouteHttpResponse response = await _execute(
        method: 'POST',
        uri: uri,
        headers: <String, String>{
          'Authorization': _apiKey,
          'Content-Type': 'application/json; charset=utf-8',
          'Accept': 'application/geo+json, application/json',
        },
        body: requestBody,
      );

      final Failure? statusFailure = _mapStatusFailure(response.statusCode);
      if (statusFailure != null) {
        return DrivingRouteFailure(statusFailure);
      }

      final RoutePath? route = _parseRoutePath(response.body);
      if (route == null) {
        return const DrivingRouteFailure(
          UnexpectedFailure('No driving route returned by OpenRouteService.'),
        );
      }
      return DrivingRouteSuccess(route);
    } on FormatException catch (e) {
      return DrivingRouteFailure(
        UnexpectedFailure('Malformed directions response.', cause: e),
      );
    } catch (e) {
      return DrivingRouteFailure(_mapException(e));
    }
  }

  Future<RouteHttpResponse> _execute({
    required String method,
    required Uri uri,
    Map<String, String> headers = const <String, String>{},
    String? body,
  }) {
    final RouteHttpExecutor? custom = httpExecutor;
    if (custom != null) {
      return custom(method: method, uri: uri, headers: headers, body: body);
    }
    return _defaultExecute(
      method: method,
      uri: uri,
      headers: headers,
      body: body,
    );
  }

  Future<RouteHttpResponse> _defaultExecute({
    required String method,
    required Uri uri,
    Map<String, String> headers = const <String, String>{},
    String? body,
  }) async {
    final HttpClient client = HttpClient()..connectionTimeout = timeout;
    try {
      final HttpClientRequest request = await client
          .openUrl(method, uri)
          .timeout(timeout);
      for (final MapEntry<String, String> entry in headers.entries) {
        request.headers.set(entry.key, entry.value);
      }
      if (body != null) {
        request.add(utf8.encode(body));
      }
      final HttpClientResponse response = await request.close().timeout(
        timeout,
      );
      final String responseBody = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      return RouteHttpResponse(
        statusCode: response.statusCode,
        body: responseBody,
      );
    } finally {
      client.close(force: true);
    }
  }

  static Failure? _mapStatusFailure(int statusCode) {
    if (statusCode >= 200 && statusCode < 300) {
      return null;
    }
    if (statusCode == HttpStatus.unauthorized ||
        statusCode == HttpStatus.forbidden) {
      return BackendUnavailableFailure(
        'OpenRouteService API key was rejected (HTTP $statusCode).',
      );
    }
    if (statusCode == HttpStatus.tooManyRequests) {
      return const ServerRejectionFailure(
        'OpenRouteService free-tier rate limit reached.',
        code: '429',
      );
    }
    if (statusCode >= 500) {
      return NetworkFailure(
        'OpenRouteService temporarily unavailable (HTTP $statusCode).',
      );
    }
    return UnexpectedFailure(
      'OpenRouteService request failed (HTTP $statusCode).',
    );
  }

  static Failure _mapException(Object error) {
    if (error is SocketException ||
        error is TimeoutException ||
        error is HttpException ||
        error is HandshakeException) {
      return NetworkFailure(
        'Network error while contacting OpenRouteService.',
        cause: error,
      );
    }
    return UnexpectedFailure(
      'Unexpected error while contacting OpenRouteService.',
      cause: error,
    );
  }

  static List<PlaceSuggestion> _parseSuggestions(String responseBody) {
    final Object? decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Expected JSON object for geocoding result.');
    }
    final Object? featuresRaw = decoded['features'];
    if (featuresRaw is! List<Object?>) {
      return const <PlaceSuggestion>[];
    }

    final List<PlaceSuggestion> suggestions = <PlaceSuggestion>[];
    for (final Object? item in featuresRaw) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      final Object? geometry = item['geometry'];
      final Object? properties = item['properties'];
      if (geometry is! Map<String, Object?> ||
          properties is! Map<String, Object?>) {
        continue;
      }
      final Object? coords = geometry['coordinates'];
      if (coords is! List<Object?> || coords.length < 2) {
        continue;
      }
      final double? lng = _asFiniteDouble(coords[0]);
      final double? lat = _asFiniteDouble(coords[1]);
      if (lng == null || lat == null) {
        continue;
      }
      final String? label =
          _nonEmptyString(properties['label']) ??
          _nonEmptyString(properties['name']);
      if (label == null) {
        continue;
      }
      suggestions.add(
        PlaceSuggestion(
          label: label,
          position: LatLngPoint(latitude: lat, longitude: lng),
        ),
      );
    }
    return suggestions;
  }

  static RoutePath? _parseRoutePath(String responseBody) {
    final Object? decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Expected JSON object for directions.');
    }
    final Object? featuresRaw = decoded['features'];
    if (featuresRaw is! List<Object?> || featuresRaw.isEmpty) {
      return null;
    }
    final Object? first = featuresRaw.first;
    if (first is! Map<String, Object?>) {
      return null;
    }

    final Object? geometry = first['geometry'];
    final Object? properties = first['properties'];
    if (geometry is! Map<String, Object?> ||
        properties is! Map<String, Object?>) {
      return null;
    }

    final Object? coordsRaw = geometry['coordinates'];
    if (coordsRaw is! List<Object?> || coordsRaw.isEmpty) {
      return null;
    }

    final List<LatLngPoint> points = <LatLngPoint>[];
    for (final Object? coord in coordsRaw) {
      if (coord is! List<Object?> || coord.length < 2) {
        continue;
      }
      final double? lng = _asFiniteDouble(coord[0]);
      final double? lat = _asFiniteDouble(coord[1]);
      if (lng == null || lat == null) {
        continue;
      }
      points.add(LatLngPoint(latitude: lat, longitude: lng));
    }
    if (points.isEmpty) {
      return null;
    }

    final Object? summaryRaw = properties['summary'];
    if (summaryRaw is! Map<String, Object?>) {
      return null;
    }
    final double? distanceMeters = _asFiniteDouble(summaryRaw['distance']);
    final double? durationSeconds = _asFiniteDouble(summaryRaw['duration']);
    if (distanceMeters == null || durationSeconds == null) {
      return null;
    }

    return RoutePath(
      points: points,
      distanceKm: distanceMeters / 1000.0,
      durationMinutes: durationSeconds / 60.0,
    );
  }

  static double? _asFiniteDouble(Object? raw) {
    if (raw is num) {
      final double value = raw.toDouble();
      return value.isFinite ? value : null;
    }
    return null;
  }

  static String? _nonEmptyString(Object? raw) {
    if (raw is String) {
      final String trimmed = raw.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return null;
  }
}
