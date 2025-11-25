import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/infrastructure/database/sqlite_attachment_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteAttachmentRepository repository;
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
            CREATE TABLE attachments (
              id TEXT PRIMARY KEY,
              reference_type TEXT NOT NULL CHECK(reference_type IN ('sale','expense')),
              reference_id TEXT NOT NULL,
              file_path TEXT NOT NULL,
              file_name TEXT NOT NULL,
              file_size INTEGER NOT NULL CHECK(file_size > 0),
              mime_type TEXT,
              created_at TEXT NOT NULL
            );
          ''');
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_attachments_reference '
            'ON attachments(reference_type, reference_id);',
          );
        },
      ),
    );

    repository = SqliteAttachmentRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Attachment buildAttachment({
    String id = 'att-1',
    AttachmentReferenceType referenceType = AttachmentReferenceType.sale,
    String referenceId = 'sale-1',
    String filePath = '/path/to/file.jpg',
    String fileName = 'receipt.jpg',
    int fileSizeBytes = 1024,
    String? mimeType = 'image/jpeg',
    DateTime? createdAt,
  }) {
    return Attachment(
      id: id,
      referenceType: referenceType,
      referenceId: referenceId,
      filePath: filePath,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      mimeType: mimeType,
      createdAt: createdAt ?? now,
    );
  }

  group('SqliteAttachmentRepository', () {
    test('create and findById round trip', () async {
      final attachment = buildAttachment();
      await repository.create(attachment);

      final stored = await repository.findById(attachment.id);
      expect(stored, isNotNull);
      expect(stored!.id, attachment.id);
      expect(stored.fileName, attachment.fileName);
      expect(stored.filePath, attachment.filePath);
      expect(stored.fileSizeBytes, attachment.fileSizeBytes);
      expect(stored.mimeType, attachment.mimeType);
      expect(stored.referenceType, attachment.referenceType);
      expect(stored.referenceId, attachment.referenceId);
    });

    test('findById returns null for non-existent attachment', () async {
      final stored = await repository.findById('non-existent');
      expect(stored, isNull);
    });

    test('fetchForReference returns attachments for sale', () async {
      final attachment1 = buildAttachment(
        id: 'att-1',
        referenceId: 'sale-1',
      );
      final attachment2 = buildAttachment(
        id: 'att-2',
        referenceId: 'sale-1',
      );
      final attachment3 = buildAttachment(
        id: 'att-3',
        referenceId: 'sale-2',
      );

      await repository.create(attachment1);
      await repository.create(attachment2);
      await repository.create(attachment3);

      final results = await repository.fetchForReference(
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
      );

      expect(results.length, 2);
      expect(results.map((a) => a.id).toList(), containsAll(['att-1', 'att-2']));
      expect(results.map((a) => a.id).toList(), isNot(contains('att-3')));
    });

    test('fetchForReference returns attachments for expense', () async {
      final attachment1 = buildAttachment(
        id: 'att-1',
        referenceType: AttachmentReferenceType.expense,
        referenceId: 'expense-1',
      );
      final attachment2 = buildAttachment(
        id: 'att-2',
        referenceType: AttachmentReferenceType.expense,
        referenceId: 'expense-1',
      );

      await repository.create(attachment1);
      await repository.create(attachment2);

      final results = await repository.fetchForReference(
        referenceType: AttachmentReferenceType.expense,
        referenceId: 'expense-1',
      );

      expect(results.length, 2);
    });

    test('fetchForReference orders by created_at DESC', () async {
      final attachment1 = buildAttachment(
        id: 'att-1',
        createdAt: now,
      );
      final attachment2 = buildAttachment(
        id: 'att-2',
        createdAt: now.add(const Duration(hours: 1)),
      );
      final attachment3 = buildAttachment(
        id: 'att-3',
        createdAt: now.subtract(const Duration(hours: 1)),
      );

      await repository.create(attachment1);
      await repository.create(attachment2);
      await repository.create(attachment3);

      final results = await repository.fetchForReference(
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
      );

      expect(results.length, 3);
      expect(results[0].id, 'att-2');
      expect(results[1].id, 'att-1');
      expect(results[2].id, 'att-3');
    });

    test('delete removes attachment', () async {
      final attachment = buildAttachment();
      await repository.create(attachment);

      await repository.delete(attachment.id);
      expect(await repository.findById(attachment.id), isNull);
    });

    test('deleteForReference removes all attachments for reference', () async {
      final attachment1 = buildAttachment(
        id: 'att-1',
        referenceId: 'sale-1',
      );
      final attachment2 = buildAttachment(
        id: 'att-2',
        referenceId: 'sale-1',
      );
      final attachment3 = buildAttachment(
        id: 'att-3',
        referenceId: 'sale-2',
      );

      await repository.create(attachment1);
      await repository.create(attachment2);
      await repository.create(attachment3);

      await repository.deleteForReference(
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
      );

      expect(await repository.findById('att-1'), isNull);
      expect(await repository.findById('att-2'), isNull);
      expect(await repository.findById('att-3'), isNotNull);
    });

    test('handles null mimeType', () async {
      final attachment = buildAttachment(mimeType: null);
      await repository.create(attachment);

      final stored = await repository.findById(attachment.id);
      expect(stored!.mimeType, isNull);
    });

    test('preserves file size correctly', () async {
      final attachment = buildAttachment(fileSizeBytes: 2048);
      await repository.create(attachment);

      final stored = await repository.findById(attachment.id);
      expect(stored!.fileSizeBytes, 2048);
    });
  });
}

