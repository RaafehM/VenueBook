import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';

const _expenseTypesTable = 'expense_types';

class SqliteExpenseTypeRepository implements ExpenseTypeRepository {
  SqliteExpenseTypeRepository(this._database);

  final Database _database;

  @override
  Future<ExpenseType?> findById(String id) async {
    final rows = await _database.query(
      _expenseTypesTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _mapType(rows.first);
  }

  @override
  Future<ExpenseType> create(ExpenseType expenseType) async {
    await _database.insert(
      _expenseTypesTable,
      _typeToRow(expenseType),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return expenseType;
  }

  @override
  Future<ExpenseType> update(ExpenseType expenseType) async {
    final updated = await _database.update(
      _expenseTypesTable,
      _typeToRow(expenseType),
      where: 'id = ?',
      whereArgs: [expenseType.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    if (updated == 0) {
      throw StateError('ExpenseType ${expenseType.id} was not found');
    }

    return expenseType;
  }

  @override
  Future<void> archive(String id) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final updated = await _database.update(
      _expenseTypesTable,
      {
        'is_active': 0,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    if (updated == 0) {
      throw StateError('ExpenseType $id was not found');
    }
  }

  @override
  Future<List<ExpenseType>> fetchTypes({bool includeInactive = false}) async {
    final rows = await _database.query(
      _expenseTypesTable,
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'name ASC',
    );
    return rows.map(_mapType).toList(growable: false);
  }

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async {
    final trimmedName = name.trim().toLowerCase();
    final rows = await _database.query(
      _expenseTypesTable,
      columns: ['id'],
      where: excludingId != null
          ? 'LOWER(name) = ? AND id != ?'
          : 'LOWER(name) = ?',
      whereArgs: excludingId != null ? [trimmedName, excludingId] : [trimmedName],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Map<String, Object?> _typeToRow(ExpenseType expenseType) {
    return {
      'id': expenseType.id,
      'name': expenseType.name,
      'created_at': expenseType.createdAt.toUtc().toIso8601String(),
      'updated_at': expenseType.updatedAt.toUtc().toIso8601String(),
      'is_active': expenseType.isActive ? 1 : 0,
    };
  }

  ExpenseType _mapType(Map<String, Object?> row) {
    return ExpenseType(
      id: row['id'] as String,
      name: row['name'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
      isActive: (row['is_active'] as int) == 1,
    );
  }
}
