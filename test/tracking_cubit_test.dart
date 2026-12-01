import 'package:driver/data/local/location_local_data_source.dart';
import 'package:driver/data/models/location_record.dart';
import 'package:driver/data/remote/location_remote_data_source.dart';
import 'package:driver/data/repositories/location_repository.dart';
import 'package:driver/data/services/location_provider.dart';
import 'package:driver/presentation/cubit/tracking_cubit.dart';
import 'package:driver/presentation/cubit/tracking_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'location_sync_repository_test.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test(
    'TrackingCubit starts/stops tracking, queues offline, and syncs on reconnect',
    () async {
      final connectivity = FakeConnectivityService(initialOnline: true);
      final remote = MockLocationApiService(simulatedLatency: Duration.zero);
      final local = SqliteLocationDataSource(
        dbPath: inMemoryDatabasePath,
        databaseFactoryOverride: databaseFactoryFfi,
      );
      final locationProvider = SimulatedLocationProvider();
      final repository = LocationRepository(
        localDataSource: local,
        remoteDataSource: remote,
        connectivityService: connectivity,
      );

      final cubit = TrackingCubit(
        repository: repository,
        locationProvider: locationProvider,
        connectivityService: connectivity,
        trackingInterval: const Duration(milliseconds: 120),
      );

      await cubit.initialize();
      expect(cubit.state.isInitialized, isTrue);
      expect(cubit.state.isTracking, isFalse);

      // Go offline before starting tracking
      connectivity.setOnline(false);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(cubit.state.isOnline, isFalse);

      cubit.startTracking();
      expect(cubit.state.isTracking, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 180));
      cubit.stopTracking();
      expect(cubit.state.isTracking, isFalse);
      expect(cubit.state.pendingCount, greaterThanOrEqualTo(1));
      expect(cubit.state.syncedCount, 0);

      // Filter by pending
      cubit.selectFilter(RecordFilter.pending);
      expect(
        cubit.state.filteredRecords.every(
          (r) => r.syncStatus == SyncStatus.pending,
        ),
        isTrue,
      );

      // Reconnect -> auto sync
      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(cubit.state.isOnline, isTrue);
      expect(cubit.state.pendingCount, 0);
      expect(cubit.state.syncedCount, greaterThanOrEqualTo(1));
      expect(cubit.state.serverStoredCount, cubit.state.syncedCount);

      await cubit.close();
      await connectivity.dispose();
    },
  );
}
