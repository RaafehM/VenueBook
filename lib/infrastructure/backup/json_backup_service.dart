import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:venuebook/application/services/backup_service.dart';

typedef DirectoryProvider = Future<Directory> Function();

class BackupException implements Exception {
  BackupException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'BackupException($message, cause: $cause)';
}

class JsonBackupService implements BackupService {
  JsonBackupService({
    required this.database,
    DirectoryProvider? documentsDirectoryProvider,
    DateTime Function()? nowProvider,
    String Function()? deviceIdProvider,
  }) : _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _nowProvider = nowProvider ?? DateTime.now,
       _deviceIdProvider = deviceIdProvider ?? _defaultDeviceId;

  final Database database;
  final DirectoryProvider _documentsDirectoryProvider;
  final DateTime Function() _nowProvider;
  final String Function() _deviceIdProvider;

  static const _exportTables = <String>[
    'locations',
    'ownership_shares',
    'sales_categories',
    'sales',
    'expense_types',
    'expenses',
    'account_owners',
    'owner_withdrawals',
    'missed_day_notifications',
    'app_settings',
    'backups',
    'attachments',
  ];

  static const _deleteOrder = <String>[
    'attachments',
    'missed_day_notifications',
    'owner_withdrawals',
    'expenses',
    'sales',
    'ownership_shares',
    'account_owners',
    'sales_categories',
    'expense_types',
    'locations',
    'app_settings',
    'backups',
  ];

  @override
  Future<BackupSummary> createBackup({String backupType = 'manual'}) async {
    try {
      final directory = await _ensureBackupDirectory();
      final timestamp = _nowProvider().toUtc();
      final safeTimestamp = timestamp
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final file = File(
        p.join(directory.path, 'venuebook-backup-$safeTimestamp.json'),
      );

      final data = await _exportData();
      final totalRecords = data.values.fold<int>(
        0,
        (sum, rows) => sum + rows.length,
      );

      final metadata = <String, dynamic>{
        'version': 1,
        'format': 'venuebook-json',
        'exported_at': timestamp.toIso8601String(),
        'device_id': _deviceIdProvider(),
        'total_records': totalRecords,
        'backup_type': backupType,
      };

      final payload = {'metadata': metadata, 'data': data};
      await file.writeAsString(jsonEncode(payload));
      final fileSize = await file.length();

      return BackupSummary(
        filePath: file.path,
        fileSize: fileSize,
        createdAt: timestamp,
        metadata: metadata,
      );
    } catch (error) {
      throw BackupException('Failed to create backup file', error);
    }
  }

  @override
  Future<void> deleteBackupFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort deletion; swallow errors to keep UX simple.
    }
  }

  @override
  Future<void> restoreFromFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw BackupException('Backup file not found');
    }

    try {
      final content = await file.readAsString();
      final decoded = jsonDecode(content) as Map<String, dynamic>;
      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        throw BackupException('Invalid backup file structure');
      }

      await database.transaction((txn) async {
        await _clearExistingData(txn);
        await _importData(txn, data);
      });
    } catch (error) {
      if (error is BackupException) {
        rethrow;
      }
      throw BackupException('Failed to restore from backup', error);
    }
  }

  @override
  Future<String> ensureBackupDirectory() async {
    final root = await _documentsDirectoryProvider();
    final directory = Directory(p.join(root.path, 'backups'));
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory.path;
  }

  @override
  Future<List<String>> scanBackupDirectory() async {
    try {
      final backupDirPath = await ensureBackupDirectory();
      final backupDir = Directory(backupDirPath);
      
      if (!await backupDir.exists()) {
        return [];
      }

      final files = backupDir.listSync();
      final backupFiles = <String>[];

      for (final file in files) {
        if (file is! File) {
          continue;
        }

        final fileName = p.basename(file.path);
        // Check if it matches the JSON backup naming pattern
        if (!fileName.startsWith('venuebook-backup-') || !fileName.endsWith('.json')) {
          continue;
        }

        // Validate it's valid JSON with backup structure
        try {
          final content = await file.readAsString();
          final decoded = jsonDecode(content) as Map<String, dynamic>;
          if (decoded.containsKey('metadata') && decoded.containsKey('data')) {
            backupFiles.add(file.path);
          }
        } catch (_) {
          // Skip invalid files
          continue;
        }
      }

      // Sort by modification time (newest first)
      backupFiles.sort((a, b) {
        final fileA = File(a);
        final fileB = File(b);
        final statA = fileA.statSync();
        final statB = fileB.statSync();
        return statB.modified.compareTo(statA.modified);
      });

      return backupFiles;
    } catch (_) {
      // Return empty list on error
      return [];
    }
  }

  Future<Directory> _ensureBackupDirectory() async {
    final root = await _documentsDirectoryProvider();
    final directory = Directory(p.join(root.path, 'backups'));
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<Map<String, List<Map<String, dynamic>>>> _exportData() async {
    final result = <String, List<Map<String, dynamic>>>{};
    for (final table in _exportTables) {
      final rows = await database.query(table);
      result[table] = rows
          .map((row) => row.map((key, value) => MapEntry(key, value)))
          .toList();
    }
    return result;
  }

  Future<void> _clearExistingData(Transaction txn) async {
    for (final table in _deleteOrder) {
      await txn.delete(table);
    }
  }

  Future<void> _importData(Transaction txn, Map<String, dynamic> data) async {
    for (final table in _exportTables) {
      final rows = data[table];
      if (rows is! List) {
        continue;
      }
      for (final row in rows) {
        if (row is Map) {
          await txn.insert(
            table,
            row.map((key, value) => MapEntry(key as String, value)),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    }
  }

  static String _defaultDeviceId() {
    final os = Platform.operatingSystem;
    String hostname;
    try {
      hostname = Platform.localHostname;
    } catch (_) {
      hostname = 'unknown-host';
    }
    return '$os-$hostname';
  }
}
