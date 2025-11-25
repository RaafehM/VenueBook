import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/domain/repositories/sales_category_repository.dart';

const _salesCategoriesTable = 'sales_categories';

/// SQLite-backed implementation of the [SalesCategoryRepository] contract.
class SqliteSalesCategoryRepository implements SalesCategoryRepository {
  SqliteSalesCategoryRepository(this._database);

  final Database _database;

  @override
  Future<SalesCategory> create(SalesCategory category) async {
    await _database.insert(
      _salesCategoriesTable,
      _categoryToRow(category),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return category;
  }

  @override
  Future<SalesCategory> update(SalesCategory category) async {
    final updated = await _database.update(
      _salesCategoriesTable,
      _categoryToRow(category),
      where: 'id = ?',
      whereArgs: [category.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    if (updated == 0) {
      throw StateError('SalesCategory ${category.id} was not found');
    }

    return category;
  }

  @override
  Future<void> archive(String id) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final updated = await _database.update(
      _salesCategoriesTable,
      {
        'is_active': 0,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    if (updated == 0) {
      throw StateError('SalesCategory $id was not found');
    }
  }

  @override
  Future<List<SalesCategory>> getAll({bool includeInactive = false}) async {
    final rows = await _database.query(
      _salesCategoriesTable,
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'name ASC',
    );
    return rows.map(_rowToCategory).toList(growable: false);
  }

  @override
  Future<SalesCategory?> findById(String id) async {
    final rows = await _database.query(
      _salesCategoriesTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _rowToCategory(rows.first);
  }

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async {
    final trimmedName = name.trim().toLowerCase();
    final rows = await _database.query(
      _salesCategoriesTable,
      columns: ['id'],
      where: excludingId != null
          ? 'LOWER(name) = ? AND id != ?'
          : 'LOWER(name) = ?',
      whereArgs: excludingId != null
          ? [trimmedName, excludingId]
          : [trimmedName],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Map<String, Object?> _categoryToRow(SalesCategory category) {
    return {
      'id': category.id,
      'name': category.name,
      'description': category.description,
      'created_at': category.createdAt.toUtc().toIso8601String(),
      'updated_at': category.updatedAt.toUtc().toIso8601String(),
      'is_active': category.isActive ? 1 : 0,
    };
  }

  SalesCategory _rowToCategory(Map<String, Object?> row) {
    return SalesCategory(
      id: row['id'] as String,
      name: row['name'] as String,
      description: row['description'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
      isActive: (row['is_active'] as int) == 1,
    );
  }
}

