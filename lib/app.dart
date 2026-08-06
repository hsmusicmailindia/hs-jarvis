import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/main_shell.dart';
import 'screens/notification_center_screen.dart';
import 'services/ai_music_studio_service.dart';
import 'services/artist_score_service.dart';
import 'services/artist_score_ai_service.dart';
import 'services/artist_hub_service.dart';
import 'services/business_hub_service.dart';
import 'services/cloud_ai_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/community_hub_service.dart';
import 'services/course_learning_service.dart';
import 'services/guitar_ai_service.dart';
import 'services/learning_plan_service.dart';
import 'services/piano_ai_service.dart';
import 'services/parent_hub_service.dart';
import 'services/progress_service.dart';
import 'services/recording_studio_service.dart';
import 'services/rhythm_service.dart';
import 'services/session_history_service.dart';
import 'services/smart_notification_service.dart';
import 'services/stage_hub_service.dart';
import 'services/studio_export_service.dart';
import 'services/student_auth_service.dart';
import 'services/tanpura_service.dart';
import 'services/teacher_hub_service.dart';
import 'services/teacher_review_service.dart';
import 'services/voice_coach_service.dart';
import 'theme/app_theme.dart';

final GlobalKey<NavigatorState> hsMusicNavigatorKey =
    GlobalKey<NavigatorState>();

class HsMusicApp extends StatefulWidget {
  const HsMusicApp({super.key});

  @override
  State<HsMusicApp> createState() => _HsMusicAppState();
}

class _HsMusicAppState extends State<HsMusicApp> {
  late final ProgressService _progressService;
  late final ArtistScoreService _artistScoreService;
  late final ArtistScoreAiService _artistScoreAiService;
  late final ArtistHubService _artistHubService;
  late final VoiceCoachService _voiceCoachService;
  late final LearningPlanService _learningPlanService;
  late final SmartNotificationService _notificationService;
  late final AiMusicStudioService _musicStudioService;
  late final TanpuraService _tanpuraService;
  late final RhythmService _rhythmService;
  late final GuitarAiService _guitarAiService;
  late final PianoAiService _pianoAiService;
  late final TeacherHubService _teacherHubService;
  late final TeacherReviewService _teacherReviewService;
  late final StageHubService _stageHubService;
  late final ParentHubService _parentHubService;
  late final RecordingStudioService _recordingStudioService;
  late final StudioExportService _studioExportService;
  late final StudentAuthService _studentAuthService;
  late final CloudSyncService _cloudSyncService;
  late final CloudAiService _cloudAiService;
  late final CourseLearningService _courseLearningService;
  late final CommunityHubService _communityHubService;
  late final BusinessHubService _businessHubService;
  bool _initialLoadComplete = false;
  int _lastMusicStudioRevision = 0;
  int _lastTanpuraRevision = 0;
  int _lastRhythmRevision = 0;
  int _lastGuitarRevision = 0;
  int _lastPianoRevision = 0;
  int _lastArtistHubRevision = 0;
  int _lastTeacherHubRevision = 0;
  int _lastTeacherReviewRevision = 0;
  int _lastStageHubRevision = 0;
  int _lastParentHubRevision = 0;
  int _lastRecordingStudioRevision = 0;
  int _lastStudioExportRevision = 0;
  int _lastArtistScoreAiRevision = 0;
  int _lastCourseLearningRevision = 0;
  int _lastCommunityHubRevision = 0;
  int _lastBusinessHubRevision = 0;
  int _lastCloudAiRevision = 0;
  final SessionHistoryService _sessionHistory = SessionHistoryService.instance;

