import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'app_data_repository.dart';

/// SQLite implementation retaining the existing v1 table and database file.
/// This deliberately avoids destructive schema changes or data migration.
class SqliteAppDataRepository implements AppDataRepository {
  static const _databaseName = 'aurelia_wellness.db';
  static const _tableName = 'app_data';

  Database? _database;
  Future<Database>? _openingDatabase;

  Future<Database> _open() {
    final current = _database;
    if (current != null && current.isOpen) return Future.value(current);
    return _openingDatabase ??= _openOnce();
  }

  Future<Database> _openOnce() async {
    try {
      final databasePath = await getDatabasesPath();
      final database = await openDatabase(
        path.join(databasePath, _databaseName),
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE $_tableName (data_key TEXT PRIMARY KEY, data_value TEXT NOT NULL)',
          );
        },
      );
      _database = database;
      return database;
    } finally {
      _openingDatabase = null;
    }
  }

  @override
  Future<Map<String, String>> readAll() async {
    final database = await _open();
    final rows = await database.query(_tableName);
    return {
      for (final row in rows)
        row['data_key'] as String: row['data_value'] as String,
    };
  }

  @override
  Future<void> writeAll(Map<String, String> values) async {
    if (values.isEmpty) return;
    final database = await _open();
    await database.transaction((transaction) async {
      final batch = transaction.batch();
      for (final entry in values.entries) {
        batch.insert(
            _tableName,
            {
              'data_key': entry.key,
              'data_value': entry.value,
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> clearAll() async {
    final database = await _open();
    await database.delete(_tableName);
  }

  Future<void> close() async {
    final database = _database;
    _database = null;
    if (database != null && database.isOpen) await database.close();
  }
}
