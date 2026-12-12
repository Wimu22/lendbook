import 'package:flutter_test/flutter_test.dart';

import 'package:lendbook/models/user_model.dart';

void main() {
  test('UserModel survives toMap() and fromMap()', () {
    final UserModel original = UserModel(
      uid: 'abc123',
      username: 'wimu',
      displayName: 'Wimu',
      email: 'wimu@example.com',
      createdAt: DateTime(2026, 12, 12, 10, 30),
    );

    final UserModel copy = UserModel.fromMap(original.toMap());

    expect(copy.uid, original.uid);
    expect(copy.username, original.username);
    expect(copy.displayName, original.displayName);
    expect(copy.email, original.email);
    expect(copy.createdAt, original.createdAt);
  });

  test('fromMap does not crash when fields are missing', () {
    final UserModel user = UserModel.fromMap({'uid': 'abc123'});

    expect(user.username, '');
    expect(user.email, '');
  });
}
