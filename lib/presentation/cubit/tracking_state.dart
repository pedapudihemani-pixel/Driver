import 'package:equatable/equatable.dart';

import '../../data/models/location_record.dart';

enum RecordFilter {
  all,
  pending,
  synced,
  failed;

  String get label {
    switch (this) {
      case RecordFilter.all:
        return 'All';
      case RecordFilter.pending:
        return 'Pending';
      case RecordFilter.synced:
        return 'Synced';
      case RecordFilter.failed:
        return 'Failed';
    }
  }
}

class TrackingState extends Equatable {
  const TrackingState({
    this.isInitialized = false,
    this.isTracking = false,
    this.isOnline = true,
    this.isSyncing = false,
    this.records = const [],
    this.selectedFilter = RecordFilter.all,
    this.serverStoredCount = 0,
    this.statusMessage,
  });

  final bool isInitialized;
  final bool isTracking;
  final bool isOnline;
  final bool isSyncing;
  final List<LocationRecord> records;
  final RecordFilter selectedFilter;
  final int serverStoredCount;
  final String? statusMessage;

  LocationRecord? get latestRecord => records.isNotEmpty ? records.first : null;

  int get totalCount => records.length;

  int get syncedCount =>
      records.where((r) => r.syncStatus == SyncStatus.synced).length;

  int get pendingCount => records
      .where(
        (r) =>
            r.syncStatus == SyncStatus.pending ||
            r.syncStatus == SyncStatus.syncing,
      )
      .length;

  int get failedCount =>
      records.where((r) => r.syncStatus == SyncStatus.failed).length;

  List<LocationRecord> get filteredRecords {
    switch (selectedFilter) {
      case RecordFilter.all:
        return records;
      case RecordFilter.pending:
        return records
            .where(
              (r) =>
                  r.syncStatus == SyncStatus.pending ||
                  r.syncStatus == SyncStatus.syncing,
            )
            .toList();
      case RecordFilter.synced:
        return records
            .where((r) => r.syncStatus == SyncStatus.synced)
            .toList();
      case RecordFilter.failed:
        return records
            .where((r) => r.syncStatus == SyncStatus.failed)
            .toList();
    }
  }

  TrackingState copyWith({
    bool? isInitialized,
    bool? isTracking,
    bool? isOnline,
    bool? isSyncing,
    List<LocationRecord>? records,
    RecordFilter? selectedFilter,
    int? serverStoredCount,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return TrackingState(
      isInitialized: isInitialized ?? this.isInitialized,
      isTracking: isTracking ?? this.isTracking,
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      records: records ?? this.records,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      serverStoredCount: serverStoredCount ?? this.serverStoredCount,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => [
        isInitialized,
        isTracking,
        isOnline,
        isSyncing,
        records,
        selectedFilter,
        serverStoredCount,
        statusMessage,
      ];
}
