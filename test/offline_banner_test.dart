import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lendbook/providers/connectivity_provider.dart';
import 'package:lendbook/widgets/offline_banner.dart';

void main() {
  // Pretends to be the phone: answers the connectivity_plus question
  // "which connections do you have?" with [connections].
  Future<void> showBanner(WidgetTester tester, List<String> connections) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (MethodCall call) async => call.method == 'check' ? connections : null,
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (MethodCall call) async => null,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ConnectivityProvider(),
        child: const MaterialApp(home: Scaffold(body: OfflineBanner())),
      ),
    );
    await tester.pumpAndSettle();
  }

  const String message =
      "You're offline. Loan features need internet. "
      'Your cash book still works.';

  testWidgets('Banner is shown when the phone is offline', (tester) async {
    await showBanner(tester, ['none']);
    expect(find.text(message), findsOneWidget);
  });

  testWidgets('Banner is hidden when the phone is online', (tester) async {
    await showBanner(tester, ['wifi']);
    expect(find.text(message), findsNothing);
  });
}
