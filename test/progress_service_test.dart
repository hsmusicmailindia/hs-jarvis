import 'package:flutter_test/flutter_test.dart';

import 'package:hs_music_ai/models/session_record.dart';
import 'package:hs_music_ai/services/progress_service.dart';

void main() {
  group('ProgressService dashboard analytics', () {
    test('rebuilds totals, streaks and achievements from saved sessions', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12);
      final progress = ProgressService();

      progress.syncFromSessionRecords([
        _session(
          id: 'today',
          completedAt: today,
          seconds: 1200,
          xp: 300,
          score: 92,
        ),
        _session(
          id: 'yesterday',
          completedAt: today.subtract(const Duration(days: 1)),
          seconds: 1200,
          xp: 200,
          score: 78,
        ),
        _session(
          id: 'two-days-ago',
          completedAt: today.subtract(const Duration(days: 2)),
          seconds: 1200,
          xp: 100,
          score: 70,
        ),
      ]);

      expect(progress.completedSessions, 3);
      expect(progress.totalPracticeSeconds, 3600);
      expect(progress.totalXp, 600);
      expect(progress.coachScore, 80);
      expect(progress.currentStreak, 3);
      expect(progress.longestStreak, 3);
      expect(progress.practiceHistory.first.id, 'today');
      expect(
        progress.achievements
            .firstWhere((item) => item.id == 'one_hour')
            .unlocked,
        isTrue,
      );
      expect(
        progress.achievements
            .firstWhere((item) => item.id == 'score_ninety')
            .unlocked,
        isTrue,
      );
    });

    test('marks an old streak inactive while retaining the longest streak', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12);
      final progress = ProgressService();

      progress.syncFromSessionRecords([
        _session(
          id: 'old-1',
          completedAt: today.subtract(const Duration(days: 4)),
        ),
        _session(
          id: 'old-2',
          completedAt: today.subtract(const Duration(days: 5)),
        ),
      ]);

      expect(progress.currentStreak, 0);
      expect(progress.longestStreak, 2);
    });
  });
}

SessionRecord _session({
  required String id,
  required DateTime completedAt,
  int seconds = 600,
  int xp = 50,
  int score = 75,
}) {
  return SessionRecord(
    id: id,
    title: 'Vocal AI Practice',
    moduleName: 'Vocal AI',
    completedAt: completedAt,
    practiceSeconds: seconds,
    coachScore: score,
    xpEarned: xp,
    averageAccuracy: score.toDouble(),
    averageStability: score.toDouble(),
    bestSustainSeconds: 4,
    lowestNote: 'C3',
    highestNote: 'C5',
    voiceType: 'Tenor',
    detectedScale: 'C Major',
    scaleConfidence: 88,
    completedExercises: 4,
  );
}
