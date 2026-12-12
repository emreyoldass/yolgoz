import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

/// Single-table SQLite queue storing only pending hazard reports awaiting sync.
///
/// No route or location history is retained: rows are deleted once uploaded,
/// removed on undo, permanently rejected by the backend, or purged after 7 days.
final class SqfliteReportQueue {
  /// Creates a [SqfliteReportQueue].
  ///
  /// Tests can supply `databaseFactoryFfi` and `inMemoryDatabasePath` to use an
  /// isolated in-memory database without touching device storage.
  SqfliteReportQueue({
    this._databaseFactory,
    this._databasePath,
    this._databaseName = defaultDatabaseName,
  });

  /// Default SQLite file name on mobile devices.
  static const String defaultDatabaseName = 'yolgoz_report_queue.db';

  /// Single table holding pending reports.
  static const String tableName = 'pending_reports';

  static const int _schemaVersion = 1;
  static const int _deleteChunkSize = 500;

  final DatabaseFactory? _databaseFactory;
  final String? _databasePath;
  final String _databaseName;

  Database? _db;
  Future<Database>? _opening;
  bool _closed = false;

  Future<Database> _ensureOpen() {
    if (_closed) {
      return Future<Database>.error(
        StateError('SqfliteReportQueue has been closed.'),
      );
    }
    final Database? existing = _db;
    if (existing != null && existing.isOpen) {
      return Future<Database>.value(existing);
    }
    final Future<Database>? inFlight = _opening;
    if (inFlight != null) {
      return inFlight;
    }

    final Future<Database> openCall = _openDatabase();
    _opening = openCall;
    return openCall.whenComplete(() {
      if (identical(_opening, openCall)) {
        _opening = null;
      }
    });
  }

