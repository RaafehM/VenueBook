import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/attachment.dart';

void main() {
  group('Attachment', () {
    final now = DateTime.utc(2025, 11, 24);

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

    test('trims text-based fields', () {
      final attachment = buildAttachment(
        referenceId: '  sale-1  ',
        filePath: '  /path/to/file.jpg  ',
        fileName: '  receipt.jpg  ',
        mimeType: '  image/jpeg  ',
      );

      expect(attachment.referenceId, 'sale-1');
      expect(attachment.filePath, '/path/to/file.jpg');
      expect(attachment.fileName, 'receipt.jpg');
      expect(attachment.mimeType, 'image/jpeg');
    });

    test('throws when id is empty', () {
      expect(
        () => buildAttachment(id: ''),
        throwsArgumentError,
      );
      expect(
        () => buildAttachment(id: '   '),
        throwsArgumentError,
      );
    });

    test('throws when referenceId is empty', () {
      expect(
        () => buildAttachment(referenceId: ''),
        throwsArgumentError,
      );
      expect(
        () => buildAttachment(referenceId: '   '),
        throwsArgumentError,
      );
    });

    test('throws when filePath is empty', () {
      expect(
        () => buildAttachment(filePath: ''),
        throwsArgumentError,
      );
      expect(
        () => buildAttachment(filePath: '   '),
        throwsArgumentError,
      );
    });

    test('throws when fileName is empty', () {
      expect(
        () => buildAttachment(fileName: ''),
        throwsArgumentError,
      );
      expect(
        () => buildAttachment(fileName: '   '),
        throwsArgumentError,
      );
    });

    test('throws when fileSizeBytes is non-positive', () {
      expect(
        () => buildAttachment(fileSizeBytes: 0),
        throwsArgumentError,
      );
      expect(
        () => buildAttachment(fileSizeBytes: -1),
        throwsArgumentError,
      );
    });

    test('throws when fileSizeBytes exceeds max limit', () {
      expect(
        () => buildAttachment(
          fileSizeBytes: Attachment.maxFileSizeBytes + 1,
        ),
        throwsArgumentError,
      );
    });

    test('accepts fileSizeBytes at max limit', () {
      final attachment = buildAttachment(
        fileSizeBytes: Attachment.maxFileSizeBytes,
      );
      expect(attachment.fileSizeBytes, Attachment.maxFileSizeBytes);
    });

    test('accepts null mimeType', () {
      final attachment = buildAttachment(mimeType: null);
      expect(attachment.mimeType, isNull);
    });

    test('normalizes createdAt to UTC', () {
      final localTime = DateTime(2025, 11, 24, 12, 0);
      final attachment = buildAttachment(createdAt: localTime);
      expect(attachment.createdAt.isUtc, isTrue);
    });

    test('copyWith updates selected properties', () {
      final attachment = buildAttachment();
      final updated = attachment.copyWith(
        fileName: 'new-receipt.jpg',
        fileSizeBytes: 2048,
      );

      expect(updated.fileName, 'new-receipt.jpg');
      expect(updated.fileSizeBytes, 2048);
      expect(updated.id, attachment.id);
      expect(updated.referenceType, attachment.referenceType);
    });

    test('equality is based on id', () {
      final attachment1 = buildAttachment(id: 'att-1');
      final attachment2 = buildAttachment(id: 'att-1');
      final attachment3 = buildAttachment(id: 'att-2');

      expect(attachment1 == attachment2, isTrue);
      expect(attachment1 == attachment3, isFalse);
      expect(attachment1.hashCode == attachment2.hashCode, isTrue);
    });

    test('supports both sale and expense reference types', () {
      final saleAttachment = buildAttachment(
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
      );
      final expenseAttachment = buildAttachment(
        referenceType: AttachmentReferenceType.expense,
        referenceId: 'expense-1',
      );

      expect(saleAttachment.referenceType, AttachmentReferenceType.sale);
      expect(expenseAttachment.referenceType, AttachmentReferenceType.expense);
    });
  });

  group('AttachmentReferenceType', () {
    test('storageValue returns correct string', () {
      expect(
        AttachmentReferenceType.sale.storageValue,
        'sale',
      );
      expect(
        AttachmentReferenceType.expense.storageValue,
        'expense',
      );
    });

    test('fromStorageValue parses correct values', () {
      expect(
        AttachmentReferenceTypeX.fromStorageValue('sale'),
        AttachmentReferenceType.sale,
      );
      expect(
        AttachmentReferenceTypeX.fromStorageValue('expense'),
        AttachmentReferenceType.expense,
      );
      expect(
        AttachmentReferenceTypeX.fromStorageValue('SALE'),
        AttachmentReferenceType.sale,
      );
      expect(
        AttachmentReferenceTypeX.fromStorageValue('EXPENSE'),
        AttachmentReferenceType.expense,
      );
    });

    test('fromStorageValue throws for invalid values', () {
      expect(
        () => AttachmentReferenceTypeX.fromStorageValue('invalid'),
        throwsArgumentError,
      );
      expect(
        () => AttachmentReferenceTypeX.fromStorageValue(''),
        throwsArgumentError,
      );
    });
  });
}

