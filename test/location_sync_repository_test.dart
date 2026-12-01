import 'dart:async';
import 'dart:io';

import 'package:driver/data/local/location_local_data_source.dart';
import 'package:driver/data/models/location_record.dart';
import 'package:driver/data/remote/location_remote_data_source.dart';
import 'package:driver/data/repositories/location_repository.dart';
import 'package:driver/data/services/connectivity_service.dart';
import 'package:driver/data/services/location_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({bool initialOnline = true})
      : _online = initialOnline;

  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _online;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  @override
  bool get isOnline => _online;

  @override
  Future<void> initialize() async {}

  void setOnline(bool online) {
    _online = online;
    _controller.add(isOnline);
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  LocationSample buildSample(int offsetSeconds) => LocationSample(
        latitude: 12.9716 + offsetSeconds * 0.0005,
        longitude: 77.5946 + offsetSeconds * 0.0005,
        speedKmh: 34.5,
        heading: 82.0,
        accuracyMeters: 4.2,
        timestamp: DateTime.utc(2026, 11, 27, 10, 0, offsetSeconds),
      );

  group('LocationRepository offline persistence, sync, retry & deduplication', () {
    test(
      'persists offline location records to SQLite across simulated app restart',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('routepulse_db_');
        final dbPath = p.join(tempDir.path, 'restart_test.db');

        try {
          // Session 1: device is offline, save two GPS fixes
          final connectivity1 = FakeConnectivityService(initialOnline: false);
          final remote1 = MockLocationApiService(
            simulatedLatency: Duration.zero,
          );
          final local1 = SqliteLocationDataSource(
            dbPath: dbPath,
            databaseFactoryOverride: databaseFactoryFfi,
          );
          final repo1 = LocationRepository(
            localDataSource: local1,
            remoteDataSource: remote1,
            connectivityService: connectivity1,
          );

          await repo1.initialize();
          final rec1 = await repo1.recordLocationSample(buildSample(1));
          final rec2 = await repo1.recordLocationSample(buildSample(2));

          expect(remote1.serverStoredCount, 0);
          await repo1.dispose();
          await connectivity1.dispose();

          // Session 2: fresh repository & SQLite connection simulating app restart
          final connectivity2 = FakeConnectivityService(initialOnline: false);
          final remote2 = MockLocationApiService(
            simulatedLatency: Duration.zero,
          );
          final local2 = SqliteLocationDataSource(
            dbPath: dbPath,
            databaseFactoryOverride: databaseFactoryFfi,
          );
          final repo2 = LocationRepository(
            localDataSource: local2,
            remoteDataSource: remote2,
            connectivityService: connectivity2,
          );

          final restored = await repo2.initialize();

          expect(restored.length, 2);
          expect(restored.map((r) => r.id), containsAll([rec1.id, rec2.id]));
          expect(
            restored.every((r) => r.syncStatus == SyncStatus.pending),
            isTrue,
          );

          await repo2.dispose();
          await connectivity2.dispose();
        } finally {
          await tempDir.delete(recursive: true);
        }
      },
    );

    test(
      'automatically uploads pending offline records when connectivity returns',
      () async {
        final connectivity = FakeConnectivityService(initialOnline: false);
        final remote = MockLocationApiService(simulatedLatency: Duration.zero);
        final local = SqliteLocationDataSource(
          dbPath: inMemoryDatabasePath,
          databaseFactoryOverride: databaseFactoryFfi,
        );
        final repo = LocationRepository(
          localDataSource: local,
          remoteDataSource: remote,
          connectivityService: connectivity,
        );

        await repo.initialize();

        await repo.recordLocationSample(buildSample(1));
        await repo.recordLocationSample(buildSample(2));

        var all = await repo.getAllRecords();
        expect(all.length, 2);
        expect(all.every((r) => r.syncStatus == SyncStatus.pending), isTrue);
        expect(remote.serverStoredCount, 0);

        // Restore connectivity -> automatic sync triggers
        connectivity.setOnline(true);
        await Future<void>.delayed(const Duration(milliseconds: 80));

        all = await repo.getAllRecords();
        expect(all.every((r) => r.syncStatus == SyncStatus.synced), isTrue);
        expect(remote.serverStoredCount, 2);

        await repo.dispose();
        await connectivity.dispose();
      },
    );

    test(
      'tracks failed uploads with retry count and recovers on subsequent retry',
      () async {
        final connectivity = FakeConnectivityService(initialOnline: true);
        final remote = MockLocationApiService(
          simulatedLatency: Duration.zero,
          initialSimulateFailure: true,
        );
        final local = SqliteLocationDataSource(
          dbPath: inMemoryDatabasePath,
          databaseFactoryOverride: databaseFactoryFfi,
        );
        final repo = LocationRepository(
          localDataSource: local,
          remoteDataSource: remote,
          connectivityService: connectivity,
          baseRetryBackoff: const Duration(hours: 1),
        );

        await repo.initialize();
        final saved = await repo.recordLocationSample(buildSample(1));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        var all = await repo.getAllRecords();
        expect(all.single.id, saved.id);
        expect(all.single.syncStatus, SyncStatus.failed);
        expect(all.single.retryCount, 1);
        expect(all.single.lastError, isNotNull);
        expect(remote.serverStoredCount, 0);

        // Recover mock server and trigger retry
        remote.simulateFailure = false;
        final result = await repo.syncPendingRecords();

        expect(result.uploadedCount, 1);
        expect(result.failedCount, 0);

        all = await repo.getAllRecords();
        expect(all.single.syncStatus, SyncStatus.synced);
        expect(all.single.lastError, isNull);
        expect(remote.hasServerRecord(saved.id), isTrue);

        await repo.dispose();
        await connectivity.dispose();
      },
    );

    test(
      'prevents duplicate records locally and on the server using stable IDs',
      () async {
        final connectivity = FakeConnectivityService(initialOnline: false);
        final remote = MockLocationApiService(simulatedLatency: Duration.zero);
        final local = SqliteLocationDataSource(
          dbPath: inMemoryDatabasePath,
          databaseFactoryOverride: databaseFactoryFfi,
        );
        final repo = LocationRepository(
          localDataSource: local,
          remoteDataSource: remote,
          connectivityService: connectivity,
        );

        await repo.initialize();

        const stableId = 'stable-record-uuid-001';
        final sample = buildSample(10);

        // Local deduplication: inserting the same stable ID twice stores only 1 row
        final first = await repo.recordLocationSample(
          sample,
          stableId: stableId,
        );
        await repo.recordLocationSample(sample, stableId: stableId);

        final localRows = await repo.getAllRecords();
        expect(localRows.length, 1);

        // Server idempotency: uploading the same record twice produces 1 server entry
        final firstUpload = await remote.uploadLocation(first);
        final duplicateRetryUpload = await remote.uploadLocation(first);

        expect(firstUpload.wasDuplicate, isFalse);
        expect(duplicateRetryUpload.wasDuplicate, isTrue);
        expect(remote.serverStoredCount, 1);
        expect(remote.totalRequestsReceived, 2);

        await repo.dispose();
        await connectivity.dispose();
      },
    );
  });
}
