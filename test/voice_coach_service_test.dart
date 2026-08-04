import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/session_record.dart';
import 'package:hs_music_ai/models/voice_coach.dart';
import 'package:hs_music_ai/services/voice_coach_service.dart';

void main() {
  group('VoiceCoachService', () {
    test('builds an adaptive plan from saved Vocal AI sessions', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 12);
      final coach = VoiceCoachService(nowProvider: () => now);
      await coach.load();

      coach.syncFromSessions([
        _session('today', now, 80),
        _session('yesterday', now.subtract(const Duration(days: 1)), 78),
        _session('two-days', now.subtract(const Duration(days: 2)), 60),
        _session('three-days', now.subtract(const Duration(days: 3)), 58),
      ]);

      expect(coach.primaryFocus, VoiceCoachFocus.surAccuracy);
      expect(coach.strongestFocus, VoiceCoachFocus.breathControl);
      expect(coach.readinessScore, 73);
      expect(coach.currentStreak, 4);
      expect(coach.weeklyDaysCompleted, 4);
      expect(coach.todayCompleted, isTrue);
      expect(coach.performanceTrendPoints, 15);
      expect(coach.todayExercises.length, 3);
      expect(
        coach.todayExercises.fold<int>(
          0,
          (total, exercise) => total + exercise.minutes,
        ),
        20,
      );
      expect(coach.weeklyPlan.length, 7);
      expect(
        coach.weeklyPlan.where((day) => day.isToday).single.completed,
        isTrue,
      );
      expect(
        coach.weeklyPlan.where((day) => day.isToday).single.focus,
        VoiceCoachFocus.surAccuracy,
      );
    });

    test('persists the selected daily practice target', () async {
      SharedPreferences.setMockInitialValues({});
      final first = VoiceCoachService();
      await first.load();
      await first.setDailyTargetMinutes(30);

      final restored = VoiceCoachService();
      await restored.load();

      expect(restored.dailyTargetMinutes, 30);
      expect(restored.todayExercises.length, 3);
      expect(
        restored.todayExercises.fold<int>(
          0,
          (total, exercise) => total + exercise.minutes,
        ),
        30,
      );
    });

    test('uses a safe foundation plan before the first session', () async {
      SharedPreferences.setMockInitialValues({});
      final coach = VoiceCoachService();
      await coach.load();

      expect(coach.readinessScore, 0);
      expect(coach.primaryFocus, VoiceCoachFocus.surAccuracy);
      expect(coach.readinessLabel, 'Ready to learn');
      expect(coach.todayExercises.length, 3);
    });
  });
}

SessionRecord _session(String id, DateTime completedAt, int coachScore) {
  return SessionRecord(
    id: id,
    title: 'Vocal AI Practice',
    moduleName: 'Vocal AI',
    completedAt: completedAt,
    practiceSeconds: 1200,
    coachScore: coachScore,
    xpEarned: 100,
    averageAccuracy: 60,
    averageStability: 80,
    bestSustainSeconds: 4,
    lowestNote: 'C3',
    highestNote: 'C5',
    voiceType: 'Tenor',
    detectedScale: 'C Major',
    scaleConfidence: 88,
    completedExercises: 4,
  );
}
