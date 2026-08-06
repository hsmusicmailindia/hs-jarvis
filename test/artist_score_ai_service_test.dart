import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/artist_score_ai.dart';
import 'package:hs_music_ai/models/session_record.dart';
import 'package:hs_music_ai/services/artist_score_ai_service.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/session_history_service.dart';
import 'package:hs_music_ai/services/voice_coach_service.dart';

void main() {
  group('ArtistScoreAiService', () {
    test('builds Voice DNA Pro and a focused AI practice plan', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 12);
      final history = SessionHistoryService.instance;
      await history.clear();
      final score = ArtistScoreService();
      final coach = VoiceCoachService(nowProvider: () => now);
      final service = ArtistScoreAiService(
        artistScoreService: score,
        sessionHistoryService: history,
        voiceCoachService: coach,
        nowProvider: () => now,
      );

      final sessions = [
        _session('latest', now, 84, 'D3', 'A4'),
        _session(
          'second',
          now.subtract(const Duration(days: 1)),
          80,
          'C3',
          'G4',
        ),
        _session(
          'third',
          now.subtract(const Duration(days: 2)),
          76,
          'E3',
          'C5',
        ),
      ];
      for (final session in sessions) {
        await history.add(session);
      }
      score.syncFromSessions(history.sessions);
      coach.syncFromSessions(history.sessions);
      await service.load();

      expect(service.voiceDnaPro.sessionsAnalysed, 3);
      expect(service.voiceDnaPro.vocalRange, 'C3 – C5');
      expect(service.voiceDnaPro.voiceType, 'Tenor');
      expect(service.voiceDnaPro.primaryScale, 'C Major');
      expect(service.voiceDnaPro.growthFocus, 'Sur Accuracy');

      final result = await service.generatePracticePlan(minutes: 30);
      expect(result.success, isTrue);
      expect(service.currentPracticePlan.totalMinutes, 30);
      expect(service.currentPracticePlan.exercises.length, 4);
      expect(
        service.currentPracticePlan.exercises.fold<int>(
          0,
          (total, exercise) => total + exercise.minutes,
        ),
        30,
      );

      service.dispose();
      score.dispose();
      coach.dispose();
    });

    test('compares performances and persists Singing Report Cards', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 12);
      final history = SessionHistoryService.instance;
      await history.clear();
      final score = ArtistScoreService();
      final coach = VoiceCoachService(nowProvider: () => now);
      final service = ArtistScoreAiService(
        artistScoreService: score,
        sessionHistoryService: history,
        voiceCoachService: coach,
        nowProvider: () => now,
      );

      for (var index = 0; index < 10; index++) {
        final recent = index < 5;
        await history.add(
          _session(
            'session_$index',
            now.subtract(Duration(days: index)),
            recent ? 84 : 64,
            'C3',
            'A4',
          ),
        );
      }
      score.syncFromSessions(history.sessions);
      coach.syncFromSessions(history.sessions);
      await service.load();

      expect(service.performanceAnalysis.overallTrend, ArtistAiTrend.improving);
      expect(service.performanceAnalysis.recentSessionCount, 5);
      expect(service.performanceAnalysis.previousSessionCount, 5);

      final result = await service.generateReportCard();
      expect(result.success, isTrue);
      expect(service.savedReportCards.length, 1);
      expect(service.latestReportCard.sessionsReviewed, 10);
      expect(service.latestReportCard.overallGrade, isNot('—'));

      final restored = ArtistScoreAiService(
        artistScoreService: score,
        sessionHistoryService: history,
        voiceCoachService: coach,
        nowProvider: () => now,
      );
      await restored.load();
      expect(restored.savedReportCards.length, 1);

      restored.dispose();
      service.dispose();
      score.dispose();
      coach.dispose();
    });
  });
}

SessionRecord _session(
  String id,
  DateTime completedAt,
  int coachScore,
  String lowestNote,
  String highestNote,
) {
  return SessionRecord(
    id: id,
    title: 'Vocal Performance $id',
    moduleName: 'Vocal AI',
    completedAt: completedAt,
    practiceSeconds: 1200,
    coachScore: coachScore,
    xpEarned: 100,
    averageAccuracy: (coachScore - 10).toDouble(),
    averageStability: coachScore.toDouble(),
    bestSustainSeconds: 5,
    lowestNote: lowestNote,
    highestNote: highestNote,
    voiceType: 'Tenor',
    detectedScale: 'C Major',
    scaleConfidence: 90,
    completedExercises: 4,
  );
}
