import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/route/data/open_route_service_repository.dart';
import 'package:yolgoz/features/route/domain/place_suggestion.dart';
import 'package:yolgoz/features/route/domain/route_repository.dart';

void main() {
  group('OpenRouteServiceRepository configuration', () {
    test('returns BackendUnavailableFailure when API key is blank', () async {
      int httpCalls = 0;
      final OpenRouteServiceRepository repo = OpenRouteServiceRepository(
        apiKey: '   ',
        httpExecutor:
            ({
              required String method,
              required Uri uri,
              Map<String, String> headers = const <String, String>{},
              String? body,
            }) async {
              httpCalls += 1;
              return const RouteHttpResponse(statusCode: 200, body: '{}');
            },
      );

      expect(repo.isConfigured, isFalse);

      final PlaceSearchResult search = await repo.searchPlaces('Kadıköy');
      expect(search, isA<PlaceSearchFailure>());
      expect(search.failureOrNull, isA<BackendUnavailableFailure>());

      final DrivingRouteResult route = await repo.fetchDrivingRoute(
        origin: const LatLngPoint(latitude: 41.0, longitude: 29.0),
        destination: const LatLngPoint(latitude: 41.02, longitude: 29.02),
      );
      expect(route, isA<DrivingRouteFailure>());
      expect(route.failureOrNull, isA<BackendUnavailableFailure>());
      expect(httpCalls, 0);
    });
  });

  group('OpenRouteServiceRepository.searchPlaces', () {
    test('returns empty list for blank query without network call', () async {
      int httpCalls = 0;
      final OpenRouteServiceRepository repo = OpenRouteServiceRepository(
        apiKey: 'test-ors-key',
        httpExecutor:
            ({
              required String method,
              required Uri uri,
              Map<String, String> headers = const <String, String>{},
              String? body,
            }) async {
              httpCalls += 1;
              return const RouteHttpResponse(statusCode: 200, body: '{}');
            },
      );

      final PlaceSearchResult result = await repo.searchPlaces('   ');
      expect(result.isSuccess, isTrue);
      expect(result.suggestionsOrNull, isEmpty);
      expect(httpCalls, 0);
    });

    test(
      'parses GeoJSON autocomplete features and passes focus point',
      () async {
        Uri? capturedUri;
        String? capturedMethod;

        final OpenRouteServiceRepository repo = OpenRouteServiceRepository(
          apiKey: 'test-ors-key',
          httpExecutor:
              ({
                required String method,
                required Uri uri,
                Map<String, String> headers = const <String, String>{},
                String? body,
              }) async {
                capturedMethod = method;
                capturedUri = uri;
                return RouteHttpResponse(
                  statusCode: 200,
                  body: jsonEncode(<String, Object>{
                    'features': <Object>[
                      <String, Object>{
                        'geometry': <String, Object>{
                          'type': 'Point',
                          'coordinates': <double>[29.0291, 40.9901],
                        },
                        'properties': <String, Object>{
                          'label': 'Kadıköy, İstanbul, Türkiye',
                        },
                      },
                      <String, Object>{
                        'geometry': <String, Object>{
                          'type': 'Point',
                          'coordinates': <double>[28.9850, 41.0369],
                        },
                        'properties': <String, Object>{
                          'name': 'Taksim Meydanı',
                        },
                      },
                      // Malformed entry should be skipped cleanly.
                      <String, Object>{'properties': <String, Object>{}},
                    ],
                  }),
                );
              },
        );

        final PlaceSearchResult result = await repo.searchPlaces(
          'Kadıköy',
          focusPoint: const LatLngPoint(latitude: 41.0082, longitude: 28.9784),
        );

        expect(capturedMethod, 'GET');
        expect(capturedUri?.host, 'api.heigit.org');
        expect(capturedUri?.path, '/pelias/v1/autocomplete');
        expect(capturedUri?.queryParameters['text'], 'Kadıköy');
        expect(capturedUri?.queryParameters['boundary.country'], 'TR');
        expect(capturedUri?.queryParameters['focus.point.lat'], '41.00820');
        expect(capturedUri?.queryParameters['focus.point.lon'], '28.97840');

        expect(result.isSuccess, isTrue);
        final List<PlaceSuggestion> suggestions = result.suggestionsOrNull!;
        expect(suggestions, hasLength(2));
        expect(suggestions[0].label, 'Kadıköy, İstanbul, Türkiye');
        expect(
          suggestions[0].position,
          const LatLngPoint(latitude: 40.9901, longitude: 29.0291),
        );
        expect(suggestions[1].label, 'Taksim Meydanı');
      },
    );
  });

  group('OpenRouteServiceRepository.fetchDrivingRoute', () {
    test(
      'sends POST driving-car GeoJSON request and parses route metrics',
      () async {
        String? capturedMethod;
        Uri? capturedUri;
        Map<String, String>? capturedHeaders;
        String? capturedBody;

        final OpenRouteServiceRepository repo = OpenRouteServiceRepository(
          apiKey: 'secret-key',
          httpExecutor:
              ({
                required String method,
                required Uri uri,
                Map<String, String> headers = const <String, String>{},
                String? body,
              }) async {
                capturedMethod = method;
                capturedUri = uri;
                capturedHeaders = headers;
                capturedBody = body;
                return RouteHttpResponse(
                  statusCode: 200,
                  body: jsonEncode(<String, Object>{
                    'type': 'FeatureCollection',
                    'features': <Object>[
                      <String, Object>{
                        'type': 'Feature',
                        'geometry': <String, Object>{
                          'type': 'LineString',
                          'coordinates': <List<double>>[
                            <double>[28.9784, 41.0082],
                            <double>[29.0000, 41.0000],
                            <double>[29.0291, 40.9901],
                          ],
                        },
                        'properties': <String, Object>{
                          'summary': <String, Object>{
                            'distance': 6450.0,
                            'duration': 780.0,
                          },
                        },
                      },
                    ],
                  }),
                );
              },
        );

        final DrivingRouteResult result = await repo.fetchDrivingRoute(
          origin: const LatLngPoint(latitude: 41.0082, longitude: 28.9784),
          destination: const LatLngPoint(latitude: 40.9901, longitude: 29.0291),
        );

        expect(capturedMethod, 'POST');
        expect(capturedUri?.host, 'api.heigit.org');
        expect(
          capturedUri?.path,
          '/openrouteservice/v2/directions/driving-car/geojson',
        );
        expect(capturedHeaders?['Authorization'], 'secret-key');
        expect(jsonDecode(capturedBody!), <String, Object>{
          'coordinates': <List<double>>[
            <double>[28.9784, 41.0082],
            <double>[29.0291, 40.9901],
          ],
        });

        expect(result.isSuccess, isTrue);
        final route = result.routeOrNull!;
        expect(route.points, hasLength(3));
        expect(
          route.points.first,
          const LatLngPoint(latitude: 41.0082, longitude: 28.9784),
        );
        expect(
          route.points.last,
          const LatLngPoint(latitude: 40.9901, longitude: 29.0291),
        );
        expect(route.distanceKm, closeTo(6.45, 0.001));
        expect(route.durationMinutes, closeTo(13.0, 0.001));
      },
    );
  });

  group('OpenRouteServiceRepository error mapping', () {
    test('maps HTTP 401/403, 429, 503, SocketException, TimeoutException, and invalid JSON', () async {
      OpenRouteServiceRepository repoWithStatus(
        int code, [
        String body = '{}',
      ]) {
        return OpenRouteServiceRepository(
          apiKey: 'k',
          httpExecutor: ({
            required String method,
            required Uri uri,
            Map<String, String> headers = const <String, String>{},
            String? body,
          }) async => RouteHttpResponse(statusCode: code, body: body ?? '{}'),
        );
      }

      const LatLngPoint a = LatLngPoint(latitude: 41.0, longitude: 29.0);
      const LatLngPoint b = LatLngPoint(latitude: 41.01, longitude: 29.01);

      expect(
        (await repoWithStatus(403).searchPlaces('x')).failureOrNull,
        isA<BackendUnavailableFailure>(),
      );
      final Failure? rateLimit = (await repoWithStatus(
        429,
      ).fetchDrivingRoute(origin: a, destination: b)).failureOrNull;
      expect(rateLimit, isA<ServerRejectionFailure>());
      expect((rateLimit! as ServerRejectionFailure).code, '429');

      expect(
        (await repoWithStatus(
          503,
        ).fetchDrivingRoute(origin: a, destination: b)).failureOrNull,
        isA<NetworkFailure>(),
      );

      final OpenRouteServiceRepository malformedRepo =
          OpenRouteServiceRepository(
            apiKey: 'k',
            httpExecutor:
                ({
                  required String method,
                  required Uri uri,
                  Map<String, String> headers = const <String, String>{},
                  String? body,
                }) async =>
                    const RouteHttpResponse(statusCode: 200, body: 'not-json'),
          );
      expect(
        (await malformedRepo.searchPlaces('x')).failureOrNull,
        isA<UnexpectedFailure>(),
      );

      final OpenRouteServiceRepository socketRepo = OpenRouteServiceRepository(
        apiKey: 'k',
        httpExecutor: ({
          required String method,
          required Uri uri,
          Map<String, String> headers = const <String, String>{},
          String? body,
        }) async => throw const SocketException('No route to host'),
      );
      expect(
        (await socketRepo.fetchDrivingRoute(
          origin: a,
          destination: b,
        )).failureOrNull,
        isA<NetworkFailure>(),
      );

      final OpenRouteServiceRepository timeoutRepo = OpenRouteServiceRepository(
        apiKey: 'k',
        httpExecutor: ({
          required String method,
          required Uri uri,
          Map<String, String> headers = const <String, String>{},
          String? body,
        }) async => throw TimeoutException('timed out'),
      );
      expect(
        (await timeoutRepo.searchPlaces('x')).failureOrNull,
        isA<NetworkFailure>(),
      );
    });
  });
}
