import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/notification_provider.dart';
import '../providers/reminder_provider.dart';
import 'cash_book_screen.dart';
import 'dashboard_screen.dart';
import 'loans_screen.dart';
import 'notifications_screen.dart';

/// The main frame after login: a bottom navigation bar with 4 tabs.
/// New Loan Request and Loan Detail will later open on top of this.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  // Same order as the navigation bar items below.
  final List<Widget> _tabs = const [
    DashboardScreen(),
    CashBookScreen(),
    LoansScreen(),
    NotificationsScreen(),
  ];

  // Position of the Notifications tab in [_tabs].
  static const int _notificationsTab = 3;

  @override
  void initState() {
    super.initState();
    // Ask for notification permission once the user is logged in and sees
    // the app, so loan reminders can be shown (Android 13+ asks; older
    // versions allow it automatically). Wait for the first frame, because
    // the permission dialog needs a visible screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ReminderProvider>().requestPermission();
    });
  }

  @override
  Widget build(BuildContext context) {
    // watch: rebuild the badge when the unread count changes.
    final int unreadCount = context.watch<NotificationProvider>().unreadCount;
    // Big numbers are shortened to "99+" so the badge stays small.
    final String badgeText = unreadCount > 99 ? '99+' : '$unreadCount';

    return Scaffold(
      // IndexedStack keeps every tab alive, so a tab keeps its scroll
      // position and data when the user switches away and back.
      body: IndexedStack(index: _selectedIndex, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          // There are no push messages, so check for new notifications
          // each time the user opens the tab.
          if (index == _notificationsTab) {
            context.read<NotificationProvider>().loadMyNotifications();
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          const NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Cash Book',
          ),
          const NavigationDestination(
            icon: Icon(Icons.handshake_outlined),
            selectedIcon: Icon(Icons.handshake),
            label: 'Loans',
          ),
          NavigationDestination(
            // Badge shows the unread count, and hides itself at 0.
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(badgeText),
              child: const Icon(Icons.notifications_none),
            ),
            selectedIcon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(badgeText),
              child: const Icon(Icons.notifications),
            ),
            label: 'Notifications',
          ),
        ],
      ),
    );
  }
}
