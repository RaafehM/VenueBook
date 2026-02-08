import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/aggregation_result.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';

const _expensesTable = 'expenses';

class SqliteExpenseRepository implements ExpenseRepository {
  SqliteExpenseRepository(this._database);

  final Database _database;

  @override
  Future<Expense> create(Expense expense) async {
    await _database.insert(
      _expensesTable,
      _toRow(expense),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return expense;
  }

  @override
  Future<void> delete(String id) async {
    await _database.delete(_expensesTable, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<Expense>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
    int? limit,
    int? offset,
  }) async {
    final buffer = StringBuffer('transaction_date BETWEEN ? AND ?');
    final args = <Object>[_dateValue(start), _dateValue(end)];
    if (locationId != null) {
      buffer.write(' AND location_id = ?');
      args.add(locationId);
    }
    if (expenseTypeId != null) {
      buffer.write(' AND expense_type_id = ?');
      args.add(expenseTypeId);
    }
    final rows = await _database.query(
      _expensesTable,
      where: buffer.toString(),
      whereArgs: args,
      orderBy: 'transaction_date DESC, created_at DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(_mapExpense).toList(growable: false);
  }

  @override
  Future<List<Expense>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) async {
    final clauses = <String>['location_id = ?'];
    final args = <Object>[locationId];
    if (start != null) {
      clauses.add('transaction_date >= ?');
      args.add(_dateValue(start));
    }
    if (end != null) {
      clauses.add('transaction_date <= ?');
      args.add(_dateValue(end));
    }
    final rows = await _database.query(
      _expensesTable,
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(_mapExpense).toList(growable: false);
  }

  @override
  Future<List<Expense>> fetchByType(
    String expenseTypeId, {
    DateTime? start,
    DateTime? end,
  }) async {
    final clauses = <String>['expense_type_id = ?'];
    final args = <Object>[expenseTypeId];
    if (start != null) {
      clauses.add('transaction_date >= ?');
      args.add(_dateValue(start));
    }
    if (end != null) {
      clauses.add('transaction_date <= ?');
      args.add(_dateValue(end));
    }
    final rows = await _database.query(
      _expensesTable,
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(_mapExpense).toList(growable: false);
  }

  @override
  Future<Expense?> findById(String id) async {
    final rows = await _database.query(
      _expensesTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _mapExpense(rows.first);
  }

  @override
  Future<List<Expense>> fetchRecent({int limit = 20}) async {
    final rows = await _database.query(
      _expensesTable,
      orderBy: 'transaction_date DESC, created_at DESC',
      limit: limit,
    );
    return rows.map(_mapExpense).toList(growable: false);
  }

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
  }) async {
    final buffer = StringBuffer(
      'SELECT SUM(amount) as total FROM $_expensesTable WHERE '
      'transaction_date BETWEEN ? AND ?',
    );
    final args = <Object>[_dateValue(start), _dateValue(end)];
    if (locationId != null) {
      buffer.write(' AND location_id = ?');
      args.add(locationId);
    }
    if (expenseTypeId != null) {
      buffer.write(' AND expense_type_id = ?');
      args.add(expenseTypeId);
    }
    final result = await _database.rawQuery(buffer.toString(), args);
    final value = result.first['total'] as num?;
    return value?.toDouble() ?? 0;
  }

  @override
  Future<List<DailyTotal>> getDailyExpenseTotals({
    required DateTime start,
    required DateTime end,
  }) async {
    final buffer = StringBuffer('''
      SELECT 
        strftime('%Y-%m-%d', transaction_date, 'localtime') as day,
        SUM(amount) as total 
      FROM $_expensesTable 
      WHERE transaction_date BETWEEN ? AND ?
    ''');
    
    // We group by the local date string
    buffer.write(' GROUP BY day');
    buffer.write(' ORDER BY day ASC');

    final rows = await _database.rawQuery(
      buffer.toString(),
      [_dateValue(start), _dateValue(end)],
    );

    return rows.map((row) {
      return DailyTotal(
        date: DateTime.parse(row['day'] as String), // This will be local date 00:00
        amount: (row['total'] as num).toDouble(),
      );
    }).toList(growable: false);
  }

  @override
  Future<List<LocationTotal>> getLocationExpenseTotals({
    required DateTime start,
    required DateTime end,
  }) async {
    final buffer = StringBuffer('''
      SELECT 
        location_id,
        SUM(amount) as total 
      FROM $_expensesTable 
      WHERE transaction_date BETWEEN ? AND ?
    ''');
    
    buffer.write(' GROUP BY location_id');

    final rows = await _database.rawQuery(
      buffer.toString(),
      [_dateValue(start), _dateValue(end)],
    );

    return rows.map((row) {
      return LocationTotal(
        locationId: row['location_id'] as String,
        amount: (row['total'] as num).toDouble(),
      );
    }).toList(growable: false);
  }

  @override
  Future<Expense> update(Expense expense) async {
    final count = await _database.update(
      _expensesTable,
      _toRow(expense),
      where: 'id = ?',
      whereArgs: [expense.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    if (count == 0) {
      throw StateError('Expense ${expense.id} was not found');
    }
    return expense;
  }

  Map<String, Object?> _toRow(Expense expense) {
    return {
      'id': expense.id,
      'location_id': expense.locationId,
      'expense_type_id': expense.expenseTypeId,
      'amount': expense.amount,
      'description': expense.description,
      'transaction_date': _dateValue(expense.transactionDate),
      'created_at': expense.createdAt.toUtc().toIso8601String(),
      'updated_at': expense.updatedAt.toUtc().toIso8601String(),
    };
  }

  Expense _mapExpense(Map<String, Object?> row) {
    return Expense(
      id: row['id'] as String,
      locationId: row['location_id'] as String,
      expenseTypeId: row['expense_type_id'] as String,
      amount: (row['amount'] as num).toDouble(),
      description: row['description'] as String,
      transactionDate: DateTime.parse(row['transaction_date'] as String),
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }

  String _dateValue(DateTime value) => value.toUtc().toIso8601String();
}
