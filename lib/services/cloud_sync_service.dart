import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_score.dart';
import '../models/cloud_sync.dart';
import '../models/session_record.dart';
import 'ai_music_studio_service.dart';
import 'artist_score_service.dart';
import 'artist_score_ai_service.dart';
import 'artist_hub_service.dart';
import 'business_hub_service.dart';
import 'cloud_ai_service.dart';
import 'cloud_backend.dart';
import 'community_hub_service.dart';
import 'course_learning_service.dart';
import 'guitar_ai_service.dart';
import 'learning_plan_service.dart';
import 'piano_ai_service.dart';
import 'parent_hub_service.dart';
import 'recording_studio_service.dart';
import 'rhythm_service.dart';
import 'session_history_service.dart';
import 'smart_notification_service.dart';
import 'stage_hub_service.dart';
import 'studio_export_service.dart';
import 'student_auth_service.dart';
import 'tanpura_service.dart';
import 'teacher_hub_service.dart';
import 'teacher_review_service.dart';
import 'voice_coach_service.dart';

class CloudSyncService extends ChangeNotifier {
  CloudSyncService({
    required StudentAuthService authService,
    required SessionHistoryService sessionHistoryService,
    required ArtistScoreService artistScoreService,
    required VoiceCoachService voiceCoachService,
    required LearningPlanService learningPlanService,
    required SmartNotificationService smartNotificationService,
    required AiMusicStudioService aiMusicStudioService,
    required TanpuraService tanpuraService,
    required RhythmService rhythmService,
    required GuitarAiService guitarAiService,
    required PianoAiService pianoAiService,
    required ArtistHubService artistHubService,
    required TeacherHubService teacherHubService,
    required TeacherReviewService teacherReviewService,
    required StageHubService stageHubService,
    required ParentHubService parentHubService,
    required RecordingStudioService recordingStudioService,
    required StudioExportService studioExportService,
    required ArtistScoreAiService artistScoreAiService,
    required CourseLearningService courseLearningService,
    required CommunityHubService communityHubService,
    required BusinessHubService businessHubService,
    required CloudAiService cloudAiService,
  }) : _authService = authService,
       _sessionHistoryService = sessionHistoryService,
       _artistScoreService = artistScoreService,
       _voiceCoachService = voiceCoachService,
       _learningPlanService = learningPlanService,
       _smartNotificationService = smartNotificationService,
       _aiMusicStudioService = aiMusicStudioService,
       _tanpuraService = tanpuraService,
       _rhythmService = rhythmService,
       _guitarAiService = guitarAiService,
       _pianoAiService = pianoAiService,
       _artistHubService = artistHubService,
       _teacherHubService = teacherHubService,
       _teacherReviewService = teacherReviewService,
       _stageHubService = stageHubService,
       _parentHubService = parentHubService,
       _recordingStudioService = recordingStudioService,
       _studioExportService = studioExportService,
       _artistScoreAiService = artistScoreAiService,
       _courseLearningService = courseLearningService,
       _communityHubService = communityHubService,
       _businessHubService = businessHubService,
       _cloudAiService = cloudAiService;

  static const _snapshotKey = 'hs_music_pending_cloud_snapshot_v1';
  static const _lastSyncKey = 'hs_music_last_cloud_sync_v1';
  static const _lastLocalChangeKey = 'hs_music_last_local_change_v1';

  final StudentAuthService _authService;
  final SessionHistoryService _sessionHistoryService;
  final ArtistScoreService _artistScoreService;
  final VoiceCoachService _voiceCoachService;
  final LearningPlanService _learningPlanService;
  final SmartNotificationService _smartNotificationService;
  final AiMusicStudioService _aiMusicStudioService;
  final TanpuraService _tanpuraService;
  final RhythmService _rhythmService;
  final GuitarAiService _guitarAiService;
  final PianoAiService _pianoAiService;
  final ArtistHubService _artistHubService;
  final TeacherHubService _teacherHubService;
  final TeacherReviewService _teacherReviewService;
  final StageHubService _stageHubService;
  final ParentHubService _parentHubService;
  final RecordingStudioService _recordingStudioService;
  final StudioExportService _studioExportService;
  final ArtistScoreAiService _artistScoreAiService;
  final CourseLearningService _courseLearningService;
  final CommunityHubService _communityHubService;
  final BusinessHubService _businessHubService;
  final CloudAiService _cloudAiService;

  CloudSyncStatus _status = CloudSyncStatus.localOnly;
  DateTime? _lastSyncAt;
  String? _errorMessage;
  bool _hasLocalBackup = false;
  bool _busy = false;
  bool _restoringFromCloud = false;
  DateTime? _lastLocalChangeAt;
  DateTime? _latestCloudBackupAt;
  Timer? _autoSyncTimer;