  @override
  void initState() {
    super.initState();
    _progressService = ProgressService();
    _artistScoreService = ArtistScoreService();
    _voiceCoachService = VoiceCoachService();
    _artistScoreAiService = ArtistScoreAiService(
      artistScoreService: _artistScoreService,
      sessionHistoryService: _sessionHistory,
      voiceCoachService: _voiceCoachService,
    );
    _learningPlanService = LearningPlanService();
    _notificationService = SmartNotificationService(
      learningPlanService: _learningPlanService,
      voiceCoachService: _voiceCoachService,
      onNotificationTap: _openNotificationFromSystem,
    );
    _musicStudioService = AiMusicStudioService();
    _tanpuraService = TanpuraService(historyService: _sessionHistory);
    _rhythmService = RhythmService(historyService: _sessionHistory);
    _guitarAiService = GuitarAiService(historyService: _sessionHistory);
    _pianoAiService = PianoAiService(historyService: _sessionHistory);
    _teacherHubService = TeacherHubService();
    _courseLearningService = CourseLearningService(
      artistScoreService: _artistScoreService,
      teacherHubService: _teacherHubService,
    );
    _teacherReviewService = TeacherReviewService(
      artistScoreService: _artistScoreService,
    );
    _stageHubService = StageHubService(artistScoreService: _artistScoreService);
    _communityHubService = CommunityHubService(
      artistScoreService: _artistScoreService,
      courseLearningService: _courseLearningService,
      stageHubService: _stageHubService,
    );
    _parentHubService = ParentHubService(
      artistScoreService: _artistScoreService,
    );
    _recordingStudioService = RecordingStudioService();
    _studioExportService = StudioExportService(
      recordingStudioService: _recordingStudioService,
    );
    _studentAuthService = StudentAuthService();
    _cloudAiService = CloudAiService(authService: _studentAuthService);
    _businessHubService = BusinessHubService(
      studentAuthService: _studentAuthService,
      teacherHubService: _teacherHubService,
      parentHubService: _parentHubService,
    );
    _artistHubService = ArtistHubService(
      authService: _studentAuthService,
      sessionHistoryService: _sessionHistory,
      artistScoreService: _artistScoreService,
      musicStudioService: _musicStudioService,
    );
    _cloudSyncService = CloudSyncService(
      authService: _studentAuthService,
      sessionHistoryService: _sessionHistory,
      artistScoreService: _artistScoreService,
      voiceCoachService: _voiceCoachService,
      learningPlanService: _learningPlanService,
      smartNotificationService: _notificationService,
      aiMusicStudioService: _musicStudioService,
      tanpuraService: _tanpuraService,
      rhythmService: _rhythmService,
      guitarAiService: _guitarAiService,
      pianoAiService: _pianoAiService,
      artistHubService: _artistHubService,
      teacherHubService: _teacherHubService,
      teacherReviewService: _teacherReviewService,
      stageHubService: _stageHubService,
      parentHubService: _parentHubService,
      recordingStudioService: _recordingStudioService,
      studioExportService: _studioExportService,
      artistScoreAiService: _artistScoreAiService,
      courseLearningService: _courseLearningService,
      communityHubService: _communityHubService,
      businessHubService: _businessHubService,
      cloudAiService: _cloudAiService,
    );
    _sessionHistory.addListener(_syncFromHistory);
    _learningPlanService.addListener(_syncLearningPlanChanges);
    _notificationService.addListener(_syncNotificationChanges);
    _musicStudioService.addListener(_syncMusicStudioChanges);
    _tanpuraService.addListener(_syncTanpuraChanges);
    _rhythmService.addListener(_syncRhythmChanges);
    _guitarAiService.addListener(_syncGuitarChanges);
    _pianoAiService.addListener(_syncPianoChanges);
    _artistHubService.addListener(_syncArtistHubChanges);
    _teacherHubService.addListener(_syncTeacherHubChanges);
    _teacherReviewService.addListener(_syncTeacherReviewChanges);
    _stageHubService.addListener(_syncStageHubChanges);
    _parentHubService.addListener(_syncParentHubChanges);
    _recordingStudioService.addListener(_syncRecordingStudioChanges);
    _studioExportService.addListener(_syncStudioExportChanges);
    _artistScoreAiService.addListener(_syncArtistScoreAiChanges);
    _courseLearningService.addListener(_syncCourseLearningChanges);
    _communityHubService.addListener(_syncCommunityHubChanges);
    _businessHubService.addListener(_syncBusinessHubChanges);
    _cloudAiService.addListener(_syncCloudAiChanges);
    _loadSavedData();
  }

