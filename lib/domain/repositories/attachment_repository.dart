import 'package:venuebook/domain/entities/attachment.dart';

/// Contract for persisting and querying attachments linked to sales/expenses.
abstract class AttachmentRepository {
  Future<Attachment> create(Attachment attachment);

  Future<Attachment?> findById(String id);

  Future<List<Attachment>> fetchForReference({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  });

  Future<void> delete(String id);

  Future<void> deleteForReference({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  });
}