  Future<Database> _openDatabase() async {
    final DatabaseFactory factory = _databaseFactory ?? databaseFactory;
    final String path =
        _databasePath ?? p.join(await getDatabasesPath(), _databaseName);
    final bool isInMemory = path == inMemoryDatabasePath;

    final Database db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        singleInstance: !isInMemory,
        onCreate: (Database db, int version) async {
          await db.execute('''
            CREATE TABLE $tableName (
              local_id TEXT PRIMARY KEY,
              type TEXT NOT NULL,
              source TEXT NOT NULL,
              latitude REAL NOT NULL,
              longitude REAL NOT NULL,
              magnitude REAL,
              speed_kmh REAL,
              created_at_us INTEGER NOT NULL
            )
          ''');
          await db.execute(
            'CREATE INDEX idx_${tableName}_created_at '
            'ON $tableName (created_at_us)',
          );
        },
      ),
    );

    if (_closed) {
      await db.close();
      throw StateError('SqfliteReportQueue has been closed.');
    }
    _db = db;
    return db;
  }

  /// Inserts or replaces [report] in the local queue.
  Future<void> enqueue(Report report) async {
    final Database db = await _ensureOpen();
    await db.insert(tableName, <String, Object?>{
      'local_id': report.localId,
      'type': report.type.wireValue,
      'source': report.source.wireValue,
      'latitude': report.latitude,
      'longitude': report.longitude,
      'magnitude': report.magnitude,
      'speed_kmh': report.speedKmh,
      'created_at_us': report.createdAt.toUtc().microsecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Deletes a single queued report by [localId].
  ///
  /// Returns `true` if a row was deleted, or `false` if none matched.
  Future<bool> remove(String localId) async {
    final Database db = await _ensureOpen();
    final int deleted = await db.delete(
      tableName,
      where: 'local_id = ?',
      whereArgs: <Object?>[localId],
    );
    return deleted > 0;
  }

  /// Deletes all queued rows whose `local_id` appears in [localIds].
  Future<int> removeBatch(List<String> localIds) async {
    if (localIds.isEmpty) {
      return 0;
    }
    final Database db = await _ensureOpen();
    int totalDeleted = 0;
    for (int offset = 0; offset < localIds.length; offset += _deleteChunkSize) {
      final int end = (offset + _deleteChunkSize < localIds.length)
          ? offset + _deleteChunkSize
          : localIds.length;
      final List<String> chunk = localIds.sublist(offset, end);
      final String placeholders = List<String>.filled(
        chunk.length,
        '?',
      ).join(',');
      totalDeleted += await db.delete(
        tableName,
        where: 'local_id IN ($placeholders)',
        whereArgs: List<Object?>.from(chunk),
      );
    }
    return totalDeleted;
  }

  /// Returns the number of pending reports in the local queue.
  Future<int> pendingCount() async {
    final Database db = await _ensureOpen();
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $tableName',
    );
    final Object? rawCount = rows.isEmpty ? null : rows.first['cnt'];
    return rawCount is int ? rawCount : 0;
  }

  /// Reads up to [limit] oldest pending reports in FIFO order.
  Future<List<Report>> peekBatch({int limit = 50}) async {
    if (limit <= 0) {
      return const <Report>[];
    }
    final Database db = await _ensureOpen();
    final List<Map<String, Object?>> rows = await db.query(
      tableName,
      columns: const <String>[
        'local_id',
        'type',
        'source',
        'latitude',
        'longitude',
        'magnitude',
        'speed_kmh',
        'created_at_us',
      ],
      orderBy: 'created_at_us ASC',
      limit: limit,
    );

    final List<Report> reports = <Report>[];
    final List<String> corruptIds = <String>[];

    for (final Map<String, Object?> row in rows) {
      final Report? parsed = _mapRow(row);
      if (parsed != null) {
        reports.add(parsed);
      } else {
        final Object? id = row['local_id'];
        if (id is String && id.isNotEmpty) {
          corruptIds.add(id);
        }
      }
    }

    if (corruptIds.isNotEmpty) {
      await removeBatch(corruptIds);
    }

    return reports;
  }

  /// Deletes all pending reports created strictly before [cutoffUtc].
  Future<int> purgeOlderThan(DateTime cutoffUtc) async {
    final Database db = await _ensureOpen();
    final int cutoffUs = cutoffUtc.toUtc().microsecondsSinceEpoch;
    return db.delete(
      tableName,
      where: 'created_at_us < ?',
      whereArgs: <Object?>[cutoffUs],
    );
  }

  /// Deletes all pending reports from the local queue.
  Future<int> clearAll() async {
    final Database db = await _ensureOpen();
    return db.delete(tableName);
  }

  /// Closes the underlying SQLite database if open.
  Future<void> close() async {
    _closed = true;
    final Future<Database>? opening = _opening;
    if (opening != null) {
      try {
        final Database db = await opening;
        if (db.isOpen) {
          await db.close();
        }
      } catch (_) {
        // Ignore initialization errors when shutting down.
      }
    }
    final Database? db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  static Report? _mapRow(Map<String, Object?> row) {
    final Object? localId = row['local_id'];
    final Object? rawType = row['type'];
    final Object? rawSource = row['source'];
    final Object? rawLat = row['latitude'];
    final Object? rawLng = row['longitude'];
    final Object? rawMag = row['magnitude'];
    final Object? rawSpeed = row['speed_kmh'];
    final Object? rawCreatedAtUs = row['created_at_us'];

    if (localId is! String ||
        rawType is! String ||
        rawSource is! String ||
        rawLat is! num ||
        rawLng is! num ||
        rawCreatedAtUs is! int) {
      return null;
    }

    final HazardType? type = HazardType.tryParse(rawType);
    final ReportSource? source = ReportSource.tryParse(rawSource);
    if (type == null || source == null) {
      return null;
    }

    return Report(
      localId: localId,
      type: type,
      source: source,
      latitude: rawLat.toDouble(),
      longitude: rawLng.toDouble(),
      magnitude: rawMag is num ? rawMag.toDouble() : null,
      speedKmh: rawSpeed is num ? rawSpeed.toDouble() : null,
      createdAt: DateTime.fromMicrosecondsSinceEpoch(
        rawCreatedAtUs,
        isUtc: true,
      ),
    );
  }
}
