import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/repositories/owner_withdrawal_repository.dart';

const _withdrawalsTable = 'owner_withdrawals';

/// SQLite-backed repository for owner withdrawals.
class SqliteOwnerWithdrawalRepository implements OwnerWithdrawalRepository {
  SqliteOwnerWithdrawalRepository(this._database);

  final Database _database;

  @override
  Future<OwnerWithdrawal> create(OwnerWithdrawal withdrawal) async {
    await _database.insert(
      _withdrawalsTable,
      _toRow(withdrawal),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return withdrawal;
  }

  @override
  Future<OwnerWithdrawal> update(OwnerWithdrawal withdrawal) async {
    final count = await _database.update(
      _withdrawalsTable,
      _toRow(withdrawal),
      where: 'id = ?',
      whereArgs: [withdrawal.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    if (count == 0) {
      throw StateError('Owner withdrawal ${withdrawal.id} was not found');
    }
    return withdrawal;
  }

  @override
  Future<void> delete(String id) async {
    await _database.delete(_withdrawalsTable, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<OwnerWithdrawal?> findById(String id) async {
    final rows = await _database.query(
      _withdrawalsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _mapWithdrawal(rows.first);
  }

  @override
  Future<List<OwnerWithdrawal>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? ownerId,
  }) async {
    final clauses = <String>['withdrawal_date BETWEEN ? AND ?'];
    final args = <Object>[_dateValue(start), _dateValue(end)];
    if (ownerId != null) {
      clauses.add('account_owner_id = ?');
      args.add(ownerId);
    }
    final rows = await _database.query(
      _withdrawalsTable,
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'withdrawal_date DESC, created_at DESC',
    );
    return rows.map(_mapWithdrawal).toList(growable: false);
  }

  @override
  Future<List<OwnerWithdrawal>> fetchByOwner(
    String ownerId, {
    DateTime? start,
    DateTime? end,
  }) async {
    final clauses = <String>['account_owner_id = ?'];
    final args = <Object>[ownerId];
    if (start != null) {
      clauses.add('withdrawal_date >= ?');
      args.add(_dateValue(start));
    }
    if (end != null) {
      clauses.add('withdrawal_date <= ?');
      args.add(_dateValue(end));
    }
    final rows = await _database.query(
      _withdrawalsTable,
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'withdrawal_date DESC, created_at DESC',
    );
    return rows.map(_mapWithdrawal).toList(growable: false);
  }

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? ownerId,
  }) async {
    final buffer = StringBuffer(
      'SELECT SUM(amount) as total FROM $_withdrawalsTable '
      'WHERE withdrawal_date BETWEEN ? AND ?',
    );
    final args = <Object>[_dateValue(start), _dateValue(end)];
    if (ownerId != null) {
      buffer.write(' AND account_owner_id = ?');
      args.add(ownerId);
    }
    final result = await _database.rawQuery(buffer.toString(), args);
    final value = result.first['total'] as num?;
    return value?.toDouble() ?? 0;
  }

  Map<String, Object?> _toRow(OwnerWithdrawal withdrawal) {
    return {
      'id': withdrawal.id,
      'account_owner_id': withdrawal.accountOwnerId,
      'amount': withdrawal.amount,
      'purpose': withdrawal.purpose,
      'withdrawal_date': _dateValue(withdrawal.withdrawalDate),
      'deduct_by_shares': withdrawal.deductByShares ? 1 : 0,
      'created_at': withdrawal.createdAt.toUtc().toIso8601String(),
      'updated_at': withdrawal.updatedAt.toUtc().toIso8601String(),
    };
  }

  OwnerWithdrawal _mapWithdrawal(Map<String, Object?> row) {
    return OwnerWithdrawal(
      id: row['id'] as String,
      accountOwnerId: row['account_owner_id'] as String,
      amount: (row['amount'] as num).toDouble(),
      purpose: row['purpose'] as String,
      withdrawalDate: DateTime.parse(row['withdrawal_date'] as String),
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
      deductByShares: _readBool(row['deduct_by_shares']),
    );
  }

  String _dateValue(DateTime value) => value.toUtc().toIso8601String();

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
