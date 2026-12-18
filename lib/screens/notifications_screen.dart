import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/loan.dart';
import '../models/notification_model.dart';
import '../providers/loan_provider.dart';
import '../providers/notification_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/notification_tile.dart';
import '../widgets/offline_banner.dart';
import 'loan_detail_screen.dart';

/// Notifications tab: loan updates and reminders sent to me, newest first.
/// Tapping one marks it as read and opens its loan. The app bar has a
/// "Mark all as read" button, and the list supports pull to refresh.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // True while we are finding the tapped notification's loan, so a second
  // tap does not open Loan Detail twice.
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    // This tab is built when the app opens (the main shell keeps all tabs
    // alive), so this first load also fills the unread badge straight away.
    // Wait for the first frame: notifying during a build is not allowed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationProvider>().loadMyNotifications();
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Pull to refresh. If loading fails, tell the user with a SnackBar.
  Future<void> _refresh() async {
    final NotificationProvider provider = context.read<NotificationProvider>();
    await provider.loadMyNotifications();
    if (!mounted) return;
    final String? error = provider.loadErrorMessage;
    if (error != null) _showMessage(error);
  }

  /// Mark it as read, then open the loan it is about.
  Future<void> _open(NotificationModel notification) async {
    if (_opening) return;
    setState(() => _opening = true);

    final NotificationProvider notifications = context
        .read<NotificationProvider>();
    final LoanProvider loans = context.read<LoanProvider>();

    // If marking as read fails, still open the loan: seeing the loan is
    // what the user really wants. The notification just stays unread.
    await notifications.markAsRead(notification);
    final Loan? loan = await loans.findLoanForNotification(notification.loanId);

    if (!mounted) return;
    setState(() => _opening = false);

    if (loan == null) {
      _showMessage(
        loans.errorMessage ?? 'Something went wrong. Please try again.',
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoanDetailScreen(loan: loan)),
    );
  }

  Future<void> _markAllAsRead() async {
    final NotificationProvider provider = context.read<NotificationProvider>();
    final bool ok = await provider.markAllAsRead();
    if (!mounted) return;
    _showMessage(
      ok
          ? 'All notifications marked as read.'
          : provider.errorMessage ?? 'Something went wrong. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    // watch: rebuild when the list, loading flag or unread count change.
    final NotificationProvider provider = context.watch<NotificationProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            icon: const Icon(Icons.done_all),
            // Disabled when there is nothing unread, or while saving.
            onPressed: provider.unreadCount > 0 && !provider.isMarkingAll
                ? _markAllAsRead
                : null,
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          // A thin bar while a tapped notification's loan is being found, or
          // while all notifications are being marked as read.
          if (_opening || provider.isMarkingAll) const LinearProgressIndicator(),
          Expanded(child: _buildBody(provider)),
        ],
      ),
    );
  }

  /// A spinner on the first load, otherwise the list (or an empty / error
  /// message) inside pull to refresh.
  Widget _buildBody(NotificationProvider provider) {
    final List<NotificationModel> notifications = provider.notifications;

    if (provider.isLoading && notifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: notifications.isEmpty
          ? _buildEmptyState(provider)
          : ListView.builder(
              // Always scrollable, so pull to refresh works on a short list.
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 10),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final NotificationModel notification = notifications[index];
                return NotificationTile(
                  notification: notification,
                  onTap: () => _open(notification),
                );
              },
            ),
    );
  }

  /// Empty or error message. It sits inside a scrollable ListView so the
  /// user can still pull down to refresh.
  Widget _buildEmptyState(NotificationProvider provider) {
    final String? error = provider.loadErrorMessage;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 80),
        error != null
            // Loading failed: say so instead of pretending there are none.
            ? EmptyState(
                icon: Icons.error_outline,
                message: '$error\nPull down to try again.',
              )
            : const EmptyState(
                icon: Icons.notifications_none,
                message:
                    'No notifications yet.\n'
                    'Loan updates and reminders will appear here.',
              ),
      ],
    );
  }
}
