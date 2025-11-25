import 'dart:typed_data';

import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/domain/repositories/attachment_repository.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';

typedef _IdGenerator = String Function();
typedef _Clock = DateTime Function();

class AttachmentFileInput {
  AttachmentFileInput({
    required this.referenceType,
    required this.referenceId,
    required this.originalFileName,
    required this.mimeType,
    required this.bytes,
  });

  final AttachmentReferenceType referenceType;
  final String referenceId;
  final String originalFileName;
  final String mimeType;
  final Uint8List bytes;
}

class AttachmentValidationService {
  UseCaseResult<void> validate(AttachmentFileInput input) {
    final trimmedReference = input.referenceId.trim();
    if (trimmedReference.isEmpty) {
      return UseCaseResult.failure('Reference id is required.');
    }
    if (input.originalFileName.trim().isEmpty) {
      return UseCaseResult.failure('File name cannot be empty.');
    }
    if (input.bytes.isEmpty) {
      return UseCaseResult.failure('File data cannot be empty.');
    }
    if (!_isSupportedMimeType(input.mimeType)) {
      return UseCaseResult.failure('Unsupported file type.');
    }
    return UseCaseResult.success(null);
  }

  bool _isSupportedMimeType(String mimeType) {
    final lower = mimeType.toLowerCase();
    return lower.startsWith('image/') || lower == 'application/pdf';
  }
}

class CreateAttachmentUseCase {
  CreateAttachmentUseCase(
    this._repository,
    this._storage,
    this._validator, {
    _IdGenerator? idGenerator,
    _Clock? clock,
  })  : _idGenerator = idGenerator ?? const Uuid().v4,
        _clock = clock ?? (() => DateTime.now().toUtc());

  final AttachmentRepository _repository;
  final AttachmentFileStorage _storage;
  final AttachmentValidationService _validator;
  final _IdGenerator _idGenerator;
  final _Clock _clock;

  Future<UseCaseResult<Attachment>> execute(AttachmentFileInput input) async {
    final validation = _validator.validate(input);
    if (!validation.isSuccess) {
      return UseCaseResult.failure(validation.error!);
    }

    try {
      final storedFile = await _storage.save(
        data: input.bytes,
        originalFileName: input.originalFileName,
        mimeType: input.mimeType,
      );

      final attachment = Attachment(
        id: _idGenerator(),
        referenceType: input.referenceType,
        referenceId: input.referenceId.trim(),
        filePath: storedFile.filePath,
        fileName: storedFile.fileName,
        fileSizeBytes: storedFile.fileSizeBytes,
        mimeType: storedFile.mimeType,
        createdAt: _clock(),
      );

      try {
        await _repository.create(attachment);
      } catch (error) {
        await _storage.delete(storedFile.filePath);
        rethrow;
      }

      return UseCaseResult.success(attachment);
    } on AttachmentStorageException catch (error) {
      return UseCaseResult.failure(error.message);
    } catch (_) {
      return UseCaseResult.failure('Failed to save attachment.');
    }
  }
}

class GetAttachmentsForReferenceUseCase {
  GetAttachmentsForReferenceUseCase(this._repository);

  final AttachmentRepository _repository;

  Future<UseCaseResult<List<Attachment>>> execute({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  }) async {
    final trimmed = referenceId.trim();
    if (trimmed.isEmpty) {
      return UseCaseResult.failure('Reference id is required.');
    }
    final attachments = await _repository.fetchForReference(
      referenceType: referenceType,
      referenceId: trimmed,
    );
    return UseCaseResult.success(attachments);
  }
}

class DeleteAttachmentUseCase {
  DeleteAttachmentUseCase(this._repository, this._storage);

  final AttachmentRepository _repository;
  final AttachmentFileStorage _storage;

  Future<UseCaseResult<void>> execute(String attachmentId) async {
    final existing = await _repository.findById(attachmentId);
    if (existing == null) {
      return UseCaseResult.failure('Attachment not found.');
    }
    await _repository.delete(attachmentId);
    await _storage.delete(existing.filePath);
    return UseCaseResult.success(null);
  }
}

class DeleteAttachmentsForReferenceUseCase {
  DeleteAttachmentsForReferenceUseCase(this._repository, this._storage);

  final AttachmentRepository _repository;
  final AttachmentFileStorage _storage;

  Future<void> execute({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  }) async {
    final trimmed = referenceId.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final attachments = await _repository.fetchForReference(
      referenceType: referenceType,
      referenceId: trimmed,
    );
    await _repository.deleteForReference(
      referenceType: referenceType,
      referenceId: trimmed,
    );
    for (final attachment in attachments) {
      await _storage.delete(attachment.filePath);
    }
  }
}

