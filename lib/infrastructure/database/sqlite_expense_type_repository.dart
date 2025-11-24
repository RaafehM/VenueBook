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
  Future<List<ExpenseType>> fetchTypes({bool includeInactive = false}) async {
    final rows = await _database.query(
      _expenseTypesTable,
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'name ASC',
    );
    return rows.map(_mapType).toList(growable: false);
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
