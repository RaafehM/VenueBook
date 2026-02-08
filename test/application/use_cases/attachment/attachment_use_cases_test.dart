import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/attachment/attachment_use_cases.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/domain/repositories/attachment_repository.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';

import '../../../support/in_memory_attachment_repository.dart';

void main() {
  group('AttachmentValidationService', () {
    late AttachmentValidationService validator;

    setUp(() {
      validator = AttachmentValidationService();
    });

    AttachmentFileInput buildInput({
      AttachmentReferenceType referenceType = AttachmentReferenceType.sale,
      String referenceId = 'sale-1',
      String originalFileName = 'receipt.jpg',
      String mimeType = 'image/jpeg',
      Uint8List? bytes,
    }) {
      return AttachmentFileInput(
        referenceType: referenceType,
        referenceId: referenceId,
        originalFileName: originalFileName,
        mimeType: mimeType,
        bytes: bytes ?? Uint8List.fromList([1, 2, 3]),
      );
    }

    test('validates correct input', () {
      final result = validator.validate(buildInput());
      expect(result.isSuccess, isTrue);
    });

    test('rejects empty reference id', () {
      final result = validator.validate(buildInput(referenceId: ''));
      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Reference id'));
    });

    test('rejects whitespace-only reference id', () {
      final result = validator.validate(buildInput(referenceId: '   '));
      expect(result.isSuccess, isFalse);
    });

    test('rejects empty file name', () {
      final result = validator.validate(buildInput(originalFileName: ''));
      expect(result.isSuccess, isFalse);
      expect(result.error, contains('File name'));
    });

    test('rejects empty file data', () {
      final result = validator.validate(
        buildInput(bytes: Uint8List(0)),
      );
      expect(result.isSuccess, isFalse);
      expect(result.error, contains('File data'));
    });

    test('accepts image mime types', () {
      final jpeg = validator.validate(
        buildInput(mimeType: 'image/jpeg'),
      );
      final png = validator.validate(
        buildInput(mimeType: 'image/png'),
      );
      final gif = validator.validate(
        buildInput(mimeType: 'image/gif'),
      );

      expect(jpeg.isSuccess, isTrue);
      expect(png.isSuccess, isTrue);
      expect(gif.isSuccess, isTrue);
    });

    test('accepts PDF mime type', () {
      final result = validator.validate(
        buildInput(mimeType: 'application/pdf'),
      );
      expect(result.isSuccess, isTrue);
    });

    test('rejects unsupported mime types', () {
      final result = validator.validate(
        buildInput(mimeType: 'application/zip'),
      );
      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Unsupported'));
    });

    test('mime type check is case insensitive', () {
      final result = validator.validate(
        buildInput(mimeType: 'IMAGE/JPEG'),
      );
      expect(result.isSuccess, isTrue);
    });
  });

  group('CreateAttachmentUseCase', () {
    late InMemoryAttachmentRepository repository;
    late AttachmentFileStorage storage;
    late AttachmentValidationService validator;
    late CreateAttachmentUseCase useCase;
    late Directory tempDir;
    final now = DateTime.utc(2025, 11, 24);

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('venuebook-test');
      repository = InMemoryAttachmentRepository();
      storage = AttachmentFileStorage(
        documentsDirectoryProvider: () async => tempDir,
        nowProvider: () => now,
      );
      validator = AttachmentValidationService();
      useCase = CreateAttachmentUseCase(
        repository,
        storage,
        validator,
        idGenerator: () => 'att-1',
        clock: () => now,
      );
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    AttachmentFileInput buildInput({
      AttachmentReferenceType referenceType = AttachmentReferenceType.sale,
      String referenceId = 'sale-1',
      String originalFileName = 'receipt.jpg',
      String mimeType = 'image/jpeg',
      Uint8List? bytes,
    }) {
      return AttachmentFileInput(
        referenceType: referenceType,
        referenceId: referenceId,
        originalFileName: originalFileName,
        mimeType: mimeType,
        bytes: bytes ?? Uint8List.fromList([1, 2, 3, 4, 5]),
      );
    }

    test('creates attachment successfully', () async {
      final result = await useCase.execute(buildInput());

      expect(result.isSuccess, isTrue);
      expect(result.data, isNotNull);
      expect(result.data!.id, 'att-1');
      expect(result.data!.referenceId, 'sale-1');
      expect(result.data!.referenceType, AttachmentReferenceType.sale);
      expect(result.data!.fileName, isNotEmpty);
      expect(result.data!.filePath, isNotEmpty);
    });

    test('saves file to storage', () async {
      final input = buildInput();
      final result = await useCase.execute(input);

      expect(result.isSuccess, isTrue);
      final file = File(result.data!.filePath);
      expect(await file.exists(), isTrue);
    });

    test('persists attachment in repository', () async {
      final result = await useCase.execute(buildInput());

      expect(result.isSuccess, isTrue);
      final stored = await repository.findById('att-1');
      expect(stored, isNotNull);
      expect(stored!.id, 'att-1');
    });

    test('deletes file if repository save fails', () async {
      final failingRepository = _FailingAttachmentRepository();
      final useCaseWithFailingRepo = CreateAttachmentUseCase(
        failingRepository,
        storage,
        validator,
        idGenerator: () => 'att-1',
        clock: () => now,
      );

      final result = await useCaseWithFailingRepo.execute(buildInput());

      expect(result.isSuccess, isFalse);
      // File should be cleaned up - check attachments subdirectory
      final attachmentsDir = Directory('${tempDir.path}/attachments');
      if (await attachmentsDir.exists()) {
        final files = await attachmentsDir.list().toList();
        expect(files.isEmpty, isTrue);
      }
    });

    test('returns validation error for invalid input', () async {
      final result = await useCase.execute(
        buildInput(referenceId: ''),
      );

      expect(result.isSuccess, isFalse);
      expect(result.error, isNotNull);
    });

    test('trims reference id', () async {
      final result = await useCase.execute(
        buildInput(referenceId: '  sale-1  '),
      );

      expect(result.isSuccess, isTrue);
      expect(result.data!.referenceId, 'sale-1');
    });

    test('handles storage exceptions', () async {
      final failingStorage = _FailingAttachmentStorage();
      final useCaseWithFailingStorage = CreateAttachmentUseCase(
        repository,
        failingStorage,
        validator,
        idGenerator: () => 'att-1',
        clock: () => now,
      );

      final result = await useCaseWithFailingStorage.execute(buildInput());

      expect(result.isSuccess, isFalse);
      expect(result.error, isNotNull);
    });
  });

  group('GetAttachmentsForReferenceUseCase', () {
    late InMemoryAttachmentRepository repository;
    late GetAttachmentsForReferenceUseCase useCase;

    setUp(() {
      repository = InMemoryAttachmentRepository();
      useCase = GetAttachmentsForReferenceUseCase(repository);
    });

    test('returns attachments for reference', () async {
      final attachment1 = Attachment(
        id: 'att-1',
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
        filePath: '/path/to/file1.jpg',
        fileName: 'file1.jpg',
        fileSizeBytes: 1024,
        mimeType: 'image/jpeg',
        createdAt: DateTime.utc(2025, 11, 24),
      );
      final attachment2 = Attachment(
        id: 'att-2',
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
        filePath: '/path/to/file2.jpg',
        fileName: 'file2.jpg',
        fileSizeBytes: 2048,
        mimeType: 'image/jpeg',
        createdAt: DateTime.utc(2025, 11, 24),
      );

      await repository.create(attachment1);
      await repository.create(attachment2);

      final result = await useCase.execute(
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
      );

      expect(result.isSuccess, isTrue);
      expect(result.data!.length, 2);
      expect(
        result.data!.map((a) => a.id).toList(),
        containsAll(['att-1', 'att-2']),
      );
    });

    test('returns empty list when no attachments exist', () async {
      final result = await useCase.execute(
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
      );

      expect(result.isSuccess, isTrue);
      expect(result.data!.isEmpty, isTrue);
    });

    test('rejects empty reference id', () async {
      final result = await useCase.execute(
        referenceType: AttachmentReferenceType.sale,
        referenceId: '',
      );

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Reference id'));
    });

    test('trims reference id', () async {
      final attachment = Attachment(
        id: 'att-1',
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
        filePath: '/path/to/file.jpg',
        fileName: 'file.jpg',
        fileSizeBytes: 1024,
        mimeType: 'image/jpeg',
        createdAt: DateTime.utc(2025, 11, 24),
      );
      await repository.create(attachment);

      final result = await useCase.execute(
        referenceType: AttachmentReferenceType.sale,
        referenceId: '  sale-1  ',
      );

      expect(result.isSuccess, isTrue);
      expect(result.data!.length, 1);
    });
  });

  group('DeleteAttachmentUseCase', () {
    late InMemoryAttachmentRepository repository;
    late AttachmentFileStorage storage;
    late DeleteAttachmentUseCase useCase;
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('venuebook-test');
      repository = InMemoryAttachmentRepository();
      storage = AttachmentFileStorage(
        documentsDirectoryProvider: () async => tempDir,
      );
      useCase = DeleteAttachmentUseCase(repository, storage);
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    test('deletes attachment and file', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);
      final storedFile = await storage.save(
        data: bytes,
        originalFileName: 'test.jpg',
        mimeType: 'image/jpeg',
      );

      final attachment = Attachment(
        id: 'att-1',
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
        filePath: storedFile.filePath,
        fileName: storedFile.fileName,
        fileSizeBytes: storedFile.fileSizeBytes,
        mimeType: storedFile.mimeType,
        createdAt: DateTime.utc(2025, 11, 24),
      );
      await repository.create(attachment);

      final file = File(storedFile.filePath);
      expect(await file.exists(), isTrue);

      final result = await useCase.execute('att-1');

      expect(result.isSuccess, isTrue);
      expect(await repository.findById('att-1'), isNull);
      expect(await file.exists(), isFalse);
    });

    test('returns error when attachment not found', () async {
      final result = await useCase.execute('non-existent');

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('not found'));
    });
  });

  group('DeleteAttachmentsForReferenceUseCase', () {
    late InMemoryAttachmentRepository repository;
    late AttachmentFileStorage storage;
    late DeleteAttachmentsForReferenceUseCase useCase;
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('venuebook-test');
      repository = InMemoryAttachmentRepository();
      storage = AttachmentFileStorage(
        documentsDirectoryProvider: () async => tempDir,
      );
      useCase = DeleteAttachmentsForReferenceUseCase(repository, storage);
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    test('deletes all attachments for reference', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);
      final storedFile1 = await storage.save(
        data: bytes,
        originalFileName: 'test1.jpg',
        mimeType: 'image/jpeg',
      );
      final storedFile2 = await storage.save(
        data: bytes,
        originalFileName: 'test2.jpg',
        mimeType: 'image/jpeg',
      );

      final attachment1 = Attachment(
        id: 'att-1',
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
        filePath: storedFile1.filePath,
        fileName: storedFile1.fileName,
        fileSizeBytes: storedFile1.fileSizeBytes,
        mimeType: storedFile1.mimeType,
        createdAt: DateTime.utc(2025, 11, 24),
      );
      final attachment2 = Attachment(
        id: 'att-2',
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
        filePath: storedFile2.filePath,
        fileName: storedFile2.fileName,
        fileSizeBytes: storedFile2.fileSizeBytes,
        mimeType: storedFile2.mimeType,
        createdAt: DateTime.utc(2025, 11, 24),
      );

      await repository.create(attachment1);
      await repository.create(attachment2);

      await useCase.execute(
        referenceType: AttachmentReferenceType.sale,
        referenceId: 'sale-1',
      );

      expect(await repository.findById('att-1'), isNull);
      expect(await repository.findById('att-2'), isNull);
      expect(await File(storedFile1.filePath).exists(), isFalse);
      expect(await File(storedFile2.filePath).exists(), isFalse);
    });

    test('does nothing when reference id is empty', () async {
      await useCase.execute(
        referenceType: AttachmentReferenceType.sale,
        referenceId: '',
      );
      // Should not throw
    });
  });
}

class _FailingAttachmentRepository implements AttachmentRepository {
  @override
  Future<Attachment> create(Attachment attachment) async {
    throw Exception('Repository failure');
  }

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> deleteForReference({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  }) async {}

  @override
  Future<List<Attachment>> fetchForReference({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  }) async {
    return [];
  }

  @override
  Future<Attachment?> findById(String id) async {
    return null;
  }
}

class _FailingAttachmentStorage extends AttachmentFileStorage {
  _FailingAttachmentStorage()
      : super(
          documentsDirectoryProvider: () async =>
              Directory.systemTemp.createTemp('venuebook-fail'),
        );

  @override
  Future<StoredAttachmentFile> save({
    required Uint8List data,
    required String originalFileName,
    required String mimeType,
  }) async {
    throw AttachmentStorageException('Storage failure');
  }
}

