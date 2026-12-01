import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/location_record.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/services/connectivity_service.dart';
import '../../data/services/location_provider.dart';
import 'tracking_state.dart';

class TrackingCubit extends Cubit<TrackingState> {
  TrackingCubit({
    required LocationRepository repository,
    required LocationProvider locationProvider,
    required ConnectivityService connectivityService,
    Duration trackingInterval = AppConstants.defaultTrackingInterval,
  })  : _repository = repository,
        _locationProvider = locationProvider,
        _connectivityService = connectivityService,
        _trackingInterval = trackingInterval,
        super(const TrackingState());

  final LocationRepository _repository;
  final LocationProvider _locationProvider;
  final ConnectivityService _connectivityService;
  final Duration _trackingInterval;

  StreamSubscription<List<LocationRecord>>? _recordsSub;
  StreamSubscription<bool>? _syncingSub;
  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<LocationSample>? _locationSub;

  Future<void> initialize() async {
    _recordsSub = _repository.recordsStream.listen((records) {
      if (isClosed) return;
      emit(
        state.copyWith(
          records: records,
          serverStoredCount: _repository.serverStoredCount,
        ),
      );
    });

    _syncingSub = _repository.syncingStream.listen((isSyncing) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isSyncing: isSyncing,
          serverStoredCount: _repository.serverStoredCount,
        ),
      );
    });

    _connectivitySub = _connectivityService.onConnectivityChanged.listen(
      (online) {
        if (isClosed) return;
        emit(
          state.copyWith(
            isOnline: online,
            statusMessage: online
                ? 'Back online. Syncing pending records...'
                : 'No internet connection. Locations will be saved locally.',
          ),
        );
      },
    );

    _locationSub = _locationProvider.locationStream.listen((sample) {
      unawaited(_repository.recordLocationSample(sample));
    });

    final initialRecords = await _repository.initialize();

    if (isClosed) return;
    emit(
      state.copyWith(
        isInitialized: true,
        isOnline: _connectivityService.isOnline,
        records: initialRecords,
        serverStoredCount: _repository.serverStoredCount,
        statusMessage: initialRecords.isEmpty
            ? 'Ready to start location tracking'
            : 'Loaded ${initialRecords.length} saved location(s) from local storage',
      ),
    );
  }

  void startTracking() {
    if (state.isTracking) return;
    _locationProvider.startTracking(interval: _trackingInterval);
    emit(
      state.copyWith(
        isTracking: true,
        statusMessage: state.isOnline
            ? 'GPS tracking active. Syncing to server.'
            : 'GPS tracking active. Saving locally while offline.',
      ),
    );
  }

  void stopTracking() {
    if (!state.isTracking) return;
    _locationProvider.stopTracking();
    emit(
      state.copyWith(
        isTracking: false,
        statusMessage: 'GPS tracking paused',
      ),
    );
  }

  void toggleTracking() {
    if (state.isTracking) {
      stopTracking();
    } else {
      startTracking();
    }
  }

  Future<void> triggerManualSync() async {
    if (!state.isOnline) {
      emit(
        state.copyWith(
          statusMessage: 'Device is offline. Records remain queued locally.',
        ),
      );
      return;
    }

    final result = await _repository.syncPendingRecords(
      includeExhaustedRetries: true,
    );
    if (isClosed) return;

    if (result.skippedOffline) {
      emit(
        state.copyWith(
          statusMessage: 'Device is offline. Sync skipped.',
        ),
      );
      return;
    }

    if (result.failedCount > 0) {
      emit(
        state.copyWith(
          serverStoredCount: _repository.serverStoredCount,
          statusMessage:
              'Sync finished with ${result.failedCount} failed record(s). Auto-retry scheduled.',
        ),
      );
    } else if (result.uploadedCount > 0 || result.duplicateCount > 0) {
      emit(
        state.copyWith(
          serverStoredCount: _repository.serverStoredCount,
          statusMessage: 'Synced ${result.uploadedCount} record(s) to server.',
        ),
      );
    } else {
      emit(
        state.copyWith(
          serverStoredCount: _repository.serverStoredCount,
          statusMessage: 'All location records are already synced.',
        ),
      );
    }
  }

  void selectFilter(RecordFilter filter) {
    emit(state.copyWith(selectedFilter: filter));
  }

  Future<void> clearSyncedRecords() async {
    final removed = await _repository.clearSyncedRecords();
    if (isClosed) return;
    emit(
      state.copyWith(
        statusMessage: removed > 0
            ? 'Cleared $removed synced record(s) from local history'
            : 'No synced records to clear',
      ),
    );
  }

  Future<void> clearAllRecords() async {
    await _repository.clearAllRecords();
    if (isClosed) return;
    emit(
      state.copyWith(
        statusMessage: 'Cleared all local location records',
      ),
    );
  }

  @override
  Future<void> close() async {
    await _locationSub?.cancel();
    await _recordsSub?.cancel();
    await _syncingSub?.cancel();
    await _connectivitySub?.cancel();
    await _locationProvider.dispose();
    await _repository.dispose();
    return super.close();
  }
}
