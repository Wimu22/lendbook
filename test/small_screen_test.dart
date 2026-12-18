import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lendbook/models/cash_entry.dart';
import 'package:lendbook/models/loan.dart';
import 'package:lendbook/models/notification_model.dart';
import 'package:lendbook/models/payment.dart';
import 'package:lendbook/screens/cash_entry_form_screen.dart';
import 'package:lendbook/utils/app_theme.dart';
import 'package:lendbook/widgets/balance_header.dart';
import 'package:lendbook/widgets/cash_entry_tile.dart';
import 'package:lendbook/widgets/empty_state.dart';
import 'package:lendbook/widgets/loan_card.dart';
import 'package:lendbook/widgets/notification_tile.dart';
import 'package:lendbook/widgets/payment_tile.dart';
import 'package:lendbook/widgets/summary_card.dart';

// Flutter fails a widget test by itself when something overflows, so these
// tests mostly just draw the widgets on a small phone with long texts.
void main() {
  const double bigAmount = 123456789.99;
  final DateTime date = DateTime(2026, 9, 20);

  /// Makes the test screen as small as an old phone: 320 x 568.
  void useSmallScreen(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
  }

  Future<void> show(WidgetTester tester, Widget child) async {
    useSmallScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('Cards and tiles fit on a small screen', (tester) async {
    final Widget list = SingleChildScrollView(
      child: Column(
        children: [
          const BalanceHeader(
            balance: -bigAmount,
            totalIncome: bigAmount,
            totalExpense: bigAmount,
          ),
          const Row(
            children: [
              Expanded(
                child: SummaryCard(
                  icon: Icons.call_made,
                  label: 'Owed to me',
                  amount: bigAmount,
                  color: AppTheme.income,
                ),
              ),
            ],
          ),
          CashEntryTile(
            entry: CashEntry(
              id: '1',
              userId: 'u1',
              title: 'A very long title for a cash book entry',
              amount: bigAmount,
              type: CashEntry.expense,
              date: date,
              note: '',
            ),
          ),
          LoanCard(
            otherUsername: 'a_very_long_username_here',
            loan: Loan(
              id: '1',
              borrowerId: 'u1',
              borrowerUsername: 'a_very_long_username_here',
              lenderId: 'u2',
              lenderUsername: 'nimal',
              amount: bigAmount,
              paidAmount: 0,
              dueDate: DateTime(2020, 9, 20), // long ago, so "Overdue"
              note: '',
              status: Loan.accepted,
              createdAt: date,
            ),
          ),
          PaymentTile(
            payment: Payment(
              id: '1',
              amount: bigAmount,
              date: date,
              confirmed: false,
              createdAt: date,
            ),
            onConfirm: () {},
          ),
          NotificationTile(
            notification: NotificationModel(
              id: '1',
              toUserId: 'u1',
              fromUserId: 'u2',
              fromUsername: 'a_very_long_username_here',
              loanId: '1',
              type: NotificationModel.reminder,
              message: 'a_very_long_username_here reminded you about a loan',
              isRead: false,
              createdAt: date,
            ),
            onTap: () {},
          ),
        ],
      ),
    );
    await show(tester, list);
  });

  testWidgets('Empty state fits in a very small space', (tester) async {
    await show(
      tester,
      const SizedBox(
        height: 80,
        child: EmptyState(icon: Icons.search_off, message: 'Nothing here.'),
      ),
    );
  });

  testWidgets('Keyboard does not cover the note field', (tester) async {
    useSmallScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const CashEntryFormScreen(),
      ),
    );

    final Finder note = find.widgetWithText(TextFormField, 'Note (optional)');
    await tester.ensureVisible(note);
    await tester.tap(note);
    // Pretend the keyboard opens and takes the bottom 260 pixels.
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();

    expect(tester.getRect(note).bottom, lessThanOrEqualTo(568 - 260));
    expect(tester.getRect(note).top, greaterThanOrEqualTo(0));
  });

  testWidgets('Empty required fields are found even when scrolled away', (
    tester,
  ) async {
    useSmallScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const CashEntryFormScreen(),
      ),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();

    final Finder save = find.widgetWithText(FilledButton, 'Add Entry');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    // Title and amount both show their red message.
    expect(
      find.textContaining('lease enter', skipOffstage: false),
      findsNWidgets(2),
    );
  });
}
