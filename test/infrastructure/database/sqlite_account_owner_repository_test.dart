import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/infrastructure/database/sqlite_account_owner_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteAccountOwnerRepository repository;
  final now = DateTime.utc(2025, 11, 24);

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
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
        },
      ),
    );
    repository = SqliteAccountOwnerRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  AccountOwner buildOwner({String id = 'owner-1', String name = 'Alice'}) {
    return AccountOwner(id: id, name: name, createdAt: now, updatedAt: now);
  }

  group('SqliteAccountOwnerRepository', () {
    test('create and fetch owners', () async {
      await repository.create(buildOwner());

      final owners = await repository.fetchOwners();
      expect(owners.length, 1);
      expect(owners.first.name, 'Alice');
    });

    test('update and archive owner', () async {
      final owner = buildOwner();
      await repository.create(owner);

      final updated = await repository.update(owner.copyWith(name: 'Updated'));
      expect(updated.name, 'Updated');

      await repository.archive(owner.id);
      final inactive = await repository.fetchOwners(includeInactive: true);
      expect(inactive.first.isActive, isFalse);
    });

    test('nameExists respects exclusion', () async {
      await repository.create(buildOwner(id: 'owner-1', name: 'Alice'));
      final duplicate = await repository.nameExists('Alice');
      expect(duplicate, isTrue);

      final excluding = await repository.nameExists(
        'Alice',
        excludingId: 'owner-1',
      );
      expect(excluding, isFalse);
    });
  });
}
