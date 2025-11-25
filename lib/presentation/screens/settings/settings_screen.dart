import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/theme_providers.dart';
import 'package:venuebook/domain/entities/backup_record.dart';
import 'package:venuebook/domain/entities/theme_preference.dart';
import 'package:venuebook/presentation/screens/settings/backup_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(backupControllerProvider);
    final controller = ref.read(backupControllerProvider.notifier);
    final themePreference = ref.watch(themeControllerProvider);
    final themeController = ref.read(themeControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings & Maintenance'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.isLoading ? null : controller.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AppearanceCard(
              preference: themePreference,
              onChanged: themeController.setTheme,
            ),
            const SizedBox(height: 24),
            if (state.errorMessage != null)
              _ErrorBanner(
                message: state.errorMessage!,
                onDismissed: controller.dismissError,
              ),
            _BackupHeader(
              latestBackup: state.latestBackup,
              isProcessing: state.isProcessing,
              onCreateBackup: () => _runCreateBackup(context, controller),
              onRestoreFromFile: () =>
                  _promptRestoreFromFile(context, controller),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _BackupList(
                backups: state.backups,
                isBusy: state.isProcessing || state.isLoading,
                onRestore: (record) =>
                    _confirmRestore(context, controller, record),
                onDelete: (record) =>
                    _confirmDelete(context, controller, record),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runCreateBackup(
    BuildContext context,
    BackupController controller,
  ) async {
    final result = await controller.createBackup();
    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Backup created successfully.')),
      );
    } else if (result.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }

  Future<void> _confirmRestore(
    BuildContext context,
    BackupController controller,
    BackupRecord record,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Restore backup'),
            content: Text(
              'Restoring overwrites current data with the selected backup from '
              '${_formatDate(record.backupDate)}. Continue?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Restore'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) {
      return;
    }

    final result = await controller.restoreBackup(backupId: record.id);
    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.')),
      );
    } else if (result.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }

  Future<void> _promptRestoreFromFile(
    BuildContext context,
    BackupController controller,
  ) async {
    final pathController = TextEditingController();
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Restore from file'),
            content: TextField(
              controller: pathController,
              decoration: const InputDecoration(
                labelText: 'JSON backup path',
                hintText: r'/Users/me/Documents/VenueBooks/backups/backup.json',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Restore'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) {
      return;
    }

    final path = pathController.text.trim();
    if (path.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid path.')),
      );
      return;
    }

    final result = await controller.restoreBackup(filePath: path);
    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      messenger.showSnackBar(
        SnackBar(content: Text('Backup restored from "$path".')),
      );
    } else if (result.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BackupController controller,
    BackupRecord record,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete backup'),
            content: Text(
              'Delete the backup created on ${_formatDate(record.backupDate)}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) {
      return;
    }

    final result = await controller.deleteBackup(record.id);
    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      messenger.showSnackBar(const SnackBar(content: Text('Backup deleted.')));
    } else if (result.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }
}

class _BackupHeader extends StatelessWidget {
  const _BackupHeader({
    required this.latestBackup,
    required this.isProcessing,
    required this.onCreateBackup,
    required this.onRestoreFromFile,
  });

  final BackupRecord? latestBackup;
  final bool isProcessing;
  final VoidCallback onCreateBackup;
  final VoidCallback onRestoreFromFile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lastBackupText = latestBackup == null
        ? 'No backups yet'
        : '${_formatDate(latestBackup!.backupDate)} · '
              '${_formatFileSize(latestBackup!.fileSize)} (${latestBackup!.backupType})';

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Local backups', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Last backup: $lastBackupText',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Backups are stored inside the application documents folder '
                    'under a "backups" directory.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.backup),
                  label: const Text('Create backup'),
                  onPressed: isProcessing ? null : onCreateBackup,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Restore from file'),
                  onPressed: isProcessing ? null : onRestoreFromFile,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BackupList extends StatelessWidget {
  const _BackupList({
    required this.backups,
    required this.isBusy,
    required this.onRestore,
    required this.onDelete,
  });

  final List<BackupRecord> backups;
  final bool isBusy;
  final ValueChanged<BackupRecord> onRestore;
  final ValueChanged<BackupRecord> onDelete;

  @override
  Widget build(BuildContext context) {
    if (backups.isEmpty) {
      return const Center(
        child: Text('No backups yet. Create one to get started.'),
      );
    }

    return ListView.separated(
      itemCount: backups.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final record = backups[index];
        return ListTile(
          leading: const Icon(Icons.insert_drive_file_outlined),
          title: Text(_formatDate(record.backupDate)),
          subtitle: Text(
            '${_formatFileSize(record.fileSize)} • ${record.backupType} • '
            '${record.backupPath}',
          ),
          trailing: Wrap(
            spacing: 8,
            children: [
              IconButton(
                tooltip: 'Restore',
                onPressed: isBusy ? null : () => onRestore(record),
                icon: const Icon(Icons.settings_backup_restore),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: isBusy ? null : () => onDelete(record),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismissed});

  final String message;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
          IconButton(
            onPressed: onDismissed,
            icon: Icon(Icons.close, color: scheme.onErrorContainer),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.preference, required this.onChanged});

  final ThemePreference preference;
  final ValueChanged<ThemePreference> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Appearance',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SegmentedButton<ThemePreference>(
              segments: const [
                ButtonSegment(
                  value: ThemePreference.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode),
                ),
                ButtonSegment(
                  value: ThemePreference.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode),
                ),
              ],
              selected: {preference},
              onSelectionChanged: (selection) {
                onChanged(selection.first);
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime value) {
  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.year}-$month-$day $hour:$minute';
}

String _formatFileSize(int bytes) {
  if (bytes <= 0) {
    return '0 B';
  }
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var size = bytes.toDouble();
  var unitIndex = 0;
  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex++;
  }
  return '${size.toStringAsFixed(unitIndex == 0 ? 0 : 1)} ${units[unitIndex]}';
}
