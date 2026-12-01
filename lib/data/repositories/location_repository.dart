import 'dart:async';
import 'dart:math' as math;

import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../local/location_local_data_source.dart';
import '../models/location_record.dart';
import '../remote/location_remote_data_source.dart';
import '../services/connectivity_service.dart';
import '../services/location_provider.dart';

class SyncBatchResult {
  const SyncBatchResult({
    this.uploadedCount = 0,
    this.duplicateCount = 0,
    this.failedCount = 0,
    this.skippedOffline = false,
  });

  final int uploadedCount;
  final int duplicateCount;
  final int failedCount;
  final bool skippedOffline;
}

class LocationRepository {
  LocationRepository({
    required LocationLocalDataSource localDataSource,
    required LocationRemoteDataSource remoteDataSource,
    required ConnectivityService connectivityService,
    Uuid? uuid,
    String driverId = AppConstants.defaultDriverId,
    int maxRetryAttempts = AppConstants.maxRetryAttempts,
    Duration baseRetryBackoff = AppConstants.baseRetryBackoff,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource,
        _connectivityService = connectivityService,
        _uuid = uuid ?? const Uuid(),
        _driverId = driverId,
        _maxRetryAttempts = maxRetryAttempts,
        _baseRetryBackoff = baseRetryBackoff;

  final LocationLocalDataSource _localDataSource;
  final LocationRemoteDataSource _remoteDataSource;
  final ConnectivityService _connectivityService;
  final Uuid _uuid;
  final String _driverId;
  final int _maxRetryAttempts;
  final Duration _baseRetryBackoff;

  final StreamController<List<LocationRecord>> _recordsController =
      StreamController<List<LocationRecord>>.broadcast();
  final StreamController<bool> _syncingController =
      StreamController<bool>.broadcast();

  StreamSubscription<bool>? _connectivitySub;
  Timer? _retryTimer;
  bool _isSyncing = false;
  bool _syncRequestedWhileBusy = false;
  bool _isDisposed = false;

  Stream<List<LocationRecord>> get recordsStream => _recordsController.stream;
  Stream<bool> get syncingStream => _syncingController.stream;
  bool get isSyncing => _isSyncing;
  bool get isOnline => _connectivityService.isOnline;
  int get serverStoredCount => _remoteDataSource.serverStoredCount;

  Future<List<LocationRecord>> initialize() async {
    await _localDataSource.init();
    await _connectivityService.initialize();

    _connectivitySub = _connectivityService.onConnectivityChanged.listen(
      (online) {
        if (online) {
          _retryTimer?.cancel();
          unawaited(syncPendingRecords());
        }
      },
    );

    final existing = await _emitCurrentRecords();

    if (_connectivityService.isOnline &&
        existing.any(
          (r) =>
              r.syncStatus == SyncStatus.pending ||
              (r.syncStatus == SyncStatus.failed &&
                  r.retryCount < _maxRetryAttempts),
        )) {
      unawaited(syncPendingRecords());
    }

    return existing;
  }

  /// Offline-first persistence: every GPS update is written to SQLite with a
  /// stable UUID before any network upload is attempted.
  Future<LocationRecord> recordLocationSample(
    LocationSample sample, {
    String? stableId,
  }) async {
    final record = LocationRecord(
      id: stableId ?? _uuid.v4(),
      driverId: _driverId,
      latitude: sample.latitude,
      longitude: sample.longitude,
      speedKmh: sample.speedKmh,
      heading: sample.heading,
      accuracyMeters: sample.accuracyMeters,
      recordedAt: sample.timestamp,
      syncStatus: SyncStatus.pending,
    );

    await _localDataSource.insertLocation(record);
    await _emitCurrentRecords();

    if (_connectivityService.isOnline) {
      unawaited(syncPendingRecords());
    }

    return record;
  }

  /// Uploads all pending/failed records in FIFO order.
  ///
  /// Uses a single-flight lock so concurrent triggers cannot upload the same
  /// batch simultaneously, while ensuring newly queued items are still picked up.
  Future<SyncBatchResult> syncPendingRecords({
    bool includeExhaustedRetries = false,
  }) async {
    if (_isDisposed) return const SyncBatchResult();

    if (!_connectivityService.isOnline) {
      return const SyncBatchResult(skippedOffline: true);
    }

    if (_isSyncing) {
      _syncRequestedWhileBusy = true;
      return const SyncBatchResult();
    }

    _isSyncing = true;
    _retryTimer?.cancel();
    _emitSyncing(true);

    int uploaded = 0;
    int duplicates = 0;
    int failed = 0;
    int highestRetryScheduled = 0;

    try {
      final queue = await _localDataSource.getPendingOrFailedLocations(
        maxRetries: _maxRetryAttempts,
        includeExhaustedRetries: includeExhaustedRetries,
      );

      for (final record in queue) {
        if (_isDisposed || !_connectivityService.isOnline) {
          break;
        }

        await _localDataSource.updateSyncStatus(
          id: record.id,
          status: SyncStatus.syncing,
          lastAttemptAt: DateTime.now(),
        );
        await _emitCurrentRecords();

        try {
          final result = await _remoteDataSource.uploadLocation(record);
          await _localDataSource.updateSyncStatus(
            id: record.id,
            status: SyncStatus.synced,
            clearError: true,
            syncedAt: result.serverReceivedAt,
          );
          if (result.wasDuplicate) {
            duplicates++;
          } else {
            uploaded++;
          }
        } catch (error) {
          final nextRetryCount = record.retryCount + 1;
          final errorMessage = error is ApiSyncException
              ? error.message
              : error.toString();

          await _localDataSource.updateSyncStatus(
            id: record.id,
            status: SyncStatus.failed,
            retryCount: nextRetryCount,
            lastError: errorMessage,
            lastAttemptAt: DateTime.now(),
          );
          failed++;
          if (nextRetryCount < _maxRetryAttempts &&
              nextRetryCount > highestRetryScheduled) {
            highestRetryScheduled = nextRetryCount;
          }
        }

        await _emitCurrentRecords();
      }
    } finally {
      _isSyncing = false;
      _emitSyncing(false);
    }

    if (_syncRequestedWhileBusy && !_isDisposed) {
      _syncRequestedWhileBusy = false;
      if (_connectivityService.isOnline) {
        final followUp = await syncPendingRecords(
          includeExhaustedRetries: includeExhaustedRetries,
        );
        return SyncBatchResult(
          uploadedCount: uploaded + followUp.uploadedCount,
          duplicateCount: duplicates + followUp.duplicateCount,
          failedCount: failed + followUp.failedCount,
          skippedOffline: followUp.skippedOffline,
        );
      }
    }

    if (failed > 0 && highestRetryScheduled > 0 && _connectivityService.isOnline) {
      _scheduleRetryBackoff(highestRetryScheduled);
    }

    return SyncBatchResult(
      uploadedCount: uploaded,
      duplicateCount: duplicates,
      failedCount: failed,
    );
  }

  void _scheduleRetryBackoff(int retryAttempt) {
    _retryTimer?.cancel();
    final multiplier = math.pow(2, retryAttempt - 1).toInt();
    final delay = Duration(
      milliseconds: _baseRetryBackoff.inMilliseconds * multiplier,
    );
    _retryTimer = Timer(delay, () {
      if (!_isDisposed && _connectivityService.isOnline) {
        unawaited(syncPendingRecords());
      }
    });
  }

  Future<List<LocationRecord>> getAllRecords() {
    return _localDataSource.getAllLocations();
  }

  Future<int> clearSyncedRecords() async {
    final deleted = await _localDataSource.deleteSyncedLocations();
    await _emitCurrentRecords();
    return deleted;
  }

  Future<void> clearAllRecords() async {
    await _localDataSource.clearAll();
    await _emitCurrentRecords();
  }

  Future<List<LocationRecord>> _emitCurrentRecords() async {
    if (_isDisposed) return const [];
    final records = await _localDataSource.getAllLocations();
    if (!_recordsController.isClosed) {
      _recordsController.add(records);
    }
    return records;
  }

  void _emitSyncing(bool value) {
    if (!_syncingController.isClosed) {
      _syncingController.add(value);
    }
  }

  Future<void> dispose() async {
    _isDisposed = true;
    _retryTimer?.cancel();
    await _connectivitySub?.cancel();
    await _recordsController.close();
    await _syncingController.close();
    await _localDataSource.close();
  }
}
