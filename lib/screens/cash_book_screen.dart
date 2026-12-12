import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

/// Cash Book tab (offline income and expenses). Placeholder until task 2.3.
class CashBookScreen extends StatelessWidget {
  const CashBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cash Book')),
      body: const EmptyState(
        icon: Icons.account_balance_wallet_outlined,
        message: 'Your cash book will appear here.',
      ),
    );
  }
}
