import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/learning_plan.dart';
import 'package:hs_music_ai/models/session_record.dart';
import 'package:hs_music_ai/models/voice_coach.dart';
import 'package:hs_music_ai/services/learning_plan_service.dart';

void main() {
  group('LearningPlanService', () {
    test('persists a personalized routine and task completion', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 10);
      final plan = LearningPlanService(nowProvider: () => now);
      await plan.load();

      await plan.configure(
        goal: LearningGoal.stagePerformance,
        level: LearningLevel.intermediate,
        preferredWeekdays: const [DateTime.wednesday, DateTime.saturday],
        dailyMinutes: 30,
      );
      await plan.toggleTask('daily_warmup');

      final tasks = plan.buildTodayTasks(
        primaryFocus: VoiceCoachFocus.voiceStability,
        course: 'Guitar',
      );
      expect(plan.settings.goal, LearningGoal.stagePerformance);
      expect(plan.settings.level, LearningLevel.intermediate);
      expect(plan.weeklyPlannedDays, 2);
      expect(tasks.first.completed, isTrue);
      expect(tasks[1].title, 'Chord & Rhythm Control');
      expect(tasks.fold<int>(0, (sum, item) => sum + item.minutes), 30);

      final restored = LearningPlanService(nowProvider: () => now);
      await restored.load();
      expect(restored.settings.dailyMinutes, 30);
      expect(
        restored
            .buildTodayTasks(
              primaryFocus: VoiceCoachFocus.surAccuracy,
              course: 'Singing',
            )
            .first
            .completed,
        isTrue,
      );
    });

    test('uses saved sessions for weekly progress and streak', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 18);
      final plan = LearningPlanService(nowProvider: () => now);
      await plan.load();
      await plan.configure(
        goal: LearningGoal.improveTechnique,
        level: LearningLevel.beginner,
        preferredWeekdays: const [
          DateTime.thursday,
          DateTime.friday,
          DateTime.saturday,
        ],
        dailyMinutes: 20,
      );
      plan.syncFromSessions([
        _session('one', DateTime(2026, 7, 30, 12)),
        _session('two', DateTime(2026, 7, 31, 12)),
        _session('three', DateTime(2026, 8, 1, 12)),
      ]);

      expect(plan.practiceStreak, 3);
      expect(plan.weeklyCompletedDays, 3);
      expect(plan.weeklyCompletionRate, 1);
      expect(
        plan
            .buildTodayTasks(
              primaryFocus: VoiceCoachFocus.surAccuracy,
              course: 'Singing',
            )[1]
            .completed,
        isTrue,
      );
    });

    test('keeps every supported daily plan within its exact target', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 18);
      final plan = LearningPlanService(nowProvider: () => now);
      await plan.load();

      for (final minutes in LearningPlanService.dailyMinuteOptions) {
        await plan.configure(
          goal: LearningGoal.dailyHobby,
          level: LearningLevel.beginner,
          preferredWeekdays: const [DateTime.saturday],
          dailyMinutes: minutes,
        );
        final tasks = plan.buildTodayTasks(
          primaryFocus: VoiceCoachFocus.surAccuracy,
          course: 'Singing',
        );
        expect(tasks.fold<int>(0, (sum, item) => sum + item.minutes), minutes);
      }
    });
  });
}

SessionRecord _session(String id, DateTime completedAt) {
  return SessionRecord(
    id: id,
    title: 'Vocal AI Practice',
    moduleName: 'Vocal AI',
    completedAt: completedAt,
    practiceSeconds: 900,
    coachScore: 82,
    xpEarned: 100,
    averageAccuracy: 80,
    averageStability: 78,
    bestSustainSeconds: 4,
    lowestNote: 'C3',
    highestNote: 'C5',
    voiceType: 'Tenor',
    detectedScale: 'C Major',
    scaleConfidence: 88,
    completedExercises: 4,
  );
}
