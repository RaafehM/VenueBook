import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';

const _appSettingsTable = 'app_settings';

class SqliteAppSettingsRepository implements AppSettingsRepository {
  SqliteAppSettingsRepository(this._database);

  final Database _database;

  @override
  Future<String?> read(String key) async {
    final rows = await _database.query(
      _appSettingsTable,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String?;
  }

  @override
  Future<void> upsert(String key, String value) async {
    await _database.insert(
      _appSettingsTable,
      {
        'key': key,
        'value': value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}


