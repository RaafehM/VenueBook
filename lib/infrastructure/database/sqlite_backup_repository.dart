import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/backup_record.dart';
import 'package:venuebook/domain/repositories/backup_repository.dart';

class SqliteBackupRepository implements BackupRepository {
  SqliteBackupRepository(this.database);

  final Database database;

  static const _table = 'backups';

  @override
  Future<BackupRecord> create(BackupRecord record) async {
    await database.insert(
      _table,
      _toRow(record),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return record;
  }

  @override
  Future<void> delete(String id) {
    return database.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<BackupRecord>> fetchAll() async {
    final rows = await database.query(_table, orderBy: 'backup_date DESC');
    return rows.map(_fromRow).toList();
  }

  @override
  Future<BackupRecord?> fetchById(String id) async {
    final rows = await database.query(
      _table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _fromRow(rows.first);
  }

  @override
  Future<BackupRecord?> fetchLatest() async {
    final rows = await database.query(
      _table,
      orderBy: 'backup_date DESC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _fromRow(rows.first);
  }

  Map<String, Object?> _toRow(BackupRecord record) {
    return {
      'id': record.id,
      'backup_path': record.backupPath,
      'backup_date': record.backupDate.toIso8601String(),
      'file_size': record.fileSize,
      'backup_type': record.backupType,
    };
  }

  BackupRecord _fromRow(Map<String, Object?> row) {
    return BackupRecord(
      id: row['id']! as String,
      backupPath: row['backup_path']! as String,
      backupDate: DateTime.parse(row['backup_date']! as String),
      fileSize: (row['file_size'] as int?) ?? 0,
      backupType: (row['backup_type'] as String?) ?? 'manual',
    );
  }
}