  CloudSyncStatus get status => _status;
  DateTime? get lastSyncAt => _lastSyncAt;
  String? get errorMessage => _errorMessage;
  bool get hasLocalBackup => _hasLocalBackup;
  bool get isBusy => _busy;
  bool get cloudReady => _authService.canCloudSync;
  DateTime? get latestCloudBackupAt => _latestCloudBackupAt;
  String get statusLabel => _status.label;

  String get lastSyncLabel {
    final value = _lastSyncAt;
    if (value == null) return 'Not synced yet';
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month}/${local.year} at $hour:$minute';
  }

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final rawLastSync = preferences.getString(_lastSyncKey);
    _lastSyncAt = DateTime.tryParse(rawLastSync ?? '');
    _lastLocalChangeAt = DateTime.tryParse(
      preferences.getString(_lastLocalChangeKey) ?? '',
    );
    _hasLocalBackup = preferences.getString(_snapshotKey)?.isNotEmpty == true;
    if (_authService.canCloudSync && _lastSyncAt != null) {
      _status = CloudSyncStatus.synced;
    } else if (_authService.canCloudSync && _hasLocalBackup) {
      _status = CloudSyncStatus.pending;
    } else {
      _status = CloudSyncStatus.localOnly;
    }
    notifyListeners();
  }

  Future<void> markLocalChanges() async {
    if (_restoringFromCloud) return;
    _lastLocalChangeAt = DateTime.now().toUtc();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _lastLocalChangeKey,
      _lastLocalChangeAt!.toIso8601String(),
    );
    await _saveSnapshot();
    _status = _authService.canCloudSync
        ? CloudSyncStatus.pending
        : CloudSyncStatus.localOnly;
    _errorMessage = null;
    notifyListeners();
    _scheduleAutoSync();
  }

  Future<SyncActionResult> saveDeviceBackup() async {
    _lastLocalChangeAt = DateTime.now().toUtc();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _lastLocalChangeKey,
      _lastLocalChangeAt!.toIso8601String(),
    );
    await _saveSnapshot();
    _status = _authService.canCloudSync
        ? CloudSyncStatus.pending
        : CloudSyncStatus.localOnly;
    _errorMessage = null;
    notifyListeners();
    return const SyncActionResult(
      success: true,
      message: 'Your latest practice data is backed up on this device.',
    );
  }

  Future<SyncActionResult> syncNow({bool overwriteNewerCloud = false}) async {
    if (!_authService.isSignedIn) {
      return const SyncActionResult(
        success: false,
        message: 'Sign in before syncing your data.',
      );
    }

    await _saveSnapshot();
    if (!_authService.canCloudSync || CloudBackend.client == null) {
      _status = CloudSyncStatus.localOnly;
      notifyListeners();
      return const SyncActionResult(
        success: true,
        message:
            'Device backup updated. Cloud sync activates after Supabase setup.',
      );
    }

    _setBusy(true, CloudSyncStatus.syncing);
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_snapshotKey)!;
      final payload = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final profile = _authService.profile!;
      final now = DateTime.now().toUtc();
      final remote = await CloudBackend.client!
          .from('student_sync')
          .select('updated_at')
          .eq('user_id', profile.id)
          .maybeSingle();
      final remoteUpdatedAt = DateTime.tryParse(
        remote?['updated_at'] as String? ?? '',
      );
      _latestCloudBackupAt = remoteUpdatedAt;
      final knownSync = _lastSyncAt;
      final remoteIsNewer =
          remoteUpdatedAt != null &&
          (knownSync == null || remoteUpdatedAt.isAfter(knownSync));
      if (remoteIsNewer && !overwriteNewerCloud) {
        _status = CloudSyncStatus.pending;
        _errorMessage =
            'A newer backup exists on another device. Restore it or choose Keep this device.';
        return SyncActionResult(
          success: false,
          message: _errorMessage!,
          requiresDecision: true,
        );
      }
      await CloudBackend.client!.from('student_sync').upsert({
        'user_id': profile.id,
        'payload': payload,
        'updated_at': now.toIso8601String(),
      }, onConflict: 'user_id');

      _lastSyncAt = now;
      _latestCloudBackupAt = now;
      _lastLocalChangeAt = null;
      _status = CloudSyncStatus.synced;
      _errorMessage = null;
      _hasLocalBackup = true;
      await preferences.setString(_lastSyncKey, now.toIso8601String());
      await preferences.remove(_lastLocalChangeKey);
      return const SyncActionResult(
        success: true,
        message: 'Cloud backup completed successfully.',
      );
    } catch (error) {
      _status = CloudSyncStatus.error;
      _errorMessage = _friendlyError(error);
      return SyncActionResult(success: false, message: _errorMessage!);
    } finally {
      _setBusy(false, _status);
    }
  }

  Future<SyncActionResult> restoreFromCloud() async {
    if (!_authService.canCloudSync || CloudBackend.client == null) {
      return const SyncActionResult(
        success: false,
        message: 'Connect a cloud account before restoring data.',
      );
    }

    _setBusy(true, CloudSyncStatus.restoring);
    _restoringFromCloud = true;
    try {
      final profile = _authService.profile!;
      final row = await CloudBackend.client!
          .from('student_sync')
          .select('payload, updated_at')
          .eq('user_id', profile.id)
          .maybeSingle();
      if (row == null) {
        _status = CloudSyncStatus.pending;
        return const SyncActionResult(
          success: false,
          message: 'No cloud backup exists for this account yet.',
        );
      }

      final payload = Map<String, dynamic>.from(row['payload'] as Map);
      final sessions = (payload['sessions'] as List<dynamic>? ?? const [])
          .map(
            (item) =>
                SessionRecord.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
      final verifiedEvents =
          (payload['verified_artist_score_events'] as List<dynamic>? ??
                  const [])
              .map(
                (item) => ArtistScoreEvent.fromMap(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();
      final dailyTarget =
          (payload['voice_coach_daily_target'] as num?)?.toInt() ?? 20;
      final learningPlan = payload['learning_plan'];
      final notifications = payload['smart_notifications'];
      final musicStudio = payload['ai_music_studio'];
      final tanpuraStudio = payload['tanpura_studio'];
      final rhythmStudio = payload['rhythm_studio'];
      final guitarAi = payload['guitar_ai'];
      final pianoAi = payload['piano_ai'];
      final artistHub = payload['artist_hub'];
      final teacherHub = payload['teacher_hub'];
      final teacherReviews = payload['teacher_reviews'];
      final stageHub = payload['stage_hub'];
      final parentHub = payload['parent_hub'];
      final recordingStudio = payload['recording_studio'];
      final studioExport = payload['studio_export'];
      final artistScoreAi = payload['artist_score_ai'];
      final courseLearning = payload['course_learning'];
      final communityHub = payload['community_hub'];
      final businessHub = payload['business_hub'];
      final cloudAi = payload['cloud_ai'];

      await _sessionHistoryService.replaceFromSync(sessions);
      await _artistScoreService.replaceVerifiedActivitiesFromSync(
        verifiedEvents,
      );
      await _voiceCoachService.replaceDailyTargetFromSync(dailyTarget);
      if (learningPlan is Map) {
        await _learningPlanService.replaceFromSync(
          Map<String, dynamic>.from(learningPlan),
        );
      }
      if (notifications is Map) {
        await _smartNotificationService.replaceFromSync(
          Map<String, dynamic>.from(notifications),
        );
      }
      if (musicStudio is Map) {
        await _aiMusicStudioService.replaceFromSync(
          Map<String, dynamic>.from(musicStudio),
        );
      }
      if (tanpuraStudio is Map) {
        await _tanpuraService.replaceFromSync(
          Map<String, dynamic>.from(tanpuraStudio),
        );
      }
      if (rhythmStudio is Map) {
        await _rhythmService.replaceFromSync(
          Map<String, dynamic>.from(rhythmStudio),
        );
      }
      if (guitarAi is Map) {
        await _guitarAiService.replaceFromSync(
          Map<String, dynamic>.from(guitarAi),
        );
      }
      if (pianoAi is Map) {
        await _pianoAiService.replaceFromSync(
          Map<String, dynamic>.from(pianoAi),
        );
      }
      if (artistHub is Map) {
        await _artistHubService.replaceFromSync(
          Map<String, dynamic>.from(artistHub),
        );
      }
      if (teacherHub is Map) {
        await _teacherHubService.replaceFromSync(
          Map<String, dynamic>.from(teacherHub),
        );
      }
      if (teacherReviews is Map) {
        await _teacherReviewService.replaceFromSync(
          Map<String, dynamic>.from(teacherReviews),
        );
      }
      if (stageHub is Map) {
        await _stageHubService.replaceFromSync(
          Map<String, dynamic>.from(stageHub),
        );
      }
      if (parentHub is Map) {
        await _parentHubService.replaceFromSync(
          Map<String, dynamic>.from(parentHub),
        );
      }
      if (recordingStudio is Map) {
        await _recordingStudioService.replaceFromSync(
          Map<String, dynamic>.from(recordingStudio),
        );
      }
      if (studioExport is Map) {
        await _studioExportService.replaceFromSync(
          Map<String, dynamic>.from(studioExport),
        );
      }
      if (artistScoreAi is Map) {
        await _artistScoreAiService.replaceFromSync(
          Map<String, dynamic>.from(artistScoreAi),
        );
      }
      if (courseLearning is Map) {
        await _courseLearningService.replaceFromSync(
          Map<String, dynamic>.from(courseLearning),
        );
      }
      if (communityHub is Map) {
        await _communityHubService.replaceFromSync(
          Map<String, dynamic>.from(communityHub),
        );
      }
      if (businessHub is Map) {
        await _businessHubService.replaceFromSync(
          Map<String, dynamic>.from(businessHub),
        );
      }
      if (cloudAi is Map) {
        await _cloudAiService.replaceFromSync(
          Map<String, dynamic>.from(cloudAi),
        );
      }
      await _courseLearningService.syncFromTeacherHub();

      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_snapshotKey, jsonEncode(payload));
      _hasLocalBackup = true;
      _lastSyncAt =
          DateTime.tryParse(row['updated_at'] as String? ?? '') ??
          DateTime.now().toUtc();
      await preferences.setString(_lastSyncKey, _lastSyncAt!.toIso8601String());
      _latestCloudBackupAt = _lastSyncAt;
      _lastLocalChangeAt = null;
      await preferences.remove(_lastLocalChangeKey);
      _status = CloudSyncStatus.synced;
      _errorMessage = null;
      return const SyncActionResult(
        success: true,
        message: 'Cloud data restored on this device.',
      );
    } catch (error) {
      _status = CloudSyncStatus.error;
      _errorMessage = _friendlyError(error);
      return SyncActionResult(success: false, message: _errorMessage!);
    } finally {
      _restoringFromCloud = false;
      _setBusy(false, _status);
    }
  }

  Future<void> _saveSnapshot() async {
    final payload = <String, dynamic>{
      'schema_version': 20,
      'captured_at': DateTime.now().toUtc().toIso8601String(),
      'sessions': _sessionHistoryService.sessions
          .map((session) => session.toMap())
          .toList(),
      'verified_artist_score_events': _artistScoreService.verifiedEvents
          .map((event) => event.toMap())
          .toList(),
      'voice_coach_daily_target': _voiceCoachService.dailyTargetMinutes,
      'learning_plan': _learningPlanService.exportForSync(),
      'smart_notifications': _smartNotificationService.exportForSync(),
      'ai_music_studio': _aiMusicStudioService.exportForSync(),
      'tanpura_studio': _tanpuraService.exportForSync(),
      'rhythm_studio': _rhythmService.exportForSync(),
      'guitar_ai': _guitarAiService.exportForSync(),
      'piano_ai': _pianoAiService.exportForSync(),
      'artist_hub': _artistHubService.exportForSync(),
      'teacher_hub': _teacherHubService.exportForSync(),
      'teacher_reviews': _teacherReviewService.exportForSync(),
      'stage_hub': _stageHubService.exportForSync(),
      'parent_hub': _parentHubService.exportForSync(),
      'recording_studio': _recordingStudioService.exportForSync(),
      'studio_export': _studioExportService.exportForSync(),
      'artist_score_ai': _artistScoreAiService.exportForSync(),
      'course_learning': _courseLearningService.exportForSync(),
      'community_hub': _communityHubService.exportForSync(),
      'business_hub': _businessHubService.exportForSync(),
      'cloud_ai': _cloudAiService.exportForSync(),
    };
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_snapshotKey, jsonEncode(payload));
    _hasLocalBackup = true;
  }

  String _friendlyError(Object error) {
    final raw = error.toString();
    if (raw.toLowerCase().contains('socket') ||
        raw.toLowerCase().contains('network')) {
      return 'No internet connection. Your device backup is still safe.';
    }
    return 'Cloud sync could not finish. Please try again.';
  }

  void _setBusy(bool value, CloudSyncStatus status) {
    _busy = value;
    _status = status;
    notifyListeners();
  }

  void _scheduleAutoSync() {
    _autoSyncTimer?.cancel();
    if (!_cloudAiService.autoBackupEnabled ||
        !_authService.canCloudSync ||
        _busy) {
      return;
    }
    _autoSyncTimer = Timer(const Duration(seconds: 4), () {
      if (!_busy && _authService.canCloudSync) {
        unawaited(syncNow());
      }
    });
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    super.dispose();
  }
}
