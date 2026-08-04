import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/cloud_ai.dart';
import 'package:hs_music_ai/services/cloud_ai_service.dart';
import 'package:hs_music_ai/services/student_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CloudAiService', () {
    test('persists backup preference, plan and device name', () async {
      SharedPreferences.setMockInitialValues({});
      final auth = StudentAuthService();
      await auth.load();
      final service = CloudAiService(authService: auth);
      await service.load();

      expect(service.autoBackupEnabled, isTrue);
      expect(service.devices, hasLength(1));
      await service.setAutoBackup(false);
      await service.renameDevice('Studio phone');
      await service.selectPlan(CloudPlan.premiumMonthly);

      final restored = CloudAiService(authService: auth);
      await restored.load();
      expect(restored.autoBackupEnabled, isFalse);
      expect(restored.deviceName, 'Studio phone');
      expect(restored.selectedPlan, CloudPlan.premiumMonthly);
      expect(restored.checkoutPending, isTrue);

      restored.dispose();
      service.dispose();
      auth.dispose();
    });

    test(
      'starts one trial for a signed-in account and expires safely',
      () async {
        SharedPreferences.setMockInitialValues({});
        var now = DateTime.utc(2026, 8, 2, 9);
        final auth = StudentAuthService();
        await auth.load();
        await auth.createAccount(
          fullName: 'Riya Singh',
          email: 'riya@example.com',
          password: 'singing7',
          phone: '',
          course: 'Singing',
          branch: 'Preetam Nagar',
        );
        final service = CloudAiService(
          authService: auth,
          nowProvider: () => now,
        );
        await service.load();

        final result = await service.startTrial();
        expect(result.success, isTrue);
        expect(service.isPremium, isTrue);
        expect(service.entitlement.status, CloudEntitlementStatus.trial);
        expect(service.trialDaysRemaining, 7);

        final repeated = await service.startTrial();
        expect(repeated.success, isFalse);
        now = now.add(const Duration(days: 8));
        expect(service.isPremium, isFalse);
        expect(service.entitlement.status, CloudEntitlementStatus.expired);

        service.dispose();
        auth.dispose();
      },
    );

    test('merges cloud devices without trusting cloud premium state', () async {
      SharedPreferences.setMockInitialValues({});
      final auth = StudentAuthService();
      await auth.load();
      final service = CloudAiService(authService: auth);
      await service.load();
      final currentId = service.deviceId;

      await service.replaceFromSync({
        'auto_backup_enabled': false,
        'selected_plan': CloudPlan.premiumMonthly.name,
        'devices': [
          {
            'id': 'other_phone',
            'name': 'Practice tablet',
            'last_seen_at': '2026-08-01T10:00:00.000Z',
          },
        ],
        'entitlement': {'status': 'active', 'server_verified': false},
      });

      expect(
        service.devices.map((device) => device.id),
        containsAll([currentId, 'other_phone']),
      );
      expect(service.autoBackupEnabled, isFalse);
      expect(service.isPremium, isFalse);

      service.dispose();
      auth.dispose();
    });
  });
}
