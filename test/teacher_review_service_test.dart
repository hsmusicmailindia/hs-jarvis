import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/session_record.dart';
import 'package:hs_music_ai/models/artist_score.dart';
import 'package:hs_music_ai/models/teacher_review.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/teacher_review_service.dart';

void main() {
  test('student submission and published teacher review persist', () async {
    SharedPreferences.setMockInitialValues({});
    var now = DateTime(2026, 8, 1, 10);
    final artistScore = ArtistScoreService();
    await artistScore.load();
    final service = TeacherReviewService(
      nowProvider: () => now,
      artistScoreService: artistScore,
    );
    await service.load();

    final submitted = await service.submitSession(
      session: _session(),
      studentName: 'Riya Singh',
      course: 'Singing',
      branch: 'Preetam Nagar',
      studentNote: 'Please check my high notes.',
    );
    expect(submitted.success, isTrue);
    expect(service.pendingCount, 1);

    final duplicate = await service.submitSession(
      session: _session(),
      studentName: 'Riya Singh',
      course: 'Singing',
      branch: 'Preetam Nagar',
      studentNote: '',
    );
    expect(duplicate.success, isFalse);

    now = DateTime(2026, 8, 1, 12);
    final reviewed = await service.saveTeacherReview(
      submissionId: service.submissions.single.id,
      surRating: 4,
      timingRating: 3,
      expressionRating: 5,
      consistencyRating: 4,
      teacherFeedback: 'Strong expression. Keep the upper notes relaxed.',
      nextFocus: 'Slow Yaman alankar at 70 BPM',
    );
    expect(reviewed.success, isTrue);
    expect(service.pendingCount, 0);
    expect(service.reviewedCount, 1);
    expect(service.averageTeacherRating, 4);
    expect(artistScore.verifiedEvents, hasLength(1));
    expect(
      artistScore.verifiedEvents.single.type,
      ArtistScoreActivityType.teacherRating,
    );
    expect(artistScore.verifiedEvents.single.points, 48);

    final restored = TeacherReviewService(nowProvider: () => now);
    await restored.load();
    final item = restored.submissions.single;
    expect(item.status, TeacherReviewStatus.reviewed);
    expect(item.teacherAverage, 4);
    expect(item.teacherFeedback, contains('Strong expression'));
    expect(item.nextFocus, 'Slow Yaman alankar at 70 BPM');

    restored.dispose();
    service.dispose();
    artistScore.dispose();
  });

  test('teacher review model repairs invalid status and rating ranges', () {
    final item = TeacherReviewSubmission.fromMap({
      'id': 'bad',
      'session_id': 'session',
      'status': 'reviewed',
      'sur_rating': 99,
      'timing_rating': -4,
      'expression_rating': 3,
      'consistency_rating': 2,
    });
    expect(item.status, TeacherReviewStatus.pending);
    expect(item.surRating, 5);
    expect(item.timingRating, 0);
    expect(item.reviewedAt, isNull);
  });
}

SessionRecord _session() {
  return SessionRecord(
    id: 'review-session',
    title: 'Vocal AI Practice',
    moduleName: 'Vocal AI',
    completedAt: DateTime(2026, 8, 1, 9),
    practiceSeconds: 900,
    coachScore: 84,
    xpEarned: 120,
    averageAccuracy: 82,
    averageStability: 79,
    bestSustainSeconds: 4,
    lowestNote: 'C3',
    highestNote: 'C5',
    voiceType: 'Tenor',
    detectedScale: 'C Major',
    scaleConfidence: 90,
    completedExercises: 4,
  );
}
