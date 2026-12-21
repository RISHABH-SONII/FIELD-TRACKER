import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// Exception thrown when local database initialization or queries fail.
class DatabaseOperationException implements Exception {
  DatabaseOperationException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'DatabaseOperationException: $message';
}

/// Manages SQLite database initialization, schema creation, and migrations.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, String? customPath})
    : _databaseFactory = factory ?? databaseFactory,
      _customPath = customPath;

  final DatabaseFactory _databaseFactory;
  final String? _customPath;
  Database? _database;

  /// Returns an open SQLite database instance, initializing it on first access.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    try {
      final dbPath =
          _customPath ??
          p.join(
            await _databaseFactory.getDatabasesPath(),
            AppConstants.databaseName,
          );

      return await _databaseFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: AppConstants.databaseVersion,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
    } catch (error) {
      throw DatabaseOperationException(
        'Failed to initialize local visit database.',
        error,
      );
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.visitsTable} (
        id TEXT PRIMARY KEY,
        shop_name TEXT NOT NULL,
        outcome TEXT NOT NULL,
        note TEXT,
        photo_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        sync_status TEXT NOT NULL,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT,
        synced_at TEXT,
        last_sync_error TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_visits_created_at
      ON ${AppConstants.visitsTable} (created_at DESC)
    ''');

    await db.execute('''
      CREATE INDEX idx_visits_sync_status
      ON ${AppConstants.visitsTable} (sync_status)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future schema migrations can be handled sequentially by version here.
  }

  /// Resets any visits left in `syncing` state from an interrupted app session
  /// back to `pending` so they can be picked up cleanly on relaunch.
  Future<void> recoverInterruptedSyncs() async {
    try {
      final db = await database;
      await db.update(
        AppConstants.visitsTable,
        {
          'sync_status': 'pending',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'sync_status = ?',
        whereArgs: ['syncing'],
      );
    } catch (error) {
      throw DatabaseOperationException(
        'Failed to recover interrupted sync records.',
        error,
      );
    }
  }

  /// Closes the database connection if open.
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
