import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/connectivity_provider.dart';
import '../utils/app_theme.dart';

/// A small bar shown at the top of the online screens (Loans, Loan Detail,
/// New Loan Request, Notifications) while the phone is offline.
/// Takes no space when the phone is online.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: appears and disappears by itself when the connection changes.
    final bool isOffline = context.watch<ConnectivityProvider>().isOffline;
    if (!isOffline) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      color: AppTheme.pending.withValues(alpha: 0.2),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, size: 20, color: AppTheme.textMain),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "You're offline. Loan features need internet. "
              'Your cash book still works.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppTheme.textMain),
            ),
          ),
        ],
      ),
    );
  }
}
