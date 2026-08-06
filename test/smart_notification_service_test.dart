import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/learning_plan.dart';
import 'package:hs_music_ai/services/learning_plan_service.dart';
import 'package:hs_music_ai/services/reminder_scheduler.dart';
import 'package:hs_music_ai/services/smart_notification_service.dart';
import 'package:hs_music_ai/services/voice_coach_service.dart';

void main() {
  group('SmartNotificationService', () {
    test('enables permission and schedules the learning plan days', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 10);
      final plan = LearningPlanService(nowProvider: () => now);
      await plan.load();
      await plan.configure(
        goal: LearningGoal.strongFoundation,
        level: LearningLevel.beginner,
        preferredWeekdays: const [DateTime.monday, DateTime.saturday],
        dailyMinutes: 30,
      );
      final coach = VoiceCoachService(nowProvider: () => now);
      await coach.load();
      final scheduler = _FakeReminderScheduler();
      final service = SmartNotificationService(
        learningPlanService: plan,
        voiceCoachService: coach,
        scheduler: scheduler,
        nowProvider: () => now,
      );
      await service.load();

      final result = await service.updateSettings(
        enabled: true,
        hour: 19,
        minute: 15,
      );

      expect(result.success, isTrue);
      expect(scheduler.permissionRequests, 1);
      expect(scheduler.weekdays, [DateTime.monday, DateTime.saturday]);
      expect(scheduler.hour, 19);
      expect(scheduler.minute, 15);
      expect(service.pendingCount, 2);
    });

    test('keeps reminders off when phone permission is denied', () async {
      SharedPreferences.setMockInitialValues({});
      final plan = LearningPlanService();
      await plan.load();
      final coach = VoiceCoachService();
      await coach.load();
      final scheduler = _FakeReminderScheduler(permissionGranted: false);
      final service = SmartNotificationService(
        learningPlanService: plan,
        voiceCoachService: coach,
        scheduler: scheduler,
      );
      await service.load();

      final result = await service.updateSettings(enabled: true);

      expect(result.success, isFalse);
      expect(service.settings.enabled, isFalse);
      expect(scheduler.weekdays, isEmpty);
    });

    test('persists inbox read state and reminder preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 10);
      final plan = LearningPlanService(nowProvider: () => now);
      await plan.load();
      final coach = VoiceCoachService(nowProvider: () => now);
      await coach.load();
      final first = SmartNotificationService(
        learningPlanService: plan,
        voiceCoachService: coach,
        scheduler: _FakeReminderScheduler(),
        nowProvider: () => now,
      );
      await first.load();
      final itemId = first.items.first.id;
      await first.markRead(itemId);
      await first.updateSettings(smartNudges: false);

      final restored = SmartNotificationService(
        learningPlanService: plan,
        voiceCoachService: coach,
        scheduler: _FakeReminderScheduler(),
        nowProvider: () => now,
      );
      await restored.load();

      expect(
        restored.items.singleWhere((item) => item.id == itemId).isRead,
        isTrue,
      );
      expect(restored.settings.smartNudges, isFalse);
    });
  });
}

class _FakeReminderScheduler implements ReminderScheduler {
  _FakeReminderScheduler({this.permissionGranted = true});

  final bool permissionGranted;
  int permissionRequests = 0;
  List<int> weekdays = [];
  int? hour;
  int? minute;
  int testCount = 0;

  @override
  Future<void> initialize(void Function(String? payload) onTap) async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> scheduleWeekly({
    required List<int> weekdays,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required bool sound,
  }) async {
    this.weekdays = [...weekdays];
    this.hour = hour;
    this.minute = minute;
  }

  @override
  Future<void> cancelPracticeReminders() async {
    weekdays = [];
  }

  @override
  Future<void> showTest({
    required String title,
    required String body,
    required bool sound,
  }) async {
    testCount++;
  }

  @override
  Future<int> pendingCount() async => weekdays.length;
}
