import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:lendbook/models/cash_entry.dart';
import 'package:lendbook/providers/cash_provider.dart';
import 'package:lendbook/services/cash_service.dart';

void main() {
  late Directory tempFolder;
  late CashProvider cash;

  // Runs before each test: a new empty Hive box in a temporary folder,
  // so the tests use the real saving code but never share data.
  setUp(() async {
    tempFolder = await Directory.systemTemp.createTemp('lendbook_test');
    Hive.init(tempFolder.path);
    await CashService.openBox();
    cash = CashProvider();
    cash.setUser('user1');
  });

  // Runs after each test: clean up the temporary folder.
  tearDown(() async {
    await Hive.close();
    await tempFolder.delete(recursive: true);
  });

  Future<void> add(String type, double amount) async {
    final bool saved = await cash.addEntry(
      title: 'Test',
      amount: amount,
      type: type,
      date: DateTime(2026, 12, 19),
    );
    expect(saved, isTrue);
  }

  test('Balance is 0 when there are no entries', () {
    expect(cash.balance, 0);
  });

  test('Balance = total income - total expenses', () async {
    await add(CashEntry.income, 5000);
    await add(CashEntry.income, 1000);
    await add(CashEntry.expense, 1500);

    expect(cash.totalIncome, 6000);
    expect(cash.totalExpense, 1500);
    expect(cash.balance, 4500);
  });

  test('Balance is negative when more was spent than earned', () async {
    await add(CashEntry.income, 1000);
    await add(CashEntry.expense, 2500);

    expect(cash.balance, -1500);
  });

  test('Balance changes when an entry is deleted', () async {
    await add(CashEntry.income, 5000);
    await add(CashEntry.expense, 1500);
    final CashEntry expense = cash.entries.firstWhere((e) => !e.isIncome);

    await cash.deleteEntry(expense.id);

    expect(cash.balance, 5000);
  });

  test("Another user's entries are not counted", () async {
    await add(CashEntry.income, 5000);

    cash.setUser('user2');

    expect(cash.balance, 0);
  });
}
