import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/artist_score.dart';
import 'package:hs_music_ai/models/parent_hub.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/parent_hub_service.dart';

void main() {
  test('saves family goals and one verified check-in per week', () async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 8, 3, 10);
    final artistScore = ArtistScoreService();
    await artistScore.load();
    final service = ParentHubService(
      artistScoreService: artistScore,
      nowProvider: () => now,
    );
    await service.load();

    final profile = await service.saveProfile(
      parentName: 'Kirti Gupta',
      relation: ParentRelation.mother,
    );
    expect(profile.success, isTrue);
    expect(service.profile!.parentName, 'Kirti Gupta');

    final goal = await service.addGoal(
      title: 'Complete three short practice sessions',
      dueDate: DateTime(2026, 8, 10),
    );
    expect(goal.success, isTrue);
    expect(service.activeGoalCount, 1);
    await service.toggleGoal(service.goals.single.id);
    expect(service.completedGoalCount, 1);

    final checkIn = await service.submitWeeklyCheckIn(
      effortRating: 5,
      confidenceRating: 4,
      consistencyRating: 4,
      note: 'She is practising independently and sounds more confident.',
    );
    expect(checkIn.success, isTrue);
    expect(service.checkIns.single.pointsAwarded, 9);
    expect(service.canSubmitThisWeek, isFalse);

    final duplicate = await service.submitWeeklyCheckIn(
      effortRating: 5,
      confidenceRating: 5,
      consistencyRating: 5,
      note: 'A second check-in should not be accepted this week.',
    );
    expect(duplicate.success, isFalse);

    final verified = artistScore.verifiedEvents.single;
    expect(verified.type, ArtistScoreActivityType.parentFeedback);
    expect(verified.points, 9);
    expect(verified.verifiedBy, 'Kirti Gupta • Mother');
    expect(service.parentFeedbackPoints, 9);

    final reloaded = ParentHubService(
      artistScoreService: artistScore,
      nowProvider: () => now,
    );
    await reloaded.load();
    expect(reloaded.profile!.relation, ParentRelation.mother);
    expect(reloaded.goals.single.completed, isTrue);
    expect(reloaded.checkIns.single.weekKey, '2026-08-03');
    reloaded.dispose();
    service.dispose();
    artistScore.dispose();
  });

  test('repairs invalid and duplicate saved parent data', () async {
    SharedPreferences.setMockInitialValues({
      'hs_music_parent_hub_v1': '''
        {
          "profile": {
            "parent_name": "Guardian",
            "relation": "unknown",
            "created_at": "2026-08-01T10:00:00.000"
          },
          "goals": [
            {
              "id": "goal-1",
              "title": "Daily riyaaz",
              "due_date": "2026-08-10T00:00:00.000",
              "completed": false,
              "created_at": "2026-08-01T10:00:00.000"
            },
            {
              "id": "goal-1",
              "title": "Duplicate",
              "due_date": "2026-08-12T00:00:00.000",
              "completed": false,
              "created_at": "2026-08-01T10:00:00.000"
            }
          ],
          "check_ins": [
            {
              "id": "check-1",
              "week_key": "2026-08-03",
              "parent_name": "Guardian",
              "relation": "other",
              "effort_rating": 9,
              "confidence_rating": 0,
              "consistency_rating": 3,
              "note": "Good progress",
              "submitted_at": "2026-08-03T10:00:00.000",
              "points_awarded": 99
            },
            {
              "id": "check-2",
              "week_key": "2026-08-03",
              "parent_name": "Guardian",
              "relation": "other",
              "effort_rating": 3,
              "confidence_rating": 3,
              "consistency_rating": 3,
              "note": "Duplicate week",
              "submitted_at": "2026-08-04T10:00:00.000",
              "points_awarded": 6
            }
          ]
        }
      ''',
    });
    final artistScore = ArtistScoreService();
    await artistScore.load();
    final service = ParentHubService(artistScoreService: artistScore);
    await service.load();

    expect(service.profile!.relation, ParentRelation.guardian);
    expect(service.goals.length, 1);
    expect(service.checkIns.length, 1);
    expect(service.checkIns.single.effortRating, 5);
    expect(service.checkIns.single.confidenceRating, 1);
    expect(service.checkIns.single.pointsAwarded, 10);
    service.dispose();
    artistScore.dispose();
  });
}
