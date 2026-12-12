import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lendbook/screens/startup_error_screen.dart';
import 'package:lendbook/utils/app_theme.dart';
import 'package:lendbook/utils/formatters.dart';

void main() {
  testWidgets('Startup error screen shows the message', (tester) async {
    // Test the screen on its own, because main() needs a real Firebase connection.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const StartupErrorScreen(message: 'Please try again.'),
      ),
    );

    expect(find.text('LendBook'), findsOneWidget);
    expect(find.text('Please try again.'), findsOneWidget);
  });

  test('Currency is formatted as Sri Lankan Rupees', () {
    expect(Formatters.currency(5000), 'Rs. 5,000.00');
    expect(Formatters.currency(1234567.5), 'Rs. 1,234,567.50');
  });

  test('Date is formatted as "2026 December 20"', () {
    expect(Formatters.date(DateTime(2026, 12, 20)), '2026 December 20');
  });
}
