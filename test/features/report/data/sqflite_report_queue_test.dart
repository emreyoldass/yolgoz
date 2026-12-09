import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/data/sqflite_report_queue.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late SqfliteReportQueue queue;

  setUp(() {
    queue = SqfliteReportQueue(
      databaseFactory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await queue.close();
  });

  Report makeReport({
    required String localId,
    required DateTime createdAt,
    HazardType type = HazardType.pothole,
    ReportSource source = ReportSource.manual,
    double? magnitude,
    double? speedKmh,
  }) {
    return Report(
      localId: localId,
      type: type,
      source: source,
      latitude: 41.0082,
      longitude: 28.9784,
      magnitude: magnitude,
      speedKmh: speedKmh,
      createdAt: createdAt,
    );
  }

  test('enqueue, peekBatch FIFO, pendingCount, and field round-trip', () async {
    final DateTime t1 = DateTime.utc(2026, 12, 9, 10, 0, 0, 0, 100);
    final DateTime t2 = DateTime.utc(2026, 12, 9, 10, 0, 1, 0, 200);

    final Report newer = makeReport(
      localId: 'r2',
      createdAt: t2,
      type: HazardType.bump,
      source: ReportSource.sensor,
      magnitude: 2.35,
      speedKmh: 48.0,
    );
    final Report older = makeReport(
      localId: 'r1',
      createdAt: t1,
      type: HazardType.pothole,
      source: ReportSource.manual,
    );

    await queue.enqueue(newer);
    await queue.enqueue(older);

    expect(await queue.pendingCount(), 2);

    final List<Report> first = await queue.peekBatch(limit: 1);
    expect(first, <Report>[older]);

    final List<Report> all = await queue.peekBatch(limit: 50);
    expect(all, <Report>[older, newer]);
  });

  test(
    'remove deletes single pending report for undo and reports existence',
    () async {
      final Report r1 = makeReport(
        localId: 'undo-me',
        createdAt: DateTime.utc(2026, 12, 9, 10, 0),
      );
      final Report r2 = makeReport(
        localId: 'keep-me',
        createdAt: DateTime.utc(2026, 12, 9, 10, 1),
      );

      await queue.enqueue(r1);
      await queue.enqueue(r2);

      expect(await queue.remove('undo-me'), isTrue);
      expect(await queue.remove('undo-me'), isFalse);
      expect(await queue.pendingCount(), 1);
      expect(await queue.peekBatch(), <Report>[r2]);
    },
  );

  test('removeBatch deletes only specified localIds', () async {
    final DateTime base = DateTime.utc(2026, 12, 9, 10, 0);
    await queue.enqueue(makeReport(localId: 'a', createdAt: base));
    await queue.enqueue(
      makeReport(localId: 'b', createdAt: base.add(const Duration(seconds: 1))),
    );
    await queue.enqueue(
      makeReport(localId: 'c', createdAt: base.add(const Duration(seconds: 2))),
    );

    final int deleted = await queue.removeBatch(<String>['a', 'c']);
    expect(deleted, 2);
    expect(await queue.pendingCount(), 1);
    expect((await queue.peekBatch()).single.localId, 'b');
  });

  test(
    'purgeOlderThan deletes stale (> 7 days) rows and preserves recent rows',
    () async {
      final DateTime now = DateTime.utc(2026, 12, 10, 12, 0);
      final DateTime cutoff = now.subtract(const Duration(days: 7));

      final Report stale8Days = makeReport(
        localId: 'stale-8d',
        createdAt: now.subtract(const Duration(days: 8)),
      );
      final Report stale7d1s = makeReport(
        localId: 'stale-7d-1s',
        createdAt: cutoff.subtract(const Duration(seconds: 1)),
      );
      final Report exactBoundary = makeReport(
        localId: 'boundary-7d',
        createdAt: cutoff,
      );
      final Report fresh1Hour = makeReport(
        localId: 'fresh-1h',
        createdAt: now.subtract(const Duration(hours: 1)),
      );

      await queue.enqueue(stale8Days);
      await queue.enqueue(stale7d1s);
      await queue.enqueue(exactBoundary);
      await queue.enqueue(fresh1Hour);

      final int purged = await queue.purgeOlderThan(cutoff);
      expect(purged, 2);
      expect(await queue.pendingCount(), 2);
      expect(
        (await queue.peekBatch()).map((Report r) => r.localId).toList(),
        <String>['boundary-7d', 'fresh-1h'],
      );
    },
  );

  test('uses only a single table with no history table', () async {
    final Directory tempDir = Directory.systemTemp.createTempSync(
      'yolgoz_queue_schema_',
    );
    final String dbPath = p.join(tempDir.path, 'queue.db');
    final SqfliteReportQueue fileQueue = SqfliteReportQueue(
      databaseFactory: databaseFactoryFfi,
      databasePath: dbPath,
    );
    addTearDown(() async {
      await fileQueue.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    await fileQueue.enqueue(
      makeReport(localId: 'r1', createdAt: DateTime.utc(2026, 12, 9)),
    );
    await fileQueue.close();

    final Database db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    addTearDown(db.close);

    final List<Map<String, Object?>> tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    expect(tables.map((Map<String, Object?> row) => row['name']), <String>[
      SqfliteReportQueue.tableName,
    ]);
  });
}
