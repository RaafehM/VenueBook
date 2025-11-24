import 'package:meta/meta.dart';

/// Represents a single backup artifact tracked by the application.
///
/// The entity mirrors the `backups` SQLite table and is referenced by
/// application use cases as part of the backup/restore workflow defined in:
/// - docs/hub/development/phase-1-mvp.md (Feature 10)
/// - docs/hub/overview/tech_specs.md#59-data-management
@immutable
class BackupRecord {
  const BackupRecord({
    required this.id,
    required this.backupPath,
    required this.backupDate,
    required this.fileSize,
    this.backupType = 'manual',
  });

  final String id;
  final String backupPath;
  final DateTime backupDate;
  final int fileSize;
  final String backupType;

  BackupRecord copyWith({
    String? id,
    String? backupPath,
    DateTime? backupDate,
    int? fileSize,
    String? backupType,
  }) {
    return BackupRecord(
      id: id ?? this.id,
      backupPath: backupPath ?? this.backupPath,
      backupDate: backupDate ?? this.backupDate,
      fileSize: fileSize ?? this.fileSize,
      backupType: backupType ?? this.backupType,
    );
  }
}
