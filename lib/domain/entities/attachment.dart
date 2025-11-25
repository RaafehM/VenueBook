/// Domain representation of a file/photo attached to a sale or expense.
///
/// References:
/// - `docs/hub/development/phase-2-enhanced.md#2-attachment-support-photosreceipts`
/// - `docs/hub/overview/tech_specs.md#section-7-storage`
class Attachment {
  Attachment({
    required this.id,
    required AttachmentReferenceType referenceType,
    required String referenceId,
    required String filePath,
    required String fileName,
    required int fileSizeBytes,
    String? mimeType,
    required DateTime createdAt,
  })  : referenceType = referenceType,
        referenceId = referenceId.trim(),
        filePath = filePath.trim(),
        fileName = fileName.trim(),
        fileSizeBytes = fileSizeBytes,
        mimeType = mimeType?.trim(),
        createdAt = createdAt.toUtc() {
    _validateId(id);
    _validateReferenceId(this.referenceId);
    _validateFilePath(this.filePath);
    _validateFileName(this.fileName);
    _validateFileSize(fileSizeBytes);
  }

  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5MB limit

  final String id;
  final AttachmentReferenceType referenceType;
  final String referenceId;
  final String filePath;
  final String fileName;
  final int fileSizeBytes;
  final String? mimeType;
  final DateTime createdAt;

  Attachment copyWith({
    AttachmentReferenceType? referenceType,
    String? referenceId,
    String? filePath,
    String? fileName,
    int? fileSizeBytes,
    String? mimeType,
    DateTime? createdAt,
  }) {
    return Attachment(
      id: id,
      referenceType: referenceType ?? this.referenceType,
      referenceId: referenceId ?? this.referenceId,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      mimeType: mimeType ?? this.mimeType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('Attachment.id cannot be empty');
    }
  }

  static void _validateReferenceId(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Attachment.referenceId cannot be empty');
    }
  }

  static void _validateFilePath(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Attachment.filePath cannot be empty');
    }
  }

  static void _validateFileName(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Attachment.fileName cannot be empty');
    }
  }

  static void _validateFileSize(int bytes) {
    if (bytes <= 0) {
      throw ArgumentError('Attachment.fileSizeBytes must be positive');
    }
    if (bytes > maxFileSizeBytes) {
      throw ArgumentError('Attachment exceeds 5MB limit');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Attachment && runtimeType == other.runtimeType && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

enum AttachmentReferenceType { sale, expense }

extension AttachmentReferenceTypeX on AttachmentReferenceType {
  String get storageValue {
    switch (this) {
      case AttachmentReferenceType.sale:
        return 'sale';
      case AttachmentReferenceType.expense:
        return 'expense';
    }
  }

  static AttachmentReferenceType fromStorageValue(String value) {
    switch (value.toLowerCase()) {
      case 'sale':
        return AttachmentReferenceType.sale;
      case 'expense':
        return AttachmentReferenceType.expense;
      default:
        throw ArgumentError('Unsupported attachment reference type: $value');
    }
  }
}
