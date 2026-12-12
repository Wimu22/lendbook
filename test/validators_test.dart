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
}
