import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';

void main() {
  group('AttachmentFileStorage', () {
    late Directory tempDir;
    late AttachmentFileStorage storage;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('venuebook-attachments');
      storage = AttachmentFileStorage(
        documentsDirectoryProvider: () async => tempDir,
        nowProvider: () => DateTime.utc(2025, 11, 24, 12, 0),
      );
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    Uint8List createTestBytes({int length = 100}) {
      return Uint8List.fromList(List.generate(length, (i) => i % 256));
    }

    test('save creates file in attachments directory', () async {
      final bytes = createTestBytes();
      final result = await storage.save(
        data: bytes,
        originalFileName: 'test.jpg',
        mimeType: 'image/jpeg',
      );

      expect(result.filePath, contains('attachments'));
      expect(result.fileName, isNotEmpty);
      expect(result.fileSizeBytes, bytes.length);
      expect(result.mimeType, 'image/jpeg');

      final file = File(result.filePath);
      expect(await file.exists(), isTrue);
      expect(await file.readAsBytes(), bytes);
    });

    test('save sanitizes file name', () async {
      final bytes = createTestBytes();
      final result = await storage.save(
        data: bytes,
        originalFileName: '../../invalid/path/file.jpg',
        mimeType: 'image/jpeg',
      );

      expect(result.fileName, isNot(contains('../')));
      expect(result.fileName, contains('file'));
      expect(result.fileName, contains('.jpg'));
    });

    test('save creates unique file names', () async {
      final bytes = createTestBytes();
      var timestamp = DateTime.utc(2025, 11, 24, 12, 0).millisecondsSinceEpoch;
      final storageWithIncrementingTime = AttachmentFileStorage(
        documentsDirectoryProvider: () async => tempDir,
        nowProvider: () {
          final now = DateTime.fromMillisecondsSinceEpoch(timestamp);
          timestamp += 1000; // Increment by 1 second
          return now;
        },
      );
      final result1 = await storageWithIncrementingTime.save(
        data: bytes,
        originalFileName: 'test.jpg',
        mimeType: 'image/jpeg',
      );
      final result2 = await storageWithIncrementingTime.save(
        data: bytes,
        originalFileName: 'test.jpg',
        mimeType: 'image/jpeg',
      );

      expect(result1.fileName, isNot(result2.fileName));
      expect(result1.filePath, isNot(result2.filePath));
    });

    test('save includes timestamp in file name', () async {
      final bytes = createTestBytes();
      final fixedNow = DateTime.utc(2025, 11, 24, 12, 0);
      final storageWithFixedTime = AttachmentFileStorage(
        documentsDirectoryProvider: () async => tempDir,
        nowProvider: () => fixedNow,
      );
      final result = await storageWithFixedTime.save(
        data: bytes,
        originalFileName: 'test.jpg',
        mimeType: 'image/jpeg',
      );

      expect(result.fileName, contains('${fixedNow.millisecondsSinceEpoch}'));
    });

    test('save handles empty file name', () async {
      final bytes = createTestBytes();
      final result = await storage.save(
        data: bytes,
        originalFileName: '',
        mimeType: 'image/jpeg',
      );

      expect(result.fileName, contains('attachment'));
    });

    test('save throws when file exceeds max size after compression', () async {
      final largeBytes = Uint8List(Attachment.maxFileSizeBytes + 1);
      expect(
        () => storage.save(
          data: largeBytes,
          originalFileName: 'large.jpg',
          mimeType: 'image/jpeg',
        ),
        throwsA(isA<AttachmentStorageException>()),
      );
    });

    test('resolve returns file when it exists', () async {
      final bytes = createTestBytes();
      final result = await storage.save(
        data: bytes,
        originalFileName: 'test.jpg',
        mimeType: 'image/jpeg',
      );

      final file = await storage.resolve(result.filePath);
      expect(file, isNotNull);
      expect(await file!.readAsBytes(), bytes);
    });

    test('resolve returns null when file does not exist', () async {
      final file = await storage.resolve('/non/existent/path.jpg');
      expect(file, isNull);
    });

    test('delete removes file', () async {
      final bytes = createTestBytes();
      final result = await storage.save(
        data: bytes,
        originalFileName: 'test.jpg',
        mimeType: 'image/jpeg',
      );

      final file = File(result.filePath);
      expect(await file.exists(), isTrue);

      await storage.delete(result.filePath);
      expect(await file.exists(), isFalse);
    });

    test('delete is idempotent', () async {
      await storage.delete('/non/existent/path.jpg');
      // Should not throw
    });

    test('save handles PDF files without compression', () async {
      final pdfBytes = createTestBytes(length: 5000);
      final result = await storage.save(
        data: pdfBytes,
        originalFileName: 'document.pdf',
        mimeType: 'application/pdf',
      );

      expect(result.mimeType, 'application/pdf');
      expect(result.fileSizeBytes, pdfBytes.length);

      final file = File(result.filePath);
      final storedBytes = await file.readAsBytes();
      expect(storedBytes.length, pdfBytes.length);
    });

    test('save creates attachments directory if it does not exist', () async {
      final newTempDir = await Directory.systemTemp.createTemp('venuebook-new');
      final newStorage = AttachmentFileStorage(
        documentsDirectoryProvider: () async => newTempDir,
      );

      final bytes = createTestBytes();
      await newStorage.save(
        data: bytes,
        originalFileName: 'test.jpg',
        mimeType: 'image/jpeg',
      );

      final attachmentsDir = Directory(
        '${newTempDir.path}/attachments',
      );
      expect(await attachmentsDir.exists(), isTrue);

      await newTempDir.delete(recursive: true);
    });
  });

  group('AttachmentStorageException', () {
    test('toString includes message and cause', () {
      final exception = AttachmentStorageException(
        'Test error',
        'Cause details',
      );
      expect(exception.toString(), contains('Test error'));
      expect(exception.toString(), contains('Cause details'));
    });

    test('toString works without cause', () {
      final exception = AttachmentStorageException('Test error');
      expect(exception.toString(), contains('Test error'));
    });
  });
}

