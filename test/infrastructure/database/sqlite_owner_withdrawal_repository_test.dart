import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/infrastructure/database/sqlite_owner_withdrawal_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteOwnerWithdrawalRepository repository;
  final now = DateTime.utc(2025, 11, 24);

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE account_owners (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1
            );
          ''');
          await db.execute('''
            CREATE TABLE owner_withdrawals (
              id TEXT PRIMARY KEY,
              account_owner_id TEXT NOT NULL,
              amount REAL NOT NULL,
              purpose TEXT NOT NULL,
              withdrawal_date TEXT NOT NULL,
              deduct_by_shares INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              FOREIGN KEY (account_owner_id) REFERENCES account_owners(id)
            );
          ''');
        },
      ),
    );
    repository = SqliteOwnerWithdrawalRepository(database);
    await _seedOwner(database, id: 'owner-1', name: 'Alice');
    await _seedOwner(database, id: 'owner-2', name: 'Bob');
  });

  tearDown(() async {
    await database.close();
  });

  OwnerWithdrawal buildWithdrawal({
    String id = 'wd-1',
    String ownerId = 'owner-1',
    double amount = 300,
    DateTime? date,
  }) {
    return OwnerWithdrawal(
      id: id,
      accountOwnerId: ownerId,
      amount: amount,
      purpose: 'Weekly payout',
      withdrawalDate: date ?? now,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('SqliteOwnerWithdrawalRepository', () {
    test('create, find, and update withdrawal', () async {
      final withdrawal = buildWithdrawal();
      await repository.create(withdrawal);

      final stored = await repository.findById(withdrawal.id);
      expect(stored, isNotNull);

      final updated = withdrawal.copyWith(amount: 450);
      await repository.update(updated);
      final reloaded = await repository.findById(withdrawal.id);
      expect(reloaded!.amount, 450);
    });

    test('fetch by date range and owner', () async {
      await repository.create(buildWithdrawal(id: 'wd-1'));
      await repository.create(
        buildWithdrawal(
          id: 'wd-2',
          ownerId: 'owner-2',
          date: now.subtract(const Duration(days: 2)),
        ),
      );

      final range = await repository.fetchByDateRange(
        start: now.subtract(const Duration(days: 3)),
        end: now,
        ownerId: 'owner-2',
      );
      expect(range.length, 1);
      expect(range.first.id, 'wd-2');
    });

    test('sum by date range and delete', () async {
      await repository.create(buildWithdrawal(id: 'wd-1', amount: 200));
      await repository.create(
        buildWithdrawal(
          id: 'wd-2',
          amount: 300,
          date: now.subtract(const Duration(days: 5)),
        ),
      );

      final total = await repository.sumByDateRange(
        start: now.subtract(const Duration(days: 10)),
        end: now,
      );
      expect(total, closeTo(500, 0.0001));

      await repository.delete('wd-1');
      final remaining = await repository.findById('wd-1');
      expect(remaining, isNull);
    });
  });
}

Future<void> _seedOwner(
  Database database, {
  required String id,
  required String name,
}) async {
  final timestamp = DateTime.utc(2025, 11, 24).toIso8601String();
  await database.insert('account_owners', {
    'id': id,
    'name': name,
    'created_at': timestamp,
    'updated_at': timestamp,
    'is_active': 1,
  });
}
