import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/aggregation_result.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';

const _salesTable = 'sales';

class SqliteSaleRepository implements SaleRepository {
  SqliteSaleRepository(this._database);

  final Database _database;

  @override
  Future<Sale> create(Sale sale) async {
    await _database.insert(
      _salesTable,
      _toRow(sale),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return sale;
  }

  @override
  Future<Sale> update(Sale sale) async {
    final count = await _database.update(
      _salesTable,
      _toRow(sale),
      where: 'id = ?',
      whereArgs: [sale.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    if (count == 0) {
      throw StateError('Sale ${sale.id} was not found');
    }
    return sale;
  }

  @override
  Future<void> delete(String id) async {
    await _database.delete(_salesTable, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<Sale?> findById(String id) async {
    final rows = await _database.query(
      _salesTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _mapSale(rows.first);
  }

  @override
  Future<List<Sale>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? categoryId,
    int? limit,
    int? offset,
  }) async {
    final buffer = StringBuffer('transaction_date BETWEEN ? AND ?');
    final args = <Object>[_dateValue(start), _dateValue(end)];
    if (locationId != null) {
      buffer.write(' AND location_id = ?');
      args.add(locationId);
    }
    if (categoryId != null) {
      buffer.write(' AND category_id = ?');
      args.add(categoryId);
    }
    final rows = await _database.query(
      _salesTable,
      where: buffer.toString(),
      whereArgs: args,
      orderBy: 'transaction_date DESC, created_at DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(_mapSale).toList(growable: false);
  }

  @override
  Future<List<Sale>> fetchByLocation(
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
      _salesTable,
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(_mapSale).toList(growable: false);
  }

  @override
  Future<List<Sale>> fetchRecent({int limit = 20}) async {
    final rows = await _database.query(
      _salesTable,
      orderBy: 'transaction_date DESC, created_at DESC',
      limit: limit,
    );
    return rows.map(_mapSale).toList(growable: false);
  }

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
  }) async {
    final buffer = StringBuffer(
      'SELECT SUM(amount) as total FROM $_salesTable ',
    )..write('WHERE transaction_date BETWEEN ? AND ?');
    final args = <Object>[_dateValue(start), _dateValue(end)];
    if (locationId != null) {
      buffer.write(' AND location_id = ?');
      args.add(locationId);
    }
    final result = await _database.rawQuery(buffer.toString(), args);
    final value = result.first['total'] as num?;
    return value?.toDouble() ?? 0;
  }

  @override
  Future<List<DailyTotal>> getDailySalesTotals({
    required DateTime start,
    required DateTime end,
  }) async {
    final buffer = StringBuffer('''
      SELECT 
        strftime('%Y-%m-%d', transaction_date, 'localtime') as day,
        SUM(amount) as total 
      FROM $_salesTable 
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
  Future<List<LocationTotal>> getLocationSalesTotals({
    required DateTime start,
    required DateTime end,
  }) async {
    final buffer = StringBuffer('''
      SELECT 
        location_id,
        SUM(amount) as total 
      FROM $_salesTable 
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

  Map<String, Object?> _toRow(Sale sale) {
    return {
      'id': sale.id,
      'location_id': sale.locationId,
      'amount': sale.amount,
      'category_id': sale.categoryId,
      'notes': sale.notes,
      'transaction_date': _dateValue(sale.transactionDate),
      'created_at': sale.createdAt.toUtc().toIso8601String(),
      'updated_at': sale.updatedAt.toUtc().toIso8601String(),
    };
  }

  Sale _mapSale(Map<String, Object?> row) {
    return Sale(
      id: row['id'] as String,
      locationId: row['location_id'] as String,
      amount: (row['amount'] as num).toDouble(),
      categoryId: row['category_id'] as String?,
      notes: row['notes'] as String?,
      transactionDate: DateTime.parse(row['transaction_date'] as String),
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }

  String _dateValue(DateTime value) => value.toUtc().toIso8601String();
}
