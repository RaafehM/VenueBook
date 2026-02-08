import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/domain/repositories/attachment_repository.dart';

const _attachmentsTable = 'attachments';

class SqliteAttachmentRepository implements AttachmentRepository {
  SqliteAttachmentRepository(this._database);

  final Database _database;

  @override
  Future<Attachment> create(Attachment attachment) async {
    await _database.insert(
      _attachmentsTable,
      _toRow(attachment),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return attachment;
  }

  @override
  Future<Attachment?> findById(String id) async {
    final rows = await _database.query(
      _attachmentsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _mapAttachment(rows.first);
  }

  @override
  Future<List<Attachment>> fetchForReference({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  }) async {
    final rows = await _database.query(
      _attachmentsTable,
      where: 'reference_type = ? AND reference_id = ?',
      whereArgs: [referenceType.storageValue, referenceId],
      orderBy: 'created_at DESC',
    );
    return rows.map(_mapAttachment).toList(growable: false);
  }

  @override
  Future<void> delete(String id) async {
    await _database.delete(_attachmentsTable, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteForReference({
    required AttachmentReferenceType referenceType,
    required String referenceId,
  }) {
    return _database.delete(
      _attachmentsTable,
      where: 'reference_type = ? AND reference_id = ?',
      whereArgs: [referenceType.storageValue, referenceId],
    );
  }

  Map<String, Object?> _toRow(Attachment attachment) {
    return {
      'id': attachment.id,
      'reference_type': attachment.referenceType.storageValue,
      'reference_id': attachment.referenceId,
      'file_path': attachment.filePath,
      'file_name': attachment.fileName,
      'file_size': attachment.fileSizeBytes,
      'mime_type': attachment.mimeType,
      'created_at': attachment.createdAt.toUtc().toIso8601String(),
    };
  }

  Attachment _mapAttachment(Map<String, Object?> row) {
    return Attachment(
      id: row['id'] as String,
      referenceType: AttachmentReferenceTypeX.fromStorageValue(
        row['reference_type'] as String,
      ),
      referenceId: row['reference_id'] as String,
      filePath: row['file_path'] as String,
      fileName: row['file_name'] as String,
      fileSizeBytes: (row['file_size'] as num).toInt(),
      mimeType: row['mime_type'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}

