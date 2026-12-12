import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lendbook/screens/placeholder_screen.dart';
import 'package:lendbook/utils/app_theme.dart';
import 'package:lendbook/utils/formatters.dart';

void main() {
  testWidgets('Placeholder screen shows the app name', (tester) async {
    // Test the screen on its own, because main() needs a real Firebase connection.
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const PlaceholderScreen()),
    );

    expect(find.text('LendBook'), findsWidgets);
  });

  test('Currency is formatted as Sri Lankan Rupees', () {
    expect(Formatters.currency(5000), 'Rs. 5,000.00');
    expect(Formatters.currency(1234567.5), 'Rs. 1,234,567.50');
  });

  test('Date is formatted as "2026 December 20"', () {
    expect(Formatters.date(DateTime(2026, 12, 20)), '2026 December 20');
  });
}
