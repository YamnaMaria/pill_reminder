import 'dart:convert';
import 'dart:isolate';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'app_data_repository.dart';

/// SQLite implementation retaining the existing v1 table and database file.
/// This deliberately avoids destructive schema changes or data migration.
class SqliteAppDataRepository implements AppDataRepository {
  static const _databaseName = 'aurelia_wellness.db';
  static const _tableName = 'app_data';
  static const _waterLogTable = 'water_activity_log';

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
        version: 2,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE $_tableName (data_key TEXT PRIMARY KEY, data_value TEXT NOT NULL)',
          );
          await _createWaterLogTable(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await _createWaterLogTable(db);
            await _migrateLegacyWaterLogs(db);
          }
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
    await database.transaction((transaction) async {
      await transaction.delete(_tableName);
      await transaction.delete(_waterLogTable);
    });
  }

  static Future<void> _createWaterLogTable(DatabaseExecutor db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS $_waterLogTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      record_time TEXT NOT NULL,
      record_day TEXT NOT NULL,
      record_json TEXT NOT NULL
    )''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS water_activity_day_idx ON $_waterLogTable(record_day)',
    );
  }

  /// One-time non-destructive migration from the legacy JSON key. The source
  /// key remains in app_data so a failed/partial migration never loses it.
  static Future<void> _migrateLegacyWaterLogs(DatabaseExecutor db) async {
    final rows = await db.query(_tableName,
        columns: ['data_value'], where: 'data_key = ?', whereArgs: ['waterActivityLogs'], limit: 1);
    if (rows.isEmpty) return;
    final raw = rows.first['data_value'] as String?;
    if (raw == null || raw.isEmpty) return;
    final decoded = await Isolate.run(() {
      try {
        return (jsonDecode(raw) as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      } catch (_) {
        return <Map<String, dynamic>>[];
      }
    });
    if (decoded.isEmpty) return;
    final existing = await db.query(_waterLogTable, columns: ['id'], limit: 1);
    if (existing.isNotEmpty) return;
    final batch = db.batch();
    for (final entry in decoded) {
      final time = entry['time']?.toString();
      final day = entry['day']?.toString() ?? '';
      if (time == null || time.isEmpty) continue;
      batch.insert(_waterLogTable, {
        'record_time': time,
        'record_day': day,
        'record_json': jsonEncode(entry),
      });
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<Map<String, dynamic>>> readWaterActivityLogs({int limit = 5000}) async {
    final database = await _open();
    final rows = await database.query(
      _waterLogTable,
      columns: ['record_json'],
      orderBy: 'id DESC',
      limit: limit,
    );
    return rows.map((row) {
      try {
        return Map<String, dynamic>.from(jsonDecode(row['record_json'] as String) as Map);
      } catch (_) {
        return <String, dynamic>{};
      }
    }).where((entry) => entry.isNotEmpty).toList();
  }

  @override
  Future<void> insertWaterActivityLog(Map<String, dynamic> entry) async {
    final database = await _open();
    final time = entry['time']?.toString();
    if (time == null || time.isEmpty) return;
    await database.insert(_waterLogTable, {
      'record_time': time,
      'record_day': entry['day']?.toString() ?? '',
      'record_json': jsonEncode(entry),
    });
  }

  @override
  Future<void> deleteWaterActivityLog(String time) async {
    final database = await _open();
    await database.delete(_waterLogTable, where: 'record_time = ?', whereArgs: [time]);
  }

  @override
  Future<void> deleteWaterActivityLogsForDay(String day) async {
    final database = await _open();
    await database.delete(_waterLogTable, where: 'record_day = ?', whereArgs: [day]);
  }

  Future<void> close() async {
    final database = _database;
    _database = null;
    if (database != null && database.isOpen) await database.close();
  }
}
