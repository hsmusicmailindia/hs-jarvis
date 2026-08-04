import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/artist_score.dart';
import 'package:hs_music_ai/models/session_record.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';

void main() {
  group('ArtistScoreService', () {
    test(
      'combines live AI sessions with HS MUSIC verified activities',
      () async {
        SharedPreferences.setMockInitialValues({});
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day, 12);
        final score = ArtistScoreService();
        await score.load();

        score.syncFromSessions([
          _session('today', today, 92),
          _session('yesterday', today.subtract(const Duration(days: 1)), 78),
          _session('two-days', today.subtract(const Duration(days: 2)), 70),
        ]);

        expect(score.currentStreak, 3);
        expect(score.practiceAndStreakScore, 174);
        expect(score.aiPerformanceScore, 164);
        expect(score.automaticScore, 338);
        expect(score.rankTitle, 'Skilled Artist');

        await score.recordVerifiedActivity(
          type: ArtistScoreActivityType.attendance,
        );
        await score.recordVerifiedActivity(
          type: ArtistScoreActivityType.blueMoonPerformance,
        );
        await score.recordVerifiedActivity(
          type: ArtistScoreActivityType.originalSong,
        );
        await score.recordVerifiedActivity(
          type: ArtistScoreActivityType.teacherRating,
        );
        await score.recordVerifiedActivity(
          type: ArtistScoreActivityType.certification,
        );

        expect(score.verifiedScore, 260);
        expect(score.artistScore, 598);
        expect(score.rankTitle, 'Stage Artist');
        expect(score.levelNumber, 4);
        expect(
          score.badges.firstWhere((badge) => badge.id == 'stage_star').unlocked,
          isTrue,
        );
        expect(
          score.badges
              .firstWhere((badge) => badge.id == 'certified_artist')
              .unlocked,
          isTrue,
        );
      },
    );

    test('clamps each verified activity to its institute limit', () async {
      SharedPreferences.setMockInitialValues({});
      final score = ArtistScoreService();

      final event = await score.recordVerifiedActivity(
        type: ArtistScoreActivityType.attendance,
        points: 999,
      );

      expect(event.points, 10);
      expect(score.attendanceAndHomeworkScore, 10);
    });

    test('counts tanpura time without lowering vocal AI averages', () async {
      SharedPreferences.setMockInitialValues({});
      final score = ArtistScoreService();
      final now = DateTime.now();
      score.syncFromSessions([
        _session('vocal', now, 90),
        SessionRecord(
          id: 'tanpura',
          title: 'C Sa–Pa Practice',
          moduleName: 'Tanpura Studio',
          completedAt: now,
          practiceSeconds: 600,
          coachScore: 0,
          xpEarned: 40,
          averageAccuracy: 0,
          averageStability: 0,
          bestSustainSeconds: 0,
          lowestNote: null,
          highestNote: null,
          voiceType: 'Balanced range',
          detectedScale: 'C3 • Pa • Sa • Sa • Sa',
          scaleConfidence: 0,
          completedExercises: 1,
        ),
      ]);

      expect(score.totalPracticeSeconds, 1800);
      expect(score.averageCoachScore, 90);
      expect(score.averageAccuracy, 90);
    });
  });
}

SessionRecord _session(String id, DateTime completedAt, int score) {
  return SessionRecord(
    id: id,
    title: 'Vocal AI Practice',
    moduleName: 'Vocal AI',
    completedAt: completedAt,
    practiceSeconds: 1200,
    coachScore: score,
    xpEarned: 100,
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
