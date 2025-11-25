import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/attachment/attachment_use_cases.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/domain/repositories/attachment_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_attachment_repository.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';

import 'location_providers.dart';

final attachmentRepositoryProvider = Provider<AttachmentRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteAttachmentRepository(database);
});

final attachmentStorageProvider = Provider<AttachmentFileStorage>((_) {
  return AttachmentFileStorage();
});

final attachmentValidationProvider =
    Provider<AttachmentValidationService>((_) {
      return AttachmentValidationService();
    });

final createAttachmentUseCaseProvider = Provider<CreateAttachmentUseCase>((ref) {
  return CreateAttachmentUseCase(
    ref.watch(attachmentRepositoryProvider),
    ref.watch(attachmentStorageProvider),
    ref.watch(attachmentValidationProvider),
  );
});

final getAttachmentsForReferenceUseCaseProvider =
    Provider<GetAttachmentsForReferenceUseCase>((ref) {
      return GetAttachmentsForReferenceUseCase(
        ref.watch(attachmentRepositoryProvider),
      );
    });

final deleteAttachmentUseCaseProvider = Provider<DeleteAttachmentUseCase>((ref) {
  return DeleteAttachmentUseCase(
    ref.watch(attachmentRepositoryProvider),
    ref.watch(attachmentStorageProvider),
  );
});

final deleteAttachmentsForReferenceUseCaseProvider =
    Provider<DeleteAttachmentsForReferenceUseCase>((ref) {
      return DeleteAttachmentsForReferenceUseCase(
        ref.watch(attachmentRepositoryProvider),
        ref.watch(attachmentStorageProvider),
      );
    });

class AttachmentReferenceArgs {
  const AttachmentReferenceArgs({
    required this.type,
    required this.referenceId,
  });

  final AttachmentReferenceType type;
  final String referenceId;
}

final attachmentsForReferenceProvider = FutureProvider.autoDispose
    .family<List<Attachment>, AttachmentReferenceArgs>((ref, args) async {
      final result = await ref
          .watch(getAttachmentsForReferenceUseCaseProvider)
          .execute(
            referenceType: args.type,
            referenceId: args.referenceId,
          );
      if (!result.isSuccess || result.data == null) {
        throw Exception(result.error ?? 'Failed to load attachments');
      }
      return result.data!;
    });

