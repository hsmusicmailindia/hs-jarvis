import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/services/student_auth_service.dart';

void main() {
  group('StudentAuthService device mode', () {
    test(
      'creates a persistent account without storing a readable password',
      () async {
        SharedPreferences.setMockInitialValues({});
        final auth = StudentAuthService();
        await auth.load();

        final created = await auth.createAccount(
          fullName: 'Aarav Sharma',
          email: 'aarav@example.com',
          password: 'music123',
          phone: '9876543210',
          course: 'Singing',
          branch: 'Preetam Nagar',
        );

        expect(created.success, isTrue);
        expect(auth.isSignedIn, isTrue);
        expect(auth.hasCloudSession, isFalse);
        expect(auth.profile!.firstName, 'Aarav');

        final preferences = await SharedPreferences.getInstance();
        final stored = preferences.getString(
          'hs_music_local_student_account_v1',
        )!;
        expect(stored, isNot(contains('music123')));
        expect(stored, contains('password_hash'));
      },
    );

    test('signs out and verifies the saved device credentials', () async {
      SharedPreferences.setMockInitialValues({});
      final auth = StudentAuthService();
      await auth.load();
      await auth.createAccount(
        fullName: 'Aarav Sharma',
        email: 'aarav@example.com',
        password: 'music123',
        phone: '',
        course: 'Guitar',
        branch: 'Kalindipuram',
      );
      await auth.signOut();

      final wrong = await auth.signIn(
        email: 'aarav@example.com',
        password: 'wrong12',
      );
      expect(wrong.success, isFalse);
      expect(auth.isSignedIn, isFalse);

      final correct = await auth.signIn(
        email: 'aarav@example.com',
        password: 'music123',
      );
      expect(correct.success, isTrue);
      expect(auth.isSignedIn, isTrue);
      expect(auth.profile!.course, 'Guitar');
    });
  });
}
