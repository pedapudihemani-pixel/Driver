import 'package:equatable/equatable.dart';

enum SyncStatus {
  pending,
  syncing,
  synced,
  failed;

  String get label {
    switch (this) {
      case SyncStatus.pending:
        return 'Pending';
      case SyncStatus.syncing:
        return 'Syncing';
      case SyncStatus.synced:
        return 'Synced';
      case SyncStatus.failed:
        return 'Failed';
    }
  }

  static SyncStatus fromString(String value) {
    return SyncStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => SyncStatus.pending,
    );
  }
}

class LocationRecord extends Equatable {
  const LocationRecord({
    required this.id,
    required this.driverId,
    required this.latitude,
    required this.longitude,
    required this.speedKmh,
    required this.heading,
    required this.accuracyMeters,
    required this.recordedAt,
    this.syncStatus = SyncStatus.pending,
    this.retryCount = 0,
    this.lastError,
    this.syncedAt,
    this.lastAttemptAt,
  });

  /// Stable client-generated UUID v4 used as local primary key and API idempotency key.
  final String id;
  final String driverId;
  final double latitude;
  final double longitude;
  final double speedKmh;
  final double heading;
  final double accuracyMeters;
  final DateTime recordedAt;
  final SyncStatus syncStatus;
  final int retryCount;
  final String? lastError;
  final DateTime? syncedAt;
  final DateTime? lastAttemptAt;

  String get shortId => id.length >= 8 ? id.substring(0, 8).toUpperCase() : id;

  LocationRecord copyWith({
    String? id,
    String? driverId,
    double? latitude,
    double? longitude,
    double? speedKmh,
    double? heading,
    double? accuracyMeters,
    DateTime? recordedAt,
    SyncStatus? syncStatus,
    int? retryCount,
    String? lastError,
    bool clearError = false,
    DateTime? syncedAt,
    DateTime? lastAttemptAt,
  }) {
    return LocationRecord(
      id: id ?? this.id,
      driverId: driverId ?? this.driverId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      speedKmh: speedKmh ?? this.speedKmh,
      heading: heading ?? this.heading,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      recordedAt: recordedAt ?? this.recordedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      retryCount: retryCount ?? this.retryCount,
      lastError: clearError ? null : (lastError ?? this.lastError),
      syncedAt: syncedAt ?? this.syncedAt,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'driver_id': driverId,
      'latitude': latitude,
      'longitude': longitude,
      'speed_kmh': speedKmh,
      'heading': heading,
      'accuracy_meters': accuracyMeters,
      'recorded_at': recordedAt.toIso8601String(),
      'sync_status': syncStatus.name,
      'retry_count': retryCount,
      'last_error': lastError,
      'synced_at': syncedAt?.toIso8601String(),
      'last_attempt_at': lastAttemptAt?.toIso8601String(),
    };
  }

  factory LocationRecord.fromMap(Map<String, dynamic> map) {
    return LocationRecord(
      id: map['id'] as String,
      driverId: map['driver_id'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      speedKmh: (map['speed_kmh'] as num).toDouble(),
      heading: (map['heading'] as num).toDouble(),
      accuracyMeters: (map['accuracy_meters'] as num).toDouble(),
      recordedAt: DateTime.parse(map['recorded_at'] as String),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String),
      retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
      lastError: map['last_error'] as String?,
      syncedAt: map['synced_at'] != null
          ? DateTime.parse(map['synced_at'] as String)
          : null,
      lastAttemptAt: map['last_attempt_at'] != null
          ? DateTime.parse(map['last_attempt_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'client_record_id': id,
      'driver_id': driverId,
      'latitude': latitude,
      'longitude': longitude,
      'speed_kmh': speedKmh,
      'heading': heading,
      'accuracy_m': accuracyMeters,
      'recorded_at': recordedAt.toUtc().toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        driverId,
        latitude,
        longitude,
        speedKmh,
        heading,
        accuracyMeters,
        recordedAt,
        syncStatus,
        retryCount,
        lastError,
        syncedAt,
        lastAttemptAt,
      ];
}
