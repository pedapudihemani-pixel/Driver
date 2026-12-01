import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/location_record.dart';

abstract class LocationLocalDataSource {
  Future<void> init();

  /// Inserts a location record idempotently (duplicate IDs are ignored).
  Future<void> insertLocation(LocationRecord record);

  /// Returns all stored records, newest first.
  Future<List<LocationRecord>> getAllLocations({int? limit});

  /// Returns pending or failed records eligible for upload, oldest first (FIFO).
  Future<List<LocationRecord>> getPendingOrFailedLocations({
    required int maxRetries,
    bool includeExhaustedRetries = false,
  });

  Future<void> updateSyncStatus({
    required String id,
    required SyncStatus status,
    int? retryCount,
    String? lastError,
    bool clearError = false,
    DateTime? syncedAt,
    DateTime? lastAttemptAt,
  });

  Future<int> deleteSyncedLocations();

  Future<void> clearAll();

  Future<void> close();
}

class SqliteLocationDataSource implements LocationLocalDataSource {
  SqliteLocationDataSource({
    String? dbPath,
    DatabaseFactory? databaseFactoryOverride,
  })  : _customDbPath = dbPath,
        _databaseFactoryOverride = databaseFactoryOverride;

  static const String _tableName = 'location_records';
  static const int _dbVersion = 1;

  final String? _customDbPath;
  final DatabaseFactory? _databaseFactoryOverride;
  Database? _database;

  Database get _db {
    final db = _database;
    if (db == null || !db.isOpen) {
      throw StateError(
        'SqliteLocationDataSource has not been initialized. Call init() first.',
      );
    }
    return db;
  }

  @override
  Future<void> init() async {
    if (_database != null && _database!.isOpen) {
      return;
    }

    final DatabaseFactory factory;
    if (_databaseFactoryOverride != null) {
      factory = _databaseFactoryOverride;
    } else if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
    } else {
      factory = databaseFactory;
    }

    final String resolvedPath;
    if (_customDbPath != null) {
      resolvedPath = _customDbPath;
    } else if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      final dir = await getApplicationSupportDirectory();
      resolvedPath = p.join(dir.path, 'routepulse_locations.db');
    } else {
      final dbDir = await getDatabasesPath();
      resolvedPath = p.join(dbDir, 'routepulse_locations.db');
    }

    _database = await factory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_tableName (
              id TEXT PRIMARY KEY,
              driver_id TEXT NOT NULL,
              latitude REAL NOT NULL,
              longitude REAL NOT NULL,
              speed_kmh REAL NOT NULL,
              heading REAL NOT NULL,
              accuracy_meters REAL NOT NULL,
              recorded_at TEXT NOT NULL,
              sync_status TEXT NOT NULL,
              retry_count INTEGER NOT NULL DEFAULT 0,
              last_error TEXT,
              synced_at TEXT,
              last_attempt_at TEXT
            )
          ''');
          await db.execute('''
            CREATE INDEX idx_sync_status_recorded_at
            ON $_tableName (sync_status, recorded_at)
          ''');
        },
      ),
    );

    // Crash recovery: any record left in 'syncing' state from an abrupt restart
    // is returned to 'pending' so it will be retried safely with its stable ID.
    await _db.update(
      _tableName,
      {'sync_status': SyncStatus.pending.name},
      where: 'sync_status = ?',
      whereArgs: [SyncStatus.syncing.name],
    );
  }

  @override
  Future<void> insertLocation(LocationRecord record) async {
    await _db.insert(
      _tableName,
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  @override
  Future<List<LocationRecord>> getAllLocations({int? limit}) async {
    final rows = await _db.query(
      _tableName,
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
    return rows.map(LocationRecord.fromMap).toList();
  }

  @override
  Future<List<LocationRecord>> getPendingOrFailedLocations({
    required int maxRetries,
    bool includeExhaustedRetries = false,
  }) async {
    final where = includeExhaustedRetries
        ? 'sync_status IN (?, ?)'
        : 'sync_status = ? OR (sync_status = ? AND retry_count < ?)';
    final whereArgs = includeExhaustedRetries
        ? [SyncStatus.pending.name, SyncStatus.failed.name]
        : [SyncStatus.pending.name, SyncStatus.failed.name, maxRetries];

    final rows = await _db.query(
      _tableName,
      where: where,
      whereArgs: whereArgs,
      orderBy: 'recorded_at ASC',
    );
    return rows.map(LocationRecord.fromMap).toList();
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
    final values = <String, dynamic>{
      'sync_status': status.name,
    };
    if (retryCount != null) {
      values['retry_count'] = retryCount;
    }
    if (clearError) {
      values['last_error'] = null;
    } else if (lastError != null) {
      values['last_error'] = lastError;
    }
    if (syncedAt != null) {
      values['synced_at'] = syncedAt.toIso8601String();
    }
    if (lastAttemptAt != null) {
      values['last_attempt_at'] = lastAttemptAt.toIso8601String();
    }

    await _db.update(
      _tableName,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<int> deleteSyncedLocations() async {
    return _db.delete(
      _tableName,
      where: 'sync_status = ?',
      whereArgs: [SyncStatus.synced.name],
    );
  }

  @override
  Future<void> clearAll() async {
    await _db.delete(_tableName);
  }

  @override
  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