  void _openNotificationFromSystem(String? payload) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = hsMusicNavigatorKey.currentState;
      if (navigator == null) return;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const NotificationCenterScreen(),
        ),
      );
    });
  }

  Future<void> _loadSavedData() async {
    await Future.wait([
      _sessionHistory.load(),
      _artistScoreService.load(),
      _voiceCoachService.load(),
      _learningPlanService.load(),
      _studentAuthService.load(),
      _musicStudioService.load(),
      _tanpuraService.load(),
      _rhythmService.load(),
      _guitarAiService.load(),
      _pianoAiService.load(),
      _artistHubService.load(),
      _teacherHubService.load(),
      _teacherReviewService.load(),
      _stageHubService.load(),
      _parentHubService.load(),
      _recordingStudioService.load(),
      _studioExportService.load(),
      _artistScoreAiService.load(),
      _courseLearningService.load(),
      _communityHubService.load(),
      _businessHubService.load(),
      _cloudAiService.load(),
    ]);
    await _courseLearningService.syncFromTeacherHub();
    if (!_learningPlanService.hasSavedPlan &&
        _learningPlanService.settings.dailyMinutes !=
            _voiceCoachService.dailyTargetMinutes) {
      final settings = _learningPlanService.settings;
      await _learningPlanService.configure(
        goal: settings.goal,
        level: settings.level,
        preferredWeekdays: settings.preferredWeekdays,
        dailyMinutes: _voiceCoachService.dailyTargetMinutes,
      );
    }
    _syncFromHistory();
    await _notificationService.load();
    await _cloudSyncService.load();
    _initialLoadComplete = true;
  }

  void _syncFromHistory() {
    _progressService.syncFromSessionRecords(_sessionHistory.sessions);
    _artistScoreService.syncFromSessions(_sessionHistory.sessions);
    _voiceCoachService.syncFromSessions(_sessionHistory.sessions);
    _learningPlanService.syncFromSessions(_sessionHistory.sessions);
    unawaited(_notificationService.refresh());
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncLearningPlanChanges() {
    unawaited(_notificationService.refresh(reschedule: true));
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncNotificationChanges() {
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncMusicStudioChanges() {
    final revision = _musicStudioService.dataRevision;
    if (revision == _lastMusicStudioRevision) return;
    _lastMusicStudioRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncTanpuraChanges() {
    final revision = _tanpuraService.dataRevision;
    if (revision == _lastTanpuraRevision) return;
    _lastTanpuraRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncRhythmChanges() {
    final revision = _rhythmService.dataRevision;
    if (revision == _lastRhythmRevision) return;
    _lastRhythmRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncGuitarChanges() {
    final revision = _guitarAiService.dataRevision;
    if (revision == _lastGuitarRevision) return;
    _lastGuitarRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncPianoChanges() {
    final revision = _pianoAiService.dataRevision;
    if (revision == _lastPianoRevision) return;
    _lastPianoRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncArtistHubChanges() {
    final revision = _artistHubService.dataRevision;
    if (revision == _lastArtistHubRevision) return;
    _lastArtistHubRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncTeacherHubChanges() {
    final revision = _teacherHubService.dataRevision;
    if (revision == _lastTeacherHubRevision) return;
    _lastTeacherHubRevision = revision;
    unawaited(_courseLearningService.syncFromTeacherHub());
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncTeacherReviewChanges() {
    final revision = _teacherReviewService.dataRevision;
    if (revision == _lastTeacherReviewRevision) return;
    _lastTeacherReviewRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncStageHubChanges() {
    final revision = _stageHubService.dataRevision;
    if (revision == _lastStageHubRevision) return;
    _lastStageHubRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncParentHubChanges() {
    final revision = _parentHubService.dataRevision;
    if (revision == _lastParentHubRevision) return;
    _lastParentHubRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncRecordingStudioChanges() {
    final revision = _recordingStudioService.dataRevision;
    if (revision == _lastRecordingStudioRevision) return;
    _lastRecordingStudioRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncStudioExportChanges() {
    final revision = _studioExportService.dataRevision;
    if (revision == _lastStudioExportRevision) return;
    _lastStudioExportRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncArtistScoreAiChanges() {
    final revision = _artistScoreAiService.dataRevision;
    if (revision == _lastArtistScoreAiRevision) return;
    _lastArtistScoreAiRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncCourseLearningChanges() {
    final revision = _courseLearningService.dataRevision;
    if (revision == _lastCourseLearningRevision) return;
    _lastCourseLearningRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncCommunityHubChanges() {
    final revision = _communityHubService.dataRevision;
    if (revision == _lastCommunityHubRevision) return;
    _lastCommunityHubRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncBusinessHubChanges() {
    final revision = _businessHubService.dataRevision;
    if (revision == _lastBusinessHubRevision) return;
    _lastBusinessHubRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  void _syncCloudAiChanges() {
    final revision = _cloudAiService.dataRevision;
    if (revision == _lastCloudAiRevision) return;
    _lastCloudAiRevision = revision;
    if (_initialLoadComplete) {
      unawaited(_cloudSyncService.markLocalChanges());
    }
  }

  @override
  void dispose() {
    _sessionHistory.removeListener(_syncFromHistory);
    _learningPlanService.removeListener(_syncLearningPlanChanges);
    _notificationService.removeListener(_syncNotificationChanges);
    _musicStudioService.removeListener(_syncMusicStudioChanges);
    _tanpuraService.removeListener(_syncTanpuraChanges);
    _rhythmService.removeListener(_syncRhythmChanges);
    _guitarAiService.removeListener(_syncGuitarChanges);
    _pianoAiService.removeListener(_syncPianoChanges);
    _artistHubService.removeListener(_syncArtistHubChanges);
    _teacherHubService.removeListener(_syncTeacherHubChanges);
    _teacherReviewService.removeListener(_syncTeacherReviewChanges);
    _stageHubService.removeListener(_syncStageHubChanges);
    _parentHubService.removeListener(_syncParentHubChanges);
    _recordingStudioService.removeListener(_syncRecordingStudioChanges);
    _studioExportService.removeListener(_syncStudioExportChanges);
    _artistScoreAiService.removeListener(_syncArtistScoreAiChanges);
    _courseLearningService.removeListener(_syncCourseLearningChanges);
    _communityHubService.removeListener(_syncCommunityHubChanges);
    _businessHubService.removeListener(_syncBusinessHubChanges);
    _cloudAiService.removeListener(_syncCloudAiChanges);
    _progressService.dispose();
    _artistHubService.dispose();
    _businessHubService.dispose();
    _teacherHubService.dispose();
    _teacherReviewService.dispose();
    _communityHubService.dispose();
    _stageHubService.dispose();
    _parentHubService.dispose();
    _recordingStudioService.dispose();
    _studioExportService.dispose();
    _artistScoreAiService.dispose();
    _courseLearningService.dispose();
    _artistScoreService.dispose();
    _voiceCoachService.dispose();
    _learningPlanService.dispose();
    _notificationService.dispose();
    _musicStudioService.dispose();
    _tanpuraService.dispose();
    _rhythmService.dispose();
    _guitarAiService.dispose();
    _pianoAiService.dispose();
    _studentAuthService.dispose();
    _cloudSyncService.dispose();
    _cloudAiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StudentAuthScope(
      notifier: _studentAuthService,
      child: CloudAiScope(
        notifier: _cloudAiService,
        child: CloudSyncScope(
          notifier: _cloudSyncService,
          child: LearningPlanScope(
            notifier: _learningPlanService,
            child: CourseLearningScope(
              notifier: _courseLearningService,
              child: NotificationScope(
                notifier: _notificationService,
                child: AiMusicStudioScope(
                  notifier: _musicStudioService,
                  child: TanpuraScope(
                    notifier: _tanpuraService,
                    child: RhythmScope(
                      notifier: _rhythmService,
                      child: GuitarAiScope(
                        notifier: _guitarAiService,
                        child: PianoAiScope(
                          notifier: _pianoAiService,
                          child: StudioExportScope(
                            notifier: _studioExportService,
                            child: RecordingStudioScope(
                              notifier: _recordingStudioService,
                              child: ParentHubScope(
                                notifier: _parentHubService,
                                child: BusinessHubScope(
                                  notifier: _businessHubService,
                                  child: StageHubScope(
                                    notifier: _stageHubService,
                                    child: CommunityHubScope(
                                      notifier: _communityHubService,
                                      child: TeacherReviewScope(
                                        notifier: _teacherReviewService,
                                        child: TeacherHubScope(
                                          notifier: _teacherHubService,
                                          child: ArtistHubScope(
                                            notifier: _artistHubService,
                                            child: VoiceCoachScope(
                                              notifier: _voiceCoachService,
                                              child: ArtistScoreAiScope(
                                                notifier: _artistScoreAiService,
                                                child: ArtistScoreScope(
                                                  notifier: _artistScoreService,
                                                  child: ProgressScope(
                                                    notifier: _progressService,
                                                    child: MaterialApp(
                                                      navigatorKey:
                                                          hsMusicNavigatorKey,
                                                      debugShowCheckedModeBanner:
                                                          false,
                                                      title: 'HS MUSIC AI',
                                                      theme: AppTheme.darkTheme,
                                                      home: const MainShell(),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CloudAiScope extends InheritedNotifier<CloudAiService> {
  const CloudAiScope({
    required CloudAiService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static CloudAiService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CloudAiScope>();
    assert(scope != null, 'CloudAiScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class BusinessHubScope extends InheritedNotifier<BusinessHubService> {
  const BusinessHubScope({
    required BusinessHubService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static BusinessHubService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<BusinessHubScope>();
    assert(scope != null, 'BusinessHubScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class CommunityHubScope extends InheritedNotifier<CommunityHubService> {
  const CommunityHubScope({
    required CommunityHubService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static CommunityHubService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<CommunityHubScope>();
    assert(scope != null, 'CommunityHubScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class CourseLearningScope extends InheritedNotifier<CourseLearningService> {
  const CourseLearningScope({
    required CourseLearningService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static CourseLearningService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<CourseLearningScope>();
    assert(
      scope != null,
      'CourseLearningScope was not found above this widget.',
    );
    return scope!.notifier!;
  }
}

class ArtistScoreAiScope extends InheritedNotifier<ArtistScoreAiService> {
  const ArtistScoreAiScope({
    required ArtistScoreAiService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static ArtistScoreAiService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ArtistScoreAiScope>();
    assert(
      scope != null,
      'ArtistScoreAiScope was not found above this widget.',
    );
    return scope!.notifier!;
  }
}

class StudioExportScope extends InheritedNotifier<StudioExportService> {
  const StudioExportScope({
    required StudioExportService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static StudioExportService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<StudioExportScope>();
    assert(scope != null, 'StudioExportScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class RecordingStudioScope extends InheritedNotifier<RecordingStudioService> {
  const RecordingStudioScope({
    required RecordingStudioService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static RecordingStudioService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<RecordingStudioScope>();
    assert(
      scope != null,
      'RecordingStudioScope was not found above this widget.',
    );
    return scope!.notifier!;
  }
}

class ParentHubScope extends InheritedNotifier<ParentHubService> {
  const ParentHubScope({
    required ParentHubService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static ParentHubService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ParentHubScope>();
    assert(scope != null, 'ParentHubScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class StageHubScope extends InheritedNotifier<StageHubService> {
  const StageHubScope({
    required StageHubService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static StageHubService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StageHubScope>();
    assert(scope != null, 'StageHubScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class TeacherReviewScope extends InheritedNotifier<TeacherReviewService> {
  const TeacherReviewScope({
    required TeacherReviewService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static TeacherReviewService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<TeacherReviewScope>();
    assert(
      scope != null,
      'TeacherReviewScope was not found above this widget.',
    );
    return scope!.notifier!;
  }
}

class TeacherHubScope extends InheritedNotifier<TeacherHubService> {
  const TeacherHubScope({
    required TeacherHubService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static TeacherHubService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TeacherHubScope>();
    assert(scope != null, 'TeacherHubScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class ArtistHubScope extends InheritedNotifier<ArtistHubService> {
  const ArtistHubScope({
    required ArtistHubService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static ArtistHubService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ArtistHubScope>();
    assert(scope != null, 'ArtistHubScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class PianoAiScope extends InheritedNotifier<PianoAiService> {
  const PianoAiScope({
    required PianoAiService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static PianoAiService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PianoAiScope>();
    assert(scope != null, 'PianoAiScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class GuitarAiScope extends InheritedNotifier<GuitarAiService> {
  const GuitarAiScope({
    required GuitarAiService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static GuitarAiService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GuitarAiScope>();
    assert(scope != null, 'GuitarAiScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class RhythmScope extends InheritedNotifier<RhythmService> {
  const RhythmScope({
    required RhythmService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static RhythmService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RhythmScope>();
    assert(scope != null, 'RhythmScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class TanpuraScope extends InheritedNotifier<TanpuraService> {
  const TanpuraScope({
    required TanpuraService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static TanpuraService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TanpuraScope>();
    assert(scope != null, 'TanpuraScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class AiMusicStudioScope extends InheritedNotifier<AiMusicStudioService> {
  const AiMusicStudioScope({
    required AiMusicStudioService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static AiMusicStudioService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AiMusicStudioScope>();
    assert(
      scope != null,
      'AiMusicStudioScope was not found above this widget.',
    );
    return scope!.notifier!;
  }
}

class NotificationScope extends InheritedNotifier<SmartNotificationService> {
  const NotificationScope({
    required SmartNotificationService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static SmartNotificationService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<NotificationScope>();
    assert(scope != null, 'NotificationScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class LearningPlanScope extends InheritedNotifier<LearningPlanService> {
  const LearningPlanScope({
    required LearningPlanService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static LearningPlanService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<LearningPlanScope>();
    assert(scope != null, 'LearningPlanScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class StudentAuthScope extends InheritedNotifier<StudentAuthService> {
  const StudentAuthScope({
    required StudentAuthService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static StudentAuthService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<StudentAuthScope>();
    assert(scope != null, 'StudentAuthScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class CloudSyncScope extends InheritedNotifier<CloudSyncService> {
  const CloudSyncScope({
    required CloudSyncService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static CloudSyncService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CloudSyncScope>();
    assert(scope != null, 'CloudSyncScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class VoiceCoachScope extends InheritedNotifier<VoiceCoachService> {
  const VoiceCoachScope({
    required VoiceCoachService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static VoiceCoachService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VoiceCoachScope>();
    assert(scope != null, 'VoiceCoachScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class ArtistScoreScope extends InheritedNotifier<ArtistScoreService> {
  const ArtistScoreScope({
    required ArtistScoreService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static ArtistScoreService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ArtistScoreScope>();
    assert(scope != null, 'ArtistScoreScope was not found above this widget.');
    return scope!.notifier!;
  }
}

class ProgressScope extends InheritedNotifier<ProgressService> {
  const ProgressScope({
    required ProgressService notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static ProgressService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ProgressScope>();
    assert(scope != null, 'ProgressScope was not found above this widget.');
    return scope!.notifier!;
  }
}
