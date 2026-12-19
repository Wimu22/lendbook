import 'package:flutter_test/flutter_test.dart';

import 'package:lendbook/utils/validators.dart';

void main() {
  test('Username: lowercase letters, numbers and _ only', () {
    expect(Validators.username('wimu_22'), isNull);
    expect(Validators.username(''), isNotNull);
    expect(Validators.username('Wimu'), isNotNull); // uppercase
    expect(Validators.username('wimu 22'), isNotNull); // space
    expect(Validators.username('ab'), isNotNull); // too short
  });

  test('Email must look like an email', () {
    expect(Validators.email('a@b.com'), isNull);
    expect(Validators.email('a@b'), isNotNull);
    expect(Validators.email(''), isNotNull);
  });

  test('New password needs at least 6 characters', () {
    expect(Validators.newPassword('123456'), isNull);
    expect(Validators.newPassword('12345'), isNotNull);
  });

  test('Confirm password must match', () {
    expect(Validators.confirmPassword('secret1', 'secret1'), isNull);
    expect(Validators.confirmPassword('secret2', 'secret1'), isNotNull);
    expect(Validators.confirmPassword('', 'secret1'), isNotNull);
  });

  test('Cash entry title is required', () {
    expect(Validators.title('Salary'), isNull);
    expect(Validators.title(''), isNotNull);
    expect(Validators.title('   '), isNotNull); // only spaces
  });

  test('Amount must be a number greater than 0', () {
    expect(Validators.amount('250.50'), isNull);
    expect(Validators.amount('5,000'), isNull); // commas are allowed
    expect(Validators.amount(''), isNotNull);
    expect(Validators.amount('abc'), isNotNull);
    expect(Validators.amount('0'), isNotNull);
    expect(Validators.amount('-10'), isNotNull);
  });

  test('Payment cannot be more than what is left to pay', () {
    expect(Validators.paymentAmount('2000', 3000), isNull);
    expect(Validators.paymentAmount('3000', 3000), isNull); // exactly the rest
    expect(Validators.paymentAmount('3000.01', 3000), isNotNull);
    expect(Validators.paymentAmount('0', 3000), isNotNull);
  });

  test('Due date must be in the future', () {
    final DateTime now = DateTime.now();
    final DateTime tomorrow = DateTime(now.year, now.month, now.day + 1);
    final DateTime yesterday = DateTime(now.year, now.month, now.day - 1);

    expect(Validators.dueDate(tomorrow), isNull);
    expect(Validators.dueDate(now), isNotNull); // today is not allowed
    expect(Validators.dueDate(yesterday), isNotNull);
    expect(Validators.dueDate(null), isNotNull);
  });
}
