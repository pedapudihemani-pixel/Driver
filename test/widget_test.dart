import 'package:driver/data/local/location_local_data_source.dart';
import 'package:driver/data/models/location_record.dart';
import 'package:driver/data/remote/location_remote_data_source.dart';
import 'package:driver/data/repositories/location_repository.dart';
import 'package:driver/data/services/location_provider.dart';
import 'package:driver/main.dart';
import 'package:driver/presentation/cubit/tracking_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'location_sync_repository_test.dart';

class InMemoryLocationDataSource implements LocationLocalDataSource {
  final Map<String, LocationRecord> _store = {};

  @override
  Future<void> init() async {}

  @override
  Future<void> insertLocation(LocationRecord record) async {
    _store.putIfAbsent(record.id, () => record);
  }

  @override
  Future<List<LocationRecord>> getAllLocations({int? limit}) async {
    final list = _store.values.toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    if (limit != null && list.length > limit) {
      return list.sublist(0, limit);
    }
    return list;
  }

  @override
  Future<List<LocationRecord>> getPendingOrFailedLocations({
    required int maxRetries,
    bool includeExhaustedRetries = false,
  }) async {
    final list = _store.values.where((r) {
      if (r.syncStatus == SyncStatus.pending) return true;
      if (r.syncStatus == SyncStatus.failed) {
        return includeExhaustedRetries || r.retryCount < maxRetries;
      }
      return false;
    }).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return list;
  }

  @override
  Future<void> updateSyncStatus({
    required String id,
    required SyncStatus status,
    int? retryCount,
    String? lastError,
    bool clearError = false,
    DateTime? syncedAt,
    DateTime? lastAttemptAt,
  }) async {
    final existing = _store[id];
    if (existing == null) return;
    _store[id] = existing.copyWith(
      syncStatus: status,
      retryCount: retryCount,
      lastError: lastError,
      clearError: clearError,
      syncedAt: syncedAt,
      lastAttemptAt: lastAttemptAt,
    );
  }

  @override
  Future<int> deleteSyncedLocations() async {
    final before = _store.length;
    _store.removeWhere((_, r) => r.syncStatus == SyncStatus.synced);
    return before - _store.length;
  }

  @override
  Future<void> clearAll() async {
    _store.clear();
  }

  @override
  Future<void> close() async {}
}

void main() {
  testWidgets('dashboard renders and toggles GPS tracking', (
    WidgetTester tester,
  ) async {
    final connectivity = FakeConnectivityService(initialOnline: true);
    final remote = MockLocationApiService(simulatedLatency: Duration.zero);
    final local = InMemoryLocationDataSource();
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
      trackingInterval: const Duration(seconds: 5),
    );
    addTearDown(() async {
      await cubit.close();
      await connectivity.dispose();
    });
    await cubit.initialize();

    await tester.pumpWidget(
      RoutePulseApp(cubitOverride: cubit, showSplash: false),
    );
    await tester.pump();

    expect(find.text('RoutePulse'), findsOneWidget);
    expect(find.text('Start Tracking'), findsOneWidget);
    expect(find.text('GPS Tracking Standby'), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggle_tracking_button')));
    await tester.pump();

    expect(find.text('Stop Tracking'), findsOneWidget);
    expect(find.text('GPS Tracking Active'), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggle_tracking_button')));
    await tester.pump();

    expect(find.text('Start Tracking'), findsOneWidget);
  });
}
