import '../../core/constants/app_constants.dart';
import '../models/location_record.dart';

class ApiSyncException implements Exception {
  const ApiSyncException({
    required this.statusCode,
    required this.message,
    this.isRetryable = true,
  });

  final int statusCode;
  final String message;
  final bool isRetryable;

  @override
  String toString() => 'ApiSyncException($statusCode): $message';
}

class UploadResult {
  const UploadResult({
    required this.recordId,
    required this.wasDuplicate,
    required this.serverReceivedAt,
  });

  final String recordId;
  final bool wasDuplicate;
  final DateTime serverReceivedAt;
}

abstract class LocationRemoteDataSource {
  Future<UploadResult> uploadLocation(LocationRecord record);

  bool get simulateFailure;
  set simulateFailure(bool value);

  int get serverStoredCount;

  bool hasServerRecord(String id);
}

/// Mock REST API service simulating `POST /api/v1/driver/locations`.
///
/// Implements server-side idempotency using [LocationRecord.id] as an
/// `Idempotency-Key` so retrying a record after a timeout never creates
/// duplicate records on the backend.
class MockLocationApiService implements LocationRemoteDataSource {
  MockLocationApiService({
    this.simulatedLatency = AppConstants.mockApiLatency,
    bool initialSimulateFailure = false,
  }) : _simulateFailure = initialSimulateFailure;

  final Duration simulatedLatency;
  bool _simulateFailure;

  final Map<String, Map<String, dynamic>> _serverDatabase = {};
  int _totalRequestsReceived = 0;

  @override
  bool get simulateFailure => _simulateFailure;

  @override
  set simulateFailure(bool value) {
    _simulateFailure = value;
  }

  int get totalRequestsReceived => _totalRequestsReceived;

  @override
  int get serverStoredCount => _serverDatabase.length;

  @override
  bool hasServerRecord(String id) => _serverDatabase.containsKey(id);

  @override
  Future<UploadResult> uploadLocation(LocationRecord record) async {
    _totalRequestsReceived++;

    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }

    if (_simulateFailure) {
      throw const ApiSyncException(
        statusCode: 503,
        message: 'Simulated server failure (503 Service Unavailable)',
      );
    }

    final now = DateTime.now().toUtc();
    final alreadyExists = _serverDatabase.containsKey(record.id);

    if (!alreadyExists) {
      _serverDatabase[record.id] = {
        ...record.toApiJson(),
        'received_at': now.toIso8601String(),
      };
    }

    return UploadResult(
      recordId: record.id,
      wasDuplicate: alreadyExists,
      serverReceivedAt: now,
    );
  }
}
