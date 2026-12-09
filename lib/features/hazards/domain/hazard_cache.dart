import 'dart:collection';
import 'dart:math' as math;

import 'package:yolgoz/features/hazards/domain/geo_bounds.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Spatial bucket key (~500 m grid cell) for caching nearby hazard queries.
final class HazardCacheKey {
  /// Creates a [HazardCacheKey] from discrete grid bucket indices.
  const HazardCacheKey({required this.latBucket, required this.lngBucket});

  /// Rounds [center] into an approximate 500 m spatial cell.
  factory HazardCacheKey.fromCenter(LatLngPoint center) {
    final int latBucket = (center.latitude / _latStepDegrees).round();
    final double bucketCenterLat = latBucket * _latStepDegrees;
    final double cosLat = math
        .cos(bucketCenterLat * math.pi / 180.0)
        .abs()
        .clamp(0.1, 1.0);
    final double lngStepDegrees = _latStepDegrees / cosLat;
    final int lngBucket = (center.longitude / lngStepDegrees).round();
    return HazardCacheKey(latBucket: latBucket, lngBucket: lngBucket);
  }

  static const double _metersPerLatDegree = 111320.0;
  static const double _latStepDegrees =
      HazardQueryConstants.cacheGridMeters / _metersPerLatDegree;

  /// Discrete latitude bucket index.
  final int latBucket;

  /// Discrete longitude bucket index.
  final int lngBucket;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HazardCacheKey &&
          runtimeType == other.runtimeType &&
          latBucket == other.latBucket &&
          lngBucket == other.lngBucket;

  @override
  int get hashCode => Object.hash(latBucket, lngBucket);

  @override
  String toString() => 'HazardCacheKey(redacted)';
}

final class _CachedHazardsEntry {
  const _CachedHazardsEntry({
    required this.hazards,
    required this.radiusM,
    required this.fetchedAt,
  });

  final List<Hazard> hazards;
  final double radiusM;
  final DateTime fetchedAt;
}

/// Bounded in-memory LRU+TTL cache for nearby hazards keyed by ~500 m center.
final class HazardMemoryCache {
  /// Creates a [HazardMemoryCache].
  HazardMemoryCache({
    this.ttl = HazardQueryConstants.cacheTtl,
    this.maxEntries = 64,
    this.radiusToleranceFactor = 1.15,
  });

  /// Maximum age before a cached result expires.
  final Duration ttl;

  /// Maximum number of spatial cells retained in memory.
  final int maxEntries;

  /// Small tolerance factor so minor center-shift radius jitter hits cache.
  final double radiusToleranceFactor;

  final LinkedHashMap<HazardCacheKey, _CachedHazardsEntry> _entries =
      LinkedHashMap<HazardCacheKey, _CachedHazardsEntry>();

  /// Number of entries currently stored in the cache.
  int get length => _entries.length;

  /// Returns cached hazards if fresh and covering [radiusM], otherwise `null`.
  List<Hazard>? get({
    required LatLngPoint center,
    required double radiusM,
    required DateTime now,
  }) {
    final HazardCacheKey key = HazardCacheKey.fromCenter(center);
    final _CachedHazardsEntry? entry = _entries[key];
    if (entry == null) {
      return null;
    }

    final Duration age = now.difference(entry.fetchedAt);
    if (age.isNegative || age >= ttl) {
      _entries.remove(key);
      return null;
    }

    if (radiusM > entry.radiusM * radiusToleranceFactor) {
      return null;
    }

    // Refresh LRU order.
    _entries.remove(key);
    _entries[key] = entry;
    return entry.hazards;
  }

  /// Stores [hazards] for [center] and [radiusM] fetched at [now].
  void put({
    required LatLngPoint center,
    required double radiusM,
    required List<Hazard> hazards,
    required DateTime now,
  }) {
    if (maxEntries <= 0) {
      return;
    }
    final HazardCacheKey key = HazardCacheKey.fromCenter(center);
    _entries.remove(key);
    _entries[key] = _CachedHazardsEntry(
      hazards: List<Hazard>.unmodifiable(hazards),
      radiusM: radiusM,
      fetchedAt: now,
    );
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  /// Removes all cached entries.
  void clear() {
    _entries.clear();
  }
}
