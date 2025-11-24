import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/repositories/account_owner_repository.dart';

const _accountOwnersTable = 'account_owners';

/// SQLite-backed repository for [AccountOwner] entities.
class SqliteAccountOwnerRepository implements AccountOwnerRepository {
  SqliteAccountOwnerRepository(this._database);

  final Database _database;

  @override
  Future<List<AccountOwner>> fetchOwners({bool includeInactive = false}) async {
    final rows = await _database.query(
      _accountOwnersTable,
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'created_at ASC',
    );
    return rows.map(_mapOwner).toList(growable: false);
  }

  @override
  Future<AccountOwner?> findById(String id) async {
    final rows = await _database.query(
      _accountOwnersTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _mapOwner(rows.first);
  }

  @override
  Future<AccountOwner> create(AccountOwner owner) async {
    await _database.insert(
      _accountOwnersTable,
      _toRow(owner),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return owner;
  }

  @override
  Future<AccountOwner> update(AccountOwner owner) async {
    final count = await _database.update(
      _accountOwnersTable,
      _toRow(owner),
      where: 'id = ?',
      whereArgs: [owner.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    if (count == 0) {
      throw StateError('Account owner ${owner.id} was not found');
    }
    return owner;
  }

  @override
  Future<void> archive(String id) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.update(
      _accountOwnersTable,
      {'is_active': 0, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async {
    final buffer = StringBuffer(
      'SELECT COUNT(*) FROM $_accountOwnersTable WHERE lower(name) = lower(?)',
    );
    final args = <Object>[name];
    if (excludingId != null) {
      buffer.write(' AND id != ?');
      args.add(excludingId);
    }
    final count = Sqflite.firstIntValue(
      await _database.rawQuery(buffer.toString(), args),
    );
    return (count ?? 0) > 0;
  }

  Map<String, Object?> _toRow(AccountOwner owner) {
    return {
      'id': owner.id,
      'name': owner.name,
      'created_at': owner.createdAt.toUtc().toIso8601String(),
      'updated_at': owner.updatedAt.toUtc().toIso8601String(),
      'is_active': owner.isActive ? 1 : 0,
    };
  }

  AccountOwner _mapOwner(Map<String, Object?> row) {
    return AccountOwner(
      id: row['id'] as String,
      name: row['name'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
      isActive: _readBool(row['is_active']),
    );
  }

  bool _readBool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return false;
  }
}
