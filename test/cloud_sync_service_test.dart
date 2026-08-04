import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/cloud_sync.dart';
import 'package:hs_music_ai/models/session_record.dart';
import 'package:hs_music_ai/services/ai_music_studio_service.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/artist_score_ai_service.dart';
import 'package:hs_music_ai/services/artist_hub_service.dart';
import 'package:hs_music_ai/services/business_hub_service.dart';
import 'package:hs_music_ai/services/cloud_ai_service.dart';
import 'package:hs_music_ai/services/cloud_sync_service.dart';
import 'package:hs_music_ai/services/community_hub_service.dart';
import 'package:hs_music_ai/services/course_learning_service.dart';
import 'package:hs_music_ai/services/guitar_ai_service.dart';
import 'package:hs_music_ai/services/learning_plan_service.dart';
import 'package:hs_music_ai/services/piano_ai_service.dart';
import 'package:hs_music_ai/services/parent_hub_service.dart';
import 'package:hs_music_ai/services/recording_studio_service.dart';
import 'package:hs_music_ai/services/rhythm_service.dart';
import 'package:hs_music_ai/services/session_history_service.dart';
import 'package:hs_music_ai/services/smart_notification_service.dart';
import 'package:hs_music_ai/services/stage_hub_service.dart';
import 'package:hs_music_ai/services/studio_export_service.dart';
import 'package:hs_music_ai/services/student_auth_service.dart';
import 'package:hs_music_ai/services/tanpura_service.dart';
import 'package:hs_music_ai/services/teacher_hub_service.dart';
import 'package:hs_music_ai/services/teacher_review_service.dart';
import 'package:hs_music_ai/services/voice_coach_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('creates a complete offline-first device backup', () async {
    SharedPreferences.setMockInitialValues({});
    final history = SessionHistoryService.instance;
    await history.load();
    await history.clear();
    await history.add(_session());

    final artistScore = ArtistScoreService();
    await artistScore.load();
    final coach = VoiceCoachService();
    await coach.load();
    await coach.setDailyTargetMinutes(30);
    final learningPlan = LearningPlanService();
    await learningPlan.load();
    final notifications = SmartNotificationService(
      learningPlanService: learningPlan,
      voiceCoachService: coach,
    );
    await notifications.load();
    final musicStudio = AiMusicStudioService(
      previewRenderer: (project) async => null,
    );
    await musicStudio.load();
    final tanpura = TanpuraService(renderer: (settings) async => null);
    await tanpura.load();
    final rhythm = RhythmService(renderer: (settings) async => null);
    await rhythm.load();
    final guitar = GuitarAiService();
    await guitar.load();
    final piano = PianoAiService(renderer: _silentPianoRenderer);
    await piano.load();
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
    final artistHub = ArtistHubService(
      authService: auth,
      sessionHistoryService: history,
      artistScoreService: artistScore,
      musicStudioService: musicStudio,
    );
    await artistHub.load();
    final teacherHub = TeacherHubService();
    await teacherHub.load();
    await teacherHub.updateProfile(
      teacherName: 'Meera Sharma',
      specialization: 'Singing',
      branch: 'Preetam Nagar',
      bio: 'Hindustani vocal faculty and performance mentor.',
    );
    final teacherReviews = TeacherReviewService();
    await teacherReviews.load();
    await teacherReviews.submitSession(
      session: _session(),
      studentName: 'Riya Singh',
      course: 'Singing',
      branch: 'Preetam Nagar',
      studentNote: 'Please check my pitch stability.',
    );
    final stageHub = StageHubService(artistScoreService: artistScore);
    await stageHub.load();
    final parentHub = ParentHubService(artistScoreService: artistScore);
    await parentHub.load();
    final recordingStudio = RecordingStudioService();
    await recordingStudio.load();
    await recordingStudio.createProject(
      title: 'Raag Demo',
      bpm: 90,
      keyName: 'C',
    );
    final studioExport = StudioExportService(
      recordingStudioService: recordingStudio,
    );
    await studioExport.load();
    final artistScoreAi = ArtistScoreAiService(
      artistScoreService: artistScore,
      sessionHistoryService: history,
      voiceCoachService: coach,
    );
    await artistScoreAi.load();
    await artistScoreAi.generatePracticePlan(minutes: 30);
    final courseLearning = CourseLearningService(
      artistScoreService: artistScore,
      teacherHubService: teacherHub,
    );
    await courseLearning.load();
    await courseLearning.enrollCourse('singing_foundation');
    final communityHub = CommunityHubService(
      artistScoreService: artistScore,
      courseLearningService: courseLearning,
      stageHubService: stageHub,
    );
    await communityHub.load();
    await communityHub.joinChallenge('lesson_duo');
    final businessHub = BusinessHubService(
      studentAuthService: auth,
      teacherHubService: teacherHub,
      parentHubService: parentHub,
    );
    await businessHub.load();
    final cloudAi = CloudAiService(authService: auth);
    await cloudAi.load();

    final sync = CloudSyncService(
      authService: auth,
      sessionHistoryService: history,
      artistScoreService: artistScore,
      voiceCoachService: coach,
      learningPlanService: learningPlan,
      smartNotificationService: notifications,
      aiMusicStudioService: musicStudio,
      tanpuraService: tanpura,
      rhythmService: rhythm,
      guitarAiService: guitar,
      pianoAiService: piano,
      artistHubService: artistHub,
      teacherHubService: teacherHub,
      teacherReviewService: teacherReviews,
      stageHubService: stageHub,
      parentHubService: parentHub,
      recordingStudioService: recordingStudio,
      studioExportService: studioExport,
      artistScoreAiService: artistScoreAi,
      courseLearningService: courseLearning,
      communityHubService: communityHub,
      businessHubService: businessHub,
      cloudAiService: cloudAi,
    );
    await sync.load();
    final result = await sync.syncNow();

    expect(result.success, isTrue);
    expect(sync.status, CloudSyncStatus.localOnly);
    expect(sync.hasLocalBackup, isTrue);

    final preferences = await SharedPreferences.getInstance();
    final payload = Map<String, dynamic>.from(
      jsonDecode(preferences.getString('hs_music_pending_cloud_snapshot_v1')!)
          as Map,
    );
    expect((payload['sessions'] as List).length, 1);
    expect(payload['voice_coach_daily_target'], 30);
    expect(payload['schema_version'], 20);
    expect(payload['learning_plan'], isA<Map>());
    expect(payload['smart_notifications'], isA<Map>());
    expect(payload['ai_music_studio'], isA<Map>());
    expect(payload['tanpura_studio'], isA<Map>());
    expect(payload['rhythm_studio'], isA<Map>());
    expect(payload['guitar_ai'], isA<Map>());
    expect(payload['piano_ai'], isA<Map>());
    expect(payload['artist_hub'], isA<Map>());
    expect(payload['teacher_hub'], isA<Map>());
    expect(payload['teacher_reviews'], isA<Map>());
    expect(payload['stage_hub'], isA<Map>());
    expect(payload['parent_hub'], isA<Map>());
    expect(payload['recording_studio'], isA<Map>());
    expect(payload['studio_export'], isA<Map>());
    expect(payload['artist_score_ai'], isA<Map>());
    expect(payload['course_learning'], isA<Map>());
    expect(payload['community_hub'], isA<Map>());
    expect(payload['business_hub'], isA<Map>());
    expect(payload['cloud_ai'], isA<Map>());
    cloudAi.dispose();
    businessHub.dispose();
    communityHub.dispose();
    courseLearning.dispose();
    artistScoreAi.dispose();
    studioExport.dispose();
    recordingStudio.dispose();
    parentHub.dispose();
    stageHub.dispose();
    teacherReviews.dispose();
    teacherHub.dispose();
    artistHub.dispose();
    piano.dispose();
    guitar.dispose();
    rhythm.dispose();
    tanpura.dispose();
  });
}

Future<String?> _silentPianoRenderer(
  List<int> midiNotes, {
  required bool simultaneous,
  required int bpm,
  required String cacheKey,
}) async {
  return null;
}

SessionRecord _session() {
  return SessionRecord(
    id: 'sync-session',
    title: 'Vocal AI Practice',
    moduleName: 'Vocal AI',
    completedAt: DateTime(2026, 8, 1, 10),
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
