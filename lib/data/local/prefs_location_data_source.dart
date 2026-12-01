import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/location_record.dart';
import 'location_local_data_source.dart';

/// Persistent local storage fallback for Flutter Web (uses browser localStorage
/// via SharedPreferences since native SQLite is not available on web).
class PrefsLocationDataSource implements LocationLocalDataSource {
  static const String _storageKey = 'routepulse_location_records_v1';

  SharedPreferences? _prefs;
  final Map<String, LocationRecord> _cache = {};

  @override
  Future<void> init() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
    } catch (_) {
      // Fallback to in-memory cache if plugin channel is not yet registered
      // (e.g. after hot restart before a full rebuild).
      _prefs = null;
      return;
    }

    _cache.clear();

    final raw = _prefs!.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      var recoveredSyncing = false;
      for (final item in decoded) {
        var record = LocationRecord.fromMap(item as Map<String, dynamic>);
        if (record.syncStatus == SyncStatus.syncing) {
          record = record.copyWith(syncStatus: SyncStatus.pending);
          recoveredSyncing = true;
        }
        _cache[record.id] = record;
      }
      if (recoveredSyncing) {
        await _persist();
      }
    }
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(
      _cache.values.map((r) => r.toMap()).toList(),
    );
    await _prefs?.setString(_storageKey, encoded);
  }

  @override
  Future<void> insertLocation(LocationRecord record) async {
    if (_cache.containsKey(record.id)) return;
    _cache[record.id] = record;
    await _persist();
  }

  @override
  Future<List<LocationRecord>> getAllLocations({int? limit}) async {
    final list = _cache.values.toList()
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
    final list = _cache.values.where((r) {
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
    final existing = _cache[id];
    if (existing == null) return;
    _cache[id] = existing.copyWith(
      syncStatus: status,
      retryCount: retryCount,
      lastError: lastError,
      clearError: clearError,
      syncedAt: syncedAt,
      lastAttemptAt: lastAttemptAt,
    );
    await _persist();
  }

  @override
  Future<int> deleteSyncedLocations() async {
    final before = _cache.length;
    _cache.removeWhere((_, r) => r.syncStatus == SyncStatus.synced);
    final removed = before - _cache.length;
    if (removed > 0) {
      await _persist();
    }
    return removed;
  }

  @override
  Future<void> clearAll() async {
    _cache.clear();
    await _prefs?.remove(_storageKey);
  }

  @override
  Future<void> close() async {}
}
