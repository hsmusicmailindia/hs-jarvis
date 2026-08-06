import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_hub.dart';
import '../models/artist_score.dart';
import '../models/music_project.dart';
import '../models/session_record.dart';
import 'ai_music_studio_service.dart';
import 'artist_score_service.dart';
import 'session_history_service.dart';
import 'student_auth_service.dart';

class ArtistHubService extends ChangeNotifier {
  ArtistHubService({
    required StudentAuthService authService,
    required SessionHistoryService sessionHistoryService,
    required ArtistScoreService artistScoreService,
    required AiMusicStudioService musicStudioService,
  }) : _authService = authService,
       _sessionHistoryService = sessionHistoryService,
       _artistScoreService = artistScoreService,
       _musicStudioService = musicStudioService {
    _authService.addListener(_sourceUpdated);
    _sessionHistoryService.addListener(_sourceUpdated);
    _artistScoreService.addListener(_sourceUpdated);
    _musicStudioService.addListener(_sourceUpdated);
  }

  static const _storageKey = 'hs_music_artist_hub_profile_v1';

  final StudentAuthService _authService;
  final SessionHistoryService _sessionHistoryService;
  final ArtistScoreService _artistScoreService;
  final AiMusicStudioService _musicStudioService;

  ArtistHubProfile _profile = const ArtistHubProfile();
  bool _loaded = false;
  int _dataRevision = 0;

  ArtistHubProfile get profile => _profile;
  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;

  String get displayName {
    if (_profile.stageName.trim().isNotEmpty) return _profile.stageName.trim();
    return _authService.profile?.fullName ?? 'HS MUSIC Artist';
  }

