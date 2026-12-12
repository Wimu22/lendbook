import 'package:material_ui/material_ui.dart';

/// A temporary first screen so we can see the theme working.
/// It will be replaced by the login screen and main shell in later tasks.
/// If [errorMessage] is given, the screen shows it instead of the welcome text
/// (used when Firebase or Hive fails to start).
class PlaceholderScreen extends StatelessWidget {
  final String? errorMessage;

  const PlaceholderScreen({super.key, this.errorMessage});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool hasError = errorMessage != null;

    return Scaffold(
      appBar: AppBar(title: const Text('LendBook')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasError ? Icons.error_outline : Icons.menu_book,
                size: 72,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text('LendBook', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                hasError ? errorMessage! : 'Loans and cash book records',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
