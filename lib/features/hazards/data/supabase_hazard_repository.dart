import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/data/hazard_rpc_client.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// [HazardRepository] implementation backed by Supabase `nearby_hazards` RPC.
final class SupabaseHazardRepository implements HazardRepository {
  /// Creates a [SupabaseHazardRepository] using the injectable [_rpcClient].
  const SupabaseHazardRepository(
    this._rpcClient, {
    this.timeout = const Duration(seconds: 10),
  });

  final HazardRpcClient _rpcClient;

  /// Timeout applied to each RPC request.
  final Duration timeout;

  @override
  Future<HazardsResult> nearby(LatLngPoint center, double radiusM) async {
    if (!_isValidLatitude(center.latitude) ||
        !_isValidLongitude(center.longitude)) {
      return const HazardsFailure(
        ValidationFailure('Invalid center coordinates for nearby hazards.'),
      );
    }
    if (!radiusM.isFinite || radiusM <= 0) {
      return const HazardsFailure(
        ValidationFailure('Search radius must be positive and finite.'),
      );
    }

    try {
      final dynamic response = await _rpcClient
          .rpc(
            'nearby_hazards',
            params: <String, dynamic>{
              'lat': center.latitude,
              'lng': center.longitude,
              'radius_m': radiusM,
            },
          )
          .timeout(timeout);

      if (response is! List<Object?>) {
        return const HazardsFailure(
          UnexpectedFailure(
            'Unexpected RPC response shape for nearby hazards.',
          ),
        );
      }

      final List<Hazard> hazards = <Hazard>[];
      for (final Object? row in response) {
        final Hazard? parsed = _parseRow(row);
        if (parsed != null) {
          hazards.add(parsed);
        }
      }
      return HazardsSuccess(List<Hazard>.unmodifiable(hazards));
    } on PostgrestException catch (error) {
      final String? code = error.code;
      if (code == '401' || code == '403' || code == 'PGRST301') {
        return HazardsFailure(
          AuthFailure('Not authorized to fetch nearby hazards.', cause: error),
        );
      }
      return HazardsFailure(
        NetworkFailure(
          error.message.isNotEmpty
              ? error.message
              : 'Failed to load nearby hazards.',
          cause: error,
        ),
      );
    } on SocketException catch (error) {
      return HazardsFailure(
        NetworkFailure(
          'Network connection failed while loading nearby hazards.',
          cause: error,
        ),
      );
    } on TimeoutException catch (error) {
      return HazardsFailure(
        NetworkFailure('Loading nearby hazards timed out.', cause: error),
      );
    } on AuthRetryableFetchException catch (error) {
      return HazardsFailure(
        NetworkFailure('Unable to reach backend service.', cause: error),
      );
    } on AuthException catch (error) {
      return HazardsFailure(AuthFailure(error.message, cause: error));
    } catch (error) {
      return HazardsFailure(
        UnexpectedFailure(
          'Unexpected error while loading nearby hazards.',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<HazardVoteResult> vote(String hazardId, HazardVerdict verdict) async {
    final String trimmedId = hazardId.trim();
    if (trimmedId.isEmpty) {
      return const HazardVoteFailure(
        ValidationFailure('Hazard ID must not be empty.'),
      );
    }

    try {
      final dynamic response = await _rpcClient
          .rpc(
            'vote_hazard',
            params: <String, dynamic>{
              'p_hazard_id': trimmedId,
              'p_verdict': verdict.wireValue,
            },
          )
          .timeout(timeout);

      if (response == 'fixed') {
        return const HazardVoteSuccess(null);
      }
      final HazardStatus? resultingStatus = _parseHazardStatus(response);
      if (resultingStatus != null) {
        return HazardVoteSuccess(resultingStatus);
      }
      return const HazardVoteFailure(
        UnexpectedFailure('Unexpected RPC response shape for hazard vote.'),
      );
    } on PostgrestException catch (error) {
      final String? code = error.code;
      final String message = error.message;
      if (code == '401' ||
          code == '403' ||
          code == '42501' ||
          code == 'PGRST301' ||
          (code == 'P0001' && message.contains('not_authenticated'))) {
        return HazardVoteFailure(
          AuthFailure('Not authorized to vote on hazards.', cause: error),
        );
      }
      if (code == '22023' ||
          code == '22P02' ||
          code == 'P0002' ||
          message.contains('invalid_verdict') ||
          message.contains('hazard_not_found')) {
        return HazardVoteFailure(
          ValidationFailure(
            message.isNotEmpty ? message : 'Invalid hazard vote request.',
            cause: error,
          ),
        );
      }
      return HazardVoteFailure(
        NetworkFailure(
          message.isNotEmpty ? message : 'Failed to submit hazard vote.',
          cause: error,
        ),
      );
    } on SocketException catch (error) {
      return HazardVoteFailure(
        NetworkFailure(
          'Network connection failed while voting on hazard.',
          cause: error,
        ),
      );
    } on TimeoutException catch (error) {
      return HazardVoteFailure(
        NetworkFailure('Submitting hazard vote timed out.', cause: error),
      );
    } on AuthRetryableFetchException catch (error) {
      return HazardVoteFailure(
        NetworkFailure('Unable to reach backend service.', cause: error),
      );
    } on AuthException catch (error) {
      return HazardVoteFailure(AuthFailure(error.message, cause: error));
    } catch (error) {
      return HazardVoteFailure(
        UnexpectedFailure(
          'Unexpected error while voting on hazard.',
          cause: error,
        ),
      );
    }
  }

  static Hazard? _parseRow(Object? rawRow) {
    if (rawRow is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawId = rawRow['id'];
    if (rawId is! String) {
      return null;
    }
    final String id = rawId.trim();
    if (id.isEmpty) {
      return null;
    }

    final HazardType? type = _parseHazardType(rawRow['type']);
    if (type == null) {
      return null;
    }

    final HazardStatus? status = _parseHazardStatus(rawRow['status']);
    if (status == null) {
      return null;
    }

    final double? lat = _parseFiniteDouble(rawRow['lat']);
    final double? lng = _parseFiniteDouble(rawRow['lng']);
    if (lat == null ||
        lng == null ||
        !_isValidLatitude(lat) ||
        !_isValidLongitude(lng)) {
      return null;
    }

    final double? rawConfidence = _parseFiniteDouble(rawRow['confidence']);
    if (rawConfidence == null) {
      return null;
    }

    final int uniqueDevices = _parsePositiveInt(
      rawRow['unique_devices'],
      fallback: 1,
    );
    final double? maxMagnitude = _parseNonNegativeFiniteDouble(
      rawRow['max_magnitude'],
    );

    return Hazard(
      id: id,
      type: type,
      position: LatLngPoint(latitude: lat, longitude: lng),
      confidence: rawConfidence.clamp(0.0, 1.0),
      status: status,
      uniqueDevices: uniqueDevices,
      maxMagnitude: maxMagnitude,
    );
  }

  static HazardType? _parseHazardType(Object? rawType) {
    return switch (rawType) {
      'pothole' => HazardType.pothole,
      'bump' => HazardType.bump,
      _ => null,
    };
  }

  static HazardStatus? _parseHazardStatus(Object? rawStatus) {
    return switch (rawStatus) {
      'unconfirmed' => HazardStatus.unconfirmed,
      'active' => HazardStatus.active,
      'possibly_fixed' => HazardStatus.possiblyFixed,
      _ => null,
    };
  }

  static int _parsePositiveInt(Object? rawValue, {required int fallback}) {
    if (rawValue is int && rawValue > 0) {
      return rawValue;
    }
    if (rawValue is num && rawValue.isFinite) {
      final int rounded = rawValue.toInt();
      if (rounded > 0) {
        return rounded;
      }
    }
    return fallback;
  }

  static double? _parseFiniteDouble(Object? rawValue) {
    if (rawValue is num && rawValue.isFinite) {
      return rawValue.toDouble();
    }
    return null;
  }

  static double? _parseNonNegativeFiniteDouble(Object? rawValue) {
    final double? parsed = _parseFiniteDouble(rawValue);
    if (parsed != null && parsed >= 0.0) {
      return parsed;
    }
    return null;
  }

  static bool _isValidLatitude(double lat) =>
      lat.isFinite && lat >= -90.0 && lat <= 90.0;

  static bool _isValidLongitude(double lng) =>
      lng.isFinite && lng >= -180.0 && lng <= 180.0;
}
