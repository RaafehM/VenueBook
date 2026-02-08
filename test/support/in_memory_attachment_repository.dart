import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/domain/repositories/attachment_repository.dart';

class InMemoryAttachmentRepository implements AttachmentRepository {
  final _attachments = <String, Attachment>{};

  @override
  Future<Attachment> create(Attachment attachment) async {
    _attachments[attachment.id] = attachment;
    return attachment;
  }

  @override
  Future<Attachment?> findById(String id) async {
    return _attachments[id];
  }

  @override
  Future<List<Attachment>> fetchForReference({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  }) async {
    return _attachments.values
        .where(
          (attachment) =>
              attachment.referenceType == referenceType &&
              attachment.referenceId == referenceId,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> delete(String id) async {
    _attachments.remove(id);
  }

  @override
  Future<void> deleteForReference({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  }) async {
    _attachments.removeWhere(
      (id, attachment) =>
          attachment.referenceType == referenceType &&
          attachment.referenceId == referenceId,
    );
  }
}

