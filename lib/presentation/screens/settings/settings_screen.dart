import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/controllers/notification_settings_controller.dart';
import 'package:venuebook/application/controllers/sync_controller.dart';
import 'package:venuebook/application/providers/notification_settings_providers.dart';
import 'package:venuebook/application/providers/sync_providers.dart';
import 'package:venuebook/application/providers/theme_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/backup_record.dart';
import 'package:venuebook/domain/entities/missed_day_notification_settings.dart';
import 'package:venuebook/domain/entities/theme_preference.dart';
import 'package:venuebook/infrastructure/sync/drive_remote_data_source.dart';
import 'package:venuebook/infrastructure/sync/drive_sync_service.dart';
import 'package:venuebook/presentation/screens/expense_types/expense_type_management_screen.dart';
import 'package:venuebook/presentation/screens/sales_categories/sales_category_management_screen.dart';
import 'package:file_selector/file_selector.dart';
import 'package:venuebook/presentation/screens/settings/backup_controller.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(backupControllerProvider);
    final controller = ref.read(backupControllerProvider.notifier);
    final themePreference = ref.watch(themeControllerProvider);
    final themeController = ref.read(themeControllerProvider.notifier);
    final notificationSettingsState = ref.watch(
      notificationSettingsControllerProvider,
    );
    final notificationSettingsController = ref.read(
      notificationSettingsControllerProvider.notifier,
    );
    final syncState = ref.watch(syncControllerProvider);
    final syncController = ref.read(syncControllerProvider.notifier);

    final isMobile = PlatformUtils.isMobilePlatform();
    final drawerScope = ShellDrawerScope.maybeOf(context);
    final showDrawerButton = isMobile && drawerScope != null;

    final paddingValue = isMobile ? 12.0 : 24.0;

    return Scaffold(
      appBar: AppBar(
        leading: showDrawerButton
            ? IconButton(
                icon: const Icon(Icons.menu),
                tooltip: 'Open navigation',
                onPressed: drawerScope.openDrawer,
              )
            : null,
        title: const Text('Settings & Maintenance'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.isLoading ? null : controller.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(paddingValue),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _AppearanceCard(
                  preference: themePreference,
                  onChanged: themeController.setTheme,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(
                child: _ManagementLinksCard(
                  onOpenSalesCategories: () => _openSalesCategories(context),
                  onOpenExpenseTypes: () => _openExpenseTypes(context),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(
                child: _MissedDaySettingsCard(
                  state: notificationSettingsState,
                  controller: notificationSettingsController,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(
                child: _CloudSyncCard(
                  state: syncState,
                  controller: syncController,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              if (state.errorMessage != null)
                SliverToBoxAdapter(
                  child: _ErrorBanner(
                    message: state.errorMessage!,
                    onDismissed: controller.dismissError,
                  ),
                ),
              if (state.errorMessage != null)
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(
                child: _BackupHeader(
                  latestBackup: state.latestBackup,
                  isProcessing: state.isProcessing,
                  onCreateBackup: () => _runCreateBackup(context, controller),
                  onRestoreFromFile: () =>
                      _promptRestoreFromFile(context, controller),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.only(top: 24),
                sliver: SliverFillRemaining(
                  hasScrollBody: true,
                  child: _BackupList(
                    backups: state.backups,
                    isBusy: state.isProcessing || state.isLoading,
                    onRestore: (record) =>
                        _confirmRestore(context, controller, record),
                    onDelete: (record) =>
                        _confirmDelete(context, controller, record),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSalesCategories(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SalesCategoryManagementScreen(),
      ),
    );
  }

  void _openExpenseTypes(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ExpenseTypeManagementScreen(),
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
    final isMobile = PlatformUtils.isMobilePlatform();

    if (isMobile) {
      // Use file picker on mobile
      try {
        final file = await openFile(
          acceptedTypeGroups: [
            const XTypeGroup(
              label: 'Database files',
              extensions: ['db'],
            ),
          ],
        );
        if (file == null) {
          return;
        }

        final result = await controller.restoreBackup(filePath: file.path);
        final messenger = ScaffoldMessenger.of(context);
        if (result.isSuccess) {
          messenger.showSnackBar(
            SnackBar(content: Text('Backup restored from "${file.name}".')),
          );
        } else if (result.error != null) {
          messenger.showSnackBar(SnackBar(content: Text(result.error!)));
        }
      } catch (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick file: $error')),
        );
      }
    } else {
      // Desktop: Use text input dialog
      final pathController = TextEditingController();
      final confirmed =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Restore from file'),
              content: TextField(
                controller: pathController,
                decoration: const InputDecoration(
                  labelText: 'Database backup path',
                  hintText: r'/Users/me/Documents/VenueBooks/backups/backup.db',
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
    final isMobile = PlatformUtils.isMobilePlatform();
    final theme = Theme.of(context);
    final lastBackupText = latestBackup == null
        ? 'No backups yet'
        : '${_formatDate(latestBackup!.backupDate)} · '
              '${_formatFileSize(latestBackup!.fileSize)} (${latestBackup!.backupType})';

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  const SizedBox(height: 16),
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
              )
            : Row(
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

    final isMobile = PlatformUtils.isMobilePlatform();

    return ListView.separated(
      itemCount: backups.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final record = backups[index];
        return ListTile(
          leading: const Icon(Icons.insert_drive_file_outlined),
          title: Text(_formatDate(record.backupDate)),
          subtitle: Text(
            isMobile
                ? '${_formatFileSize(record.fileSize)} • ${record.backupType}'
                : '${_formatFileSize(record.fileSize)} • ${record.backupType} • '
                    '${record.backupPath}',
          ),
          trailing: isMobile
              ? PopupMenuButton(
                  onSelected: (value) {
                    if (value == 'restore') {
                      onRestore(record);
                    } else if (value == 'delete') {
                      onDelete(record);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'restore',
                      enabled: !isBusy,
                      child: const Row(
                        children: [
                          Icon(Icons.settings_backup_restore),
                          SizedBox(width: 8),
                          Text('Restore'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      enabled: !isBusy,
                      child: const Row(
                        children: [
                          Icon(Icons.delete_outline),
                          SizedBox(width: 8),
                          Text('Delete'),
                        ],
                      ),
                    ),
                  ],
                )
              : Wrap(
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
            Text('Appearance', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            SegmentedButton<ThemePreference>(
              segments: const [
                ButtonSegment(
                  value: ThemePreference.system,
                  label: Text('System'),
                  icon: Icon(Icons.brightness_auto),
                ),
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

class _MissedDaySettingsCard extends StatelessWidget {
  const _MissedDaySettingsCard({required this.state, required this.controller});

  final NotificationSettingsState state;
  final NotificationSettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = state.settings;
    final controlsDisabled = state.isLoading || state.isSaving;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Missed day notifications',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Switch.adaptive(
                  value: settings.isEnabled,
                  onChanged: controlsDisabled
                      ? null
                      : (value) =>
                            _runAction(context, controller.setEnabled(value)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Checks recent days for missing sales/expenses and surfaces '
              'reminders on the dashboard.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            if (state.isLoading) const LinearProgressIndicator(),
            if (!state.isLoading) ...[
              _LookbackControl(
                settings: settings,
                disabled: controlsDisabled || !settings.isEnabled,
                onChanged: (days) =>
                    _runAction(context, controller.setLookbackDays(days)),
              ),
              const SizedBox(height: 16),
              _HistoryRangeControl(
                settings: settings,
                disabled: controlsDisabled || !settings.isEnabled,
                onChanged: (days) =>
                    _runAction(context, controller.setHistoryRangeDays(days)),
              ),
              const Divider(height: 32),
              _EntryTypeToggles(
                settings: settings,
                disabled: controlsDisabled || !settings.isEnabled,
                onRequireSalesChanged: (value) =>
                    _runAction(context, controller.setRequireSales(value)),
                onRequireExpensesChanged: (value) =>
                    _runAction(context, controller.setRequireExpenses(value)),
              ),
            ],
            if (state.errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(state.errorMessage!, style: TextStyle(color: scheme.error)),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _runAction(
    BuildContext context,
    Future<UseCaseResult<MissedDayNotificationSettings>> future,
  ) async {
    final result = await future;
    if (!result.isSuccess && result.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }
}

class _ManagementLinksCard extends StatelessWidget {
  const _ManagementLinksCard({
    required this.onOpenSalesCategories,
    required this.onOpenExpenseTypes,
  });

  final VoidCallback onOpenSalesCategories;
  final VoidCallback onOpenExpenseTypes;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Manage Categories',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Configure sales categories and expense types used throughout the app.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: onOpenSalesCategories,
                  icon: const Icon(Icons.category_outlined),
                  label: const Text('Sales Categories'),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenExpenseTypes,
                  icon: const Icon(Icons.money_off_outlined),
                  label: const Text('Expense Types'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LookbackControl extends StatelessWidget {
  const _LookbackControl({
    required this.settings,
    required this.disabled,
    required this.onChanged,
  });

  final MissedDayNotificationSettings settings;
  final bool disabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final divisions =
        MissedDayNotificationSettings.maxLookbackDays -
        MissedDayNotificationSettings.minLookbackDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Lookback window',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text('${settings.lookbackDays} day(s)'),
          ],
        ),
        Slider(
          min: MissedDayNotificationSettings.minLookbackDays.toDouble(),
          max: MissedDayNotificationSettings.maxLookbackDays.toDouble(),
          divisions: divisions,
          value: settings.lookbackDays.toDouble(),
          onChanged: disabled ? null : (value) => onChanged(value.round()),
        ),
      ],
    );
  }
}

class _HistoryRangeControl extends StatelessWidget {
  const _HistoryRangeControl({
    required this.settings,
    required this.disabled,
    required this.onChanged,
  });

  final MissedDayNotificationSettings settings;
  final bool disabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final divisions =
        MissedDayNotificationSettings.maxLookbackDays -
        MissedDayNotificationSettings.minLookbackDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'History retention window',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text('${settings.historyRangeDays} day(s)'),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Controls how long dismissed notifications stay available in history.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Slider(
          min: MissedDayNotificationSettings.minLookbackDays.toDouble(),
          max: MissedDayNotificationSettings.maxLookbackDays.toDouble(),
          divisions: divisions,
          value: settings.historyRangeDays.toDouble(),
          onChanged: disabled ? null : (value) => onChanged(value.round()),
        ),
      ],
    );
  }
}

class _EntryTypeToggles extends StatelessWidget {
  const _EntryTypeToggles({
    required this.settings,
    required this.disabled,
    required this.onRequireSalesChanged,
    required this.onRequireExpensesChanged,
  });

  final MissedDayNotificationSettings settings;
  final bool disabled;
  final ValueChanged<bool> onRequireSalesChanged;
  final ValueChanged<bool> onRequireExpensesChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          value: settings.requireSales,
          onChanged: disabled ? null : onRequireSalesChanged,
          title: const Text('Require sales entries'),
          subtitle: const Text(
            'Mark a day missing if no sales exist in the window.',
          ),
        ),
        SwitchListTile(
          value: settings.requireExpenses,
          onChanged: disabled ? null : onRequireExpensesChanged,
          title: const Text('Require expense entries'),
          subtitle: const Text(
            'Mark a day missing if no expenses exist in the window.',
          ),
        ),
      ],
    );
  }
}

class _CloudSyncCard extends StatelessWidget {
  const _CloudSyncCard({required this.state, required this.controller});

  final SyncState state;
  final SyncController controller;

  bool get _isBusy => state.isSigningIn || state.isSyncing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lastSyncText = state.lastSyncedAt == null
        ? 'Never synced'
        : 'Last sync: ${_formatDateTime(state.lastSyncedAt!)}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cloud sync (Google Drive)',
                  style: theme.textTheme.titleMedium,
                ),
                Switch.adaptive(
                  value: state.isEnabled,
                  onChanged: _isBusy
                      ? null
                      : (value) => _handleToggle(context, value),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Synchronize backups with your Google Drive app storage. '
              'Requires a desktop client ID configured via environment variables.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Text(lastSyncText),
            if (state.statusMessage != null) ...[
              const SizedBox(height: 8),
              Text(state.statusMessage!, style: theme.textTheme.bodySmall),
            ],
            if (state.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                state.errorMessage!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            if (_isBusy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: (!state.isEnabled || _isBusy)
                      ? null
                      : () => _runSync(context, DriveSyncDirection.upload),
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Sync now'),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: (!state.isEnabled || _isBusy)
                      ? null
                      : () => _handleToggle(context, false),
                  child: const Text('Disable'),
                ),
              ],
            ),
            if (state.pendingConflict != null) ...[
              const SizedBox(height: 16),
              _ConflictBanner(
                metadata: state.pendingConflict!,
                disabled: _isBusy,
                onKeepLocal: () =>
                    _resolveConflict(context, DriveSyncDirection.upload),
                onUseCloud: () =>
                    _resolveConflict(context, DriveSyncDirection.download),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _handleToggle(BuildContext context, bool enable) async {
    final result = enable
        ? await controller.enableSync()
        : await controller.disableSync();
    if (!result.isSuccess && result.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }

  Future<void> _runSync(
    BuildContext context,
    DriveSyncDirection direction,
  ) async {
    final result = await controller.syncNow(direction: direction);
    if (!result.isSuccess && result.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }

  Future<void> _resolveConflict(
    BuildContext context,
    DriveSyncDirection direction,
  ) async {
    final result = await controller.resolveConflict(direction);
    if (!result.isSuccess && result.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }
}

class _ConflictBanner extends StatelessWidget {
  const _ConflictBanner({
    required this.metadata,
    required this.disabled,
    required this.onKeepLocal,
    required this.onUseCloud,
  });

  final DriveFileMetadata metadata;
  final bool disabled;
  final VoidCallback onKeepLocal;
  final VoidCallback onUseCloud;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cloud backup detected (${_formatDateTime(metadata.modifiedTime)}). '
            'Choose which data to keep.',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: disabled ? null : onKeepLocal,
                child: const Text('Keep local data'),
              ),
              OutlinedButton(
                onPressed: disabled ? null : onUseCloud,
                child: const Text('Use cloud data'),
              ),
            ],
          ),
        ],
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

String _formatDateTime(DateTime value) {
  final local = value.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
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