  String get realName => _authService.profile?.fullName ?? 'HS MUSIC Artist';
  String get course => _authService.profile?.course ?? 'Music';
  String get branch => _authService.profile?.branch ?? 'HS MUSIC';

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'HS';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  List<SessionRecord> get sessions => List.unmodifiable(
    _sessionHistoryService.sessions.toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt)),
  );

  List<MusicProject> get projects => _musicStudioService.projects;

  List<MusicProject> get featuredProjects {
    final byId = {for (final project in projects) project.id: project};
    return _profile.featuredProjectIds
        .map((id) => byId[id])
        .whereType<MusicProject>()
        .toList(growable: false);
  }

  int get artistScore => _artistScoreService.artistScore;
  String get rankTitle => _artistScoreService.rankTitle;
  int get currentStreak => _artistScoreService.currentStreak;
  int get totalPracticeMinutes => _artistScoreService.totalPracticeMinutes;
  int get completedSessions => _artistScoreService.completedSessions;
  int get verifiedActivities => _artistScoreService.verifiedActivityCount;
  List<ArtistScoreBadge> get badges => _artistScoreService.badges;

  int get unlockedBadges => badges.where((badge) => badge.unlocked).length;

  int get profileCompleteness {
    var score = 25;
    if (_authService.isSignedIn) score += 15;
    if (_profile.stageName.trim().length >= 2) score += 15;
    if (_profile.bio.trim().length >= 20) score += 20;
    if (_profile.featuredProjectIds.isNotEmpty) score += 15;
    if (_profile.openToCollaboration) score += 10;
    return score.clamp(0, 100).toInt();
  }

  List<ArtistReadinessPillar> get readinessPillars {
    final practiceProgress = (completedSessions / 10).clamp(0.0, 1.0);
    final performanceProgress = (_artistScoreService.aiPerformanceScore / 200)
        .clamp(0.0, 1.0);
    final creativityProgress = (projects.length / 3).clamp(0.0, 1.0);
    final stageProgress = (_artistScoreService.stageAndCreativityScore / 200)
        .clamp(0.0, 1.0);
    return [
      ArtistReadinessPillar(
        title: 'Profile',
        detail: '$profileCompleteness% complete',
        score: (profileCompleteness * 0.20).round(),
        maximum: 20,
      ),
      ArtistReadinessPillar(
        title: 'Practice',
        detail: '$completedSessions sessions',
        score: (practiceProgress * 20).round(),
        maximum: 20,
      ),
      ArtistReadinessPillar(
        title: 'Performance',
        detail: '${_artistScoreService.aiPerformanceScore}/200 AI points',
        score: (performanceProgress * 25).round(),
        maximum: 25,
      ),
      ArtistReadinessPillar(
        title: 'Creativity',
        detail: '${projects.length} creations',
        score: (creativityProgress * 20).round(),
        maximum: 20,
      ),
      ArtistReadinessPillar(
        title: 'Stage',
        detail: '${_artistScoreService.stageAndCreativityScore}/200 points',
        score: (stageProgress * 15).round(),
        maximum: 15,
      ),
    ];
  }

  int get readinessScore =>
      readinessPillars.fold(0, (total, pillar) => total + pillar.score);

  String get readinessLabel {
    if (readinessScore >= 85) return 'Professional portfolio ready';
    if (readinessScore >= 65) return 'Stage opportunity ready';
    if (readinessScore >= 40) return 'Artist identity developing';
    return 'Building your foundation';
  }

  List<ArtistJourneyMilestone> get milestones {
    final originalProjects = projects
        .where((project) => project.mode == MusicCreateMode.originalIdea)
        .length;
    final stagePoints = _artistScoreService.stageAndCreativityScore;
    return [
      ArtistJourneyMilestone(
        title: 'Complete artist profile',
        description: 'Add your stage name, bio and first featured creation.',
        progress: profileCompleteness / 100,
        completed: profileCompleteness >= 90,
      ),
      ArtistJourneyMilestone(
        title: 'Build practice proof',
        description: 'Complete 10 saved practice sessions.',
        progress: (completedSessions / 10).clamp(0.0, 1.0).toDouble(),
        completed: completedSessions >= 10,
      ),
      ArtistJourneyMilestone(
        title: 'Create original music',
        description: 'Save your first original in AI Music Studio.',
        progress: math.min(1, originalProjects).toDouble(),
        completed: originalProjects >= 1,
      ),
      ArtistJourneyMilestone(
        title: 'Become a Rising Artist',
        description: 'Reach 100 verified HS Artist Score points.',
        progress: (artistScore / 100).clamp(0.0, 1.0).toDouble(),
        completed: artistScore >= 100,
      ),
      ArtistJourneyMilestone(
        title: 'Earn stage proof',
        description: 'Add an HS MUSIC or BlueMoon performance record.',
        progress: (stagePoints / 40).clamp(0.0, 1.0).toDouble(),
        completed: stagePoints >= 40,
      ),
    ];
  }

  String get portfolioSummary {
    final creationNames = featuredProjects.isEmpty
        ? 'No featured creation yet'
        : featuredProjects.map((project) => project.title).join(', ');
    return '''$displayName • HS MUSIC Artist
$realName | $course | $branch
${_profile.genre.label} • ${_profile.careerGoal.label}
Artist Score: $artistScore/1000 • $rankTitle
Practice: $completedSessions sessions • $totalPracticeMinutes min
Featured: $creationNames
${_profile.bio.trim()}''';
  }

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _profile = ArtistHubProfile.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {
        _profile = const ArtistHubProfile();
      }
    }
    _removeMissingFeaturedProjects();
    _loaded = true;
    notifyListeners();
  }

  Future<ArtistHubActionResult> updateProfile({
    required String stageName,
    required String bio,
    required ArtistGenre genre,
    required ArtistCareerGoal careerGoal,
    required bool openToCollaboration,
  }) async {
    final cleanStageName = stageName.trim();
    final cleanBio = bio.trim();
    if (cleanStageName.isNotEmpty && cleanStageName.length < 2) {
      return const ArtistHubActionResult(
        success: false,
        message: 'Stage name must contain at least 2 characters.',
      );
    }
    if (cleanBio.length > 180) {
      return const ArtistHubActionResult(
        success: false,
        message: 'Artist bio must stay within 180 characters.',
      );
    }
    _profile = _profile.copyWith(
      stageName: cleanStageName,
      bio: cleanBio,
      genre: genre,
      careerGoal: careerGoal,
      openToCollaboration: openToCollaboration,
    );
    _dataRevision++;
    await _save();
    notifyListeners();
    return const ArtistHubActionResult(
      success: true,
      message: 'Artist profile updated.',
    );
  }

  Future<ArtistHubActionResult> toggleFeaturedProject(String projectId) async {
    final exists = projects.any((project) => project.id == projectId);
    if (!exists) {
      return const ArtistHubActionResult(
        success: false,
        message: 'This creation is no longer available.',
      );
    }
    final ids = List<String>.from(_profile.featuredProjectIds);
    if (ids.remove(projectId)) {
      _profile = _profile.copyWith(featuredProjectIds: ids);
      _dataRevision++;
      await _save();
      notifyListeners();
      return const ArtistHubActionResult(
        success: true,
        message: 'Creation removed from featured portfolio.',
      );
    }
    if (ids.length >= 3) {
      return const ArtistHubActionResult(
        success: false,
        message: 'You can feature up to 3 creations.',
      );
    }
    ids.add(projectId);
    _profile = _profile.copyWith(featuredProjectIds: ids);
    _dataRevision++;
    await _save();
    notifyListeners();
    return const ArtistHubActionResult(
      success: true,
      message: 'Creation added to featured portfolio.',
    );
  }

  bool isFeatured(String projectId) {
    return _profile.featuredProjectIds.contains(projectId);
  }

  Map<String, dynamic> exportForSync() => {'profile': _profile.toMap()};

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final raw = map['profile'];
    if (raw is! Map) return;
    _profile = ArtistHubProfile.fromMap(Map<String, dynamic>.from(raw));
    _removeMissingFeaturedProjects();
    _dataRevision++;
    await _save();
    notifyListeners();
  }

  void _removeMissingFeaturedProjects() {
    if (!_musicStudioService.isLoaded) return;
    final availableIds = projects.map((project) => project.id).toSet();
    final validIds = _profile.featuredProjectIds
        .where(availableIds.contains)
        .toList();
    if (validIds.length != _profile.featuredProjectIds.length) {
      _profile = _profile.copyWith(featuredProjectIds: validIds);
    }
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(_profile.toMap()));
  }

  void _sourceUpdated() {
    _removeMissingFeaturedProjects();
    notifyListeners();
  }

  @override
  void dispose() {
    _authService.removeListener(_sourceUpdated);
    _sessionHistoryService.removeListener(_sourceUpdated);
    _artistScoreService.removeListener(_sourceUpdated);
    _musicStudioService.removeListener(_sourceUpdated);
    super.dispose();
  }
}
