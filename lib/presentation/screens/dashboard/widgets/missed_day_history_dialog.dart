import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/missed_day_notification_providers.dart';

Future<void> showMissedDayHistoryDialog(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() onRefreshDashboard,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _MissedDayHistoryDialog(
      onRefreshDashboard: onRefreshDashboard,
    ),
  );
}

class _MissedDayHistoryDialog extends ConsumerWidget {
  const _MissedDayHistoryDialog({required this.onRefreshDashboard});

  final Future<void> Function() onRefreshDashboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(missedDayNotificationHistoryControllerProvider);
    final controller =
        ref.read(missedDayNotificationHistoryControllerProvider.notifier);
    final isBusy = state.isLoading || state.isRestoring;

    return AlertDialog(
      title: const Text('Notification history'),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            children: [
              _RangePicker(
                range: state.range,
                isDisabled: isBusy,
                onPickRange: (range) {
                  if (range != null) {
                    controller.setRange(range);
                  }
                },
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    state.errorMessage!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              if (state.isLoading) const LinearProgressIndicator(),
              const SizedBox(height: 8),
              SizedBox(
                height: 360,
                child: state.notifications.isEmpty && !state.isLoading
                    ? const Center(
                        child: Text('No notifications within this range.'),
                      )
                    : ListView.builder(
                        itemCount: state.notifications.length,
                        itemBuilder: (context, index) {
                          final notification = state.notifications[index];
                          final canRestore = notification.isDismissed;
                          return Card(
                            child: ListTile(
                              title: Text(_formatDate(notification.missedDate)),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    if (notification.missingSales)
                                      const Chip(label: Text('Sales missing')),
                                    if (notification.missingExpenses)
                                      const Chip(
                                        label: Text('Expenses missing'),
                                      ),
                                    Chip(
                                      label: Text(
                                        notification.isDismissed
                                            ? 'Dismissed'
                                            : 'Active',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              trailing: canRestore
                                  ? TextButton(
                                      onPressed: isBusy
                                          ? null
                                          : () => _restoreNotification(
                                                context,
                                                ref,
                                                notification.id,
                                              ),
                                      child: const Text('Re-enable'),
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Future<void> _restoreNotification(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final controller =
        ref.read(missedDayNotificationHistoryControllerProvider.notifier);
    final result = await controller.restoreNotification(id);
    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      await onRefreshDashboard();
      messenger.showSnackBar(
        const SnackBar(content: Text('Notification re-enabled.')),
      );
    } else if (result.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }
}

class _RangePicker extends StatelessWidget {
  const _RangePicker({
    required this.range,
    required this.isDisabled,
    required this.onPickRange,
  });

  final DateTimeRange range;
  final bool isDisabled;
  final ValueChanged<DateTimeRange?> onPickRange;

  @override
  Widget build(BuildContext context) {
    final label = '${_formatDate(range.start)} → ${_formatDate(range.end)}';
    return Row(
      children: [
        Expanded(
          child: Text(
            'History range',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        FilledButton.icon(
          onPressed: isDisabled
              ? null
              : () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now(),
                    initialDateRange: range,
                  );
                  onPickRange(picked);
                },
          icon: const Icon(Icons.calendar_month),
          label: Text(label),
        ),
      ],
    );
  }
}

String _formatDate(DateTime date) {
  final normalized = DateTime(date.year, date.month, date.day);
  final monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final month = monthNames[normalized.month - 1];
  return '$month ${normalized.day}, ${normalized.year}';
}

