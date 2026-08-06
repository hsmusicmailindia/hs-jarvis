import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/artist_score.dart';
import 'package:hs_music_ai/models/community.dart';
import 'package:hs_music_ai/models/stage_hub.dart';
import 'package:hs_music_ai/models/student_profile.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/community_hub_service.dart';
import 'package:hs_music_ai/services/course_learning_service.dart';
import 'package:hs_music_ai/services/stage_hub_service.dart';
import 'package:hs_music_ai/services/teacher_hub_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('challenge progress, reward and persistence work end to end', () async {
    SharedPreferences.setMockInitialValues({});
    final services = await _services();
    final community = services.community;
    final course = services.course;

    final joined = await community.joinChallenge('lesson_duo');
    expect(joined.success, isTrue);

    await course.enrollCourse('singing_foundation');
    final lessons = course.courseById('singing_foundation')!.lessons;
    await course.completeLesson('singing_foundation', lessons[0].id);
    await course.completeLesson('singing_foundation', lessons[1].id);

    final challenge = community.challengeById('lesson_duo')!;
    expect(community.currentValueFor(challenge), 2);
    expect(community.canClaim(challenge), isTrue);

    final reward = await community.claimChallengeReward(challenge.id);
    expect(reward.success, isTrue);
    expect(community.progressFor(challenge.id)!.rewardAwarded, isTrue);
    expect(
      services.artistScore.verifiedEvents
          .where(
            (event) => event.type == ArtistScoreActivityType.communityChallenge,
          )
          .length,
      1,
    );

    final duplicate = await community.claimChallengeReward(challenge.id);
    expect(duplicate.success, isTrue);
    expect(
      services.artistScore.verifiedEvents
          .where(
            (event) => event.type == ArtistScoreActivityType.communityChallenge,
          )
          .length,
      1,
    );

    final restored = CommunityHubService(
      artistScoreService: services.artistScore,
      courseLearningService: course,
      stageHubService: services.stage,
      nowProvider: () => DateTime(2026, 8, 2, 10),
    );
    await restored.load();
    expect(restored.progressFor(challenge.id)!.rewardAwarded, isTrue);

    restored.dispose();
    services.dispose();
  });

  test('competition workflow awards a verified placement only once', () async {
    SharedPreferences.setMockInitialValues({});
    final services = await _services();
    final competition = services.community.competitions.first;

    expect(
      (await services.community.joinCompetition(competition.id)).success,
      isTrue,
    );
    expect(
      (await services.community.submitCompetition(
        competitionId: competition.id,
        title: 'Raag Yaman Evening',
        note: 'Live vocal entry',
      )).success,
      isTrue,
    );
    expect(
      (await services.community.verifyCompetitionResult(
        competitionId: competition.id,
        status: CommunityCompetitionStatus.finalist,
      )).success,
      isTrue,
    );
    expect(
      (await services.community.verifyCompetitionResult(
        competitionId: competition.id,
        status: CommunityCompetitionStatus.winner,
      )).success,
      isTrue,
    );

    expect(
      services.artistScore.verifiedEvents
          .where(
            (event) =>
                event.type == ArtistScoreActivityType.competitionPlacement,
          )
          .length,
      1,
    );
    expect(
      services.community.entryFor(competition.id)!.status,
      CommunityCompetitionStatus.winner,
    );

    services.dispose();
  });

  test('leaderboard filters and BlueMoon events use live app data', () async {
    SharedPreferences.setMockInitialValues({});
    final services = await _services();
    await services.stage.createEvent(
      title: 'BlueMoon August Stage',
      type: StageEventType.blueMoon,
      date: DateTime(2026, 8, 20, 18),
      venue: 'HS MUSIC Auditorium',
      branch: 'Preetam Nagar',
      description: 'Monthly student showcase.',
      maxSlots: 30,
    );

    expect(services.community.blueMoonEvents, hasLength(1));
    final allArtists = services.community.leaderboard(
      period: CommunityLeaderboardPeriod.weekly,
      scope: CommunityLeaderboardScope.allArtists,
      profile: _profile,
    );
    final branchArtists = services.community.leaderboard(
      period: CommunityLeaderboardPeriod.weekly,
      scope: CommunityLeaderboardScope.branch,
      profile: _profile,
    );
    expect(allArtists.any((item) => item.artist.isCurrentUser), isTrue);
    expect(branchArtists.length, lessThan(allArtists.length));
    expect(
      branchArtists.every((item) => item.artist.branch == 'Preetam Nagar'),
      isTrue,
    );

    services.dispose();
  });
}

final _profile = StudentProfile(
  id: 'artist_1',
  fullName: 'Riya Singh',
  email: 'riya@example.com',
  phone: '',
  course: 'Singing',
  branch: 'Preetam Nagar',
  createdAt: DateTime(2026, 8, 1),
  cloudBacked: false,
);

Future<_CommunityTestServices> _services() async {
  final artistScore = ArtistScoreService();
  await artistScore.load();
  final teacher = TeacherHubService();
  await teacher.load();
  final course = CourseLearningService(
    artistScoreService: artistScore,
    teacherHubService: teacher,
    nowProvider: () => DateTime(2026, 8, 2, 10),
  );
  await course.load();
  final stage = StageHubService(
    artistScoreService: artistScore,
    nowProvider: () => DateTime(2026, 8, 2, 10),
  );
  await stage.load();
  final community = CommunityHubService(
    artistScoreService: artistScore,
    courseLearningService: course,
    stageHubService: stage,
    nowProvider: () => DateTime(2026, 8, 2, 10),
  );
  await community.load();
  return _CommunityTestServices(
    artistScore: artistScore,
    teacher: teacher,
    course: course,
    stage: stage,
    community: community,
  );
}

class _CommunityTestServices {
  const _CommunityTestServices({
    required this.artistScore,
    required this.teacher,
    required this.course,
    required this.stage,
    required this.community,
  });

  final ArtistScoreService artistScore;
  final TeacherHubService teacher;
  final CourseLearningService course;
  final StageHubService stage;
  final CommunityHubService community;

  void dispose() {
    community.dispose();
    stage.dispose();
    course.dispose();
    teacher.dispose();
    artistScore.dispose();
  }
}
