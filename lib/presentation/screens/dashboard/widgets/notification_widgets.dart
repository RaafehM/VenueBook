import 'package:flutter/material.dart';

class NotificationInboxPrompt extends StatelessWidget {
  const NotificationInboxPrompt({
    super.key,
    required this.totalCount,
    required this.unreadCount,
    required this.onOpenInbox,
  });

  final int totalCount;
  final int unreadCount;
  final VoidCallback onOpenInbox;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = unreadCount > 0
        ? '$unreadCount new reminder${unreadCount == 1 ? '' : 's'}'
        : '$totalCount reminder${totalCount == 1 ? '' : 's'} awaiting review';
    return Card(
      child: ListTile(
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.notifications_outlined),
            if (unreadCount > 0)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        title: const Text('Missed entry reminders'),
        subtitle: Text(label),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onOpenInbox,
      ),
    );
  }
}

class NotificationInboxButton extends StatelessWidget {
  const NotificationInboxButton({
    super.key,
    required this.hasUnread,
    required this.onPressed,
  });

  final bool hasUnread;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notification inbox',
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_outlined),
          if (hasUnread)
            Positioned(
              right: 2,
              top: 4,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
