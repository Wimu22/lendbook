import 'package:material_ui/material_ui.dart';

import '../models/notification_model.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';

/// One row in the Notifications list: an icon for the type, the message
/// and how long ago it happened. Unread notifications have bold text and a
/// small red dot, so "unread" is not shown by colour alone.
class NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool unread = !notification.isRead;
    final Color color = _colorForType(notification.type);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      // Clip so the tap ripple keeps the card's rounded corners.
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          // A light version of the type colour behind the icon.
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(_iconForType(notification.type), color: color),
        ),
        title: Text(
          notification.message,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: unread ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            Formatters.timeAgo(notification.createdAt),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        trailing: unread
            ? Semantics(
                // Screen readers can't see the dot, so give it a label.
                label: 'Unread',
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              )
            : null,
      ),
    );
  }

  /// A different Material icon for each notification type.
  IconData _iconForType(String type) {
    switch (type) {
      case NotificationModel.request:
        return Icons.request_quote_outlined;
      case NotificationModel.accepted:
        return Icons.check_circle_outline;
      case NotificationModel.rejected:
        return Icons.cancel_outlined;
      case NotificationModel.payment:
        return Icons.payments_outlined;
      case NotificationModel.confirmed:
        return Icons.done_all;
      case NotificationModel.paid:
        return Icons.verified_outlined;
      case NotificationModel.reminder:
        return Icons.alarm;
      default:
        return Icons.notifications_none;
    }
  }

  /// Colours follow section 7: waiting = amber, accepted = blue,
  /// rejected = grey, confirmed / paid = green, reminder = brand red.
  Color _colorForType(String type) {
    switch (type) {
      case NotificationModel.request:
      case NotificationModel.payment:
        return AppTheme.pending;
      case NotificationModel.accepted:
        return AppTheme.accepted;
      case NotificationModel.rejected:
        return AppTheme.rejected;
      case NotificationModel.confirmed:
      case NotificationModel.paid:
        return AppTheme.income;
      default:
        return AppTheme.primary;
    }
  }
}
