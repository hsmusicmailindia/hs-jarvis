import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_score.dart';
import '../models/community.dart';
import '../models/stage_hub.dart';
import '../models/student_profile.dart';
import 'artist_score_service.dart';
import 'course_learning_service.dart';
import 'stage_hub_service.dart';

class CommunityHubService extends ChangeNotifier {
  CommunityHubService({
    required ArtistScoreService artistScoreService,
    required CourseLearningService courseLearningService,
    required StageHubService stageHubService,
    DateTime Function()? nowProvider,
  }) : _artistScoreService = artistScoreService,
       _courseLearningService = courseLearningService,
       _stageHubService = stageHubService,
       _nowProvider = nowProvider ?? DateTime.now {
    final now = _nowProvider();
    _challenges = _buildChallengeCatalog(now);
    _competitions = _buildCompetitionCatalog(now);
    _artistScoreService.addListener(_sourceChanged);
    _courseLearningService.addListener(_sourceChanged);
    _stageHubService.addListener(_sourceChanged);
  }

  static const _storageKey = 'hs_music_community_hub_v1';

  final ArtistScoreService _artistScoreService;
  final CourseLearningService _courseLearningService;
  final StageHubService _stageHubService;
  final DateTime Function() _nowProvider;
  late final List<CommunityChallenge> _challenges;
  late final List<CommunityCompetition> _competitions;
  final Map<String, CommunityChallengeProgress> _challengeProgress = {};
  final Map<String, CommunityCompetitionEntry> _competitionEntries = {};

  bool _loaded = false;
  int _dataRevision = 0;

  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;
  List<CommunityChallenge> get challenges => List.unmodifiable(_challenges);
  List<CommunityCompetition> get competitions =>
      List.unmodifiable(_competitions);
  List<CommunityChallengeProgress> get joinedChallenges =>
      List.unmodifiable(_challengeProgress.values);
  List<CommunityCompetitionEntry> get competitionEntries =>
      List.unmodifiable(_competitionEntries.values);
  int get joinedChallengeCount => _challengeProgress.length;
  int get completedChallengeCount =>
      _challengeProgress.values.where((item) => item.completed).length;
  int get joinedCompetitionCount => _competitionEntries.length;
  int get submittedCompetitionCount => _competitionEntries.values
      .where((item) => item.status != CommunityCompetitionStatus.joined)
      .length;

  List<StageHubEvent> get communityEvents => _stageHubService.activeEvents;
  List<StageHubEvent> get blueMoonEvents => _stageHubService.activeEvents
      .where((event) => event.type == StageEventType.blueMoon)
      .toList(growable: false);
  List<StageHubEvent> get competitionEvents => _stageHubService.activeEvents
      .where((event) => event.type == StageEventType.competition)
      .toList(growable: false);
  List<StageRegistration> get blueMoonRegistrations {
    final ids = blueMoonEvents.map((event) => event.id).toSet();
    return _stageHubService.registrations
        .where((item) => ids.contains(item.eventId))
        .toList(growable: false);
  }

  int get blueMoonPerformedCount => blueMoonRegistrations
      .where((item) => item.status == StageRegistrationStatus.performed)
      .length;

  int get communityScore => _artistScoreService.learningAndCommunityScore;
  int get stageArtistPoints => _stageHubService.stageArtistPoints;

  StageRegistration? registrationForEvent(String eventId) =>
      _stageHubService.registrationForEvent(eventId);

  int registeredCountForEvent(String eventId) =>
      _stageHubService.registeredCountFor(eventId);

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _applyMap(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {
        _challengeProgress.clear();
        _competitionEntries.clear();
      }
    }
    _repairData();
    _loaded = true;
    notifyListeners();
  }

  CommunityChallenge? challengeById(String id) {
    for (final challenge in _challenges) {
      if (challenge.id == id) return challenge;
    }
    return null;
  }

  CommunityChallengeProgress? progressFor(String challengeId) =>
      _challengeProgress[challengeId];

  int currentValueFor(CommunityChallenge challenge) {
    final progress = _challengeProgress[challenge.id];
    if (progress == null) return 0;
    return (_metricValue(challenge.metric) - progress.baselineValue)
        .clamp(0, challenge.target)
        .toInt();
  }

  double completionFor(CommunityChallenge challenge) {
    if (challenge.target <= 0) return 0;
    return (currentValueFor(challenge) / challenge.target)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  bool canClaim(CommunityChallenge challenge) {
    final progress = _challengeProgress[challenge.id];
    return progress != null &&
        !progress.rewardAwarded &&
        currentValueFor(challenge) >= challenge.target;
  }

  Future<CommunityActionResult> joinChallenge(String challengeId) async {
    await load();
    final challenge = challengeById(challengeId);
    if (challenge == null || !challenge.isActiveAt(_nowProvider())) {
      return const CommunityActionResult(
        success: false,
        message: 'This challenge is not active right now.',
      );
    }
    if (_challengeProgress.containsKey(challengeId)) {
      return const CommunityActionResult(
        success: true,
        message: 'Challenge is already in progress.',
      );
    }
    _challengeProgress[challengeId] = CommunityChallengeProgress(
      challengeId: challengeId,
      joinedAt: _nowProvider(),
      baselineValue: _metricValue(challenge.metric),
      rewardAwarded: false,
    );
    await _commit();
    return CommunityActionResult(
      success: true,
      message: '${challenge.title} started.',
    );
  }

  Future<CommunityActionResult> claimChallengeReward(String challengeId) async {
    final challenge = challengeById(challengeId);
    final progress = _challengeProgress[challengeId];
    if (challenge == null || progress == null) {
      return const CommunityActionResult(
        success: false,
        message: 'Join this challenge first.',
      );
    }
    if (progress.rewardAwarded) {
      return const CommunityActionResult(
        success: true,
        message: 'Challenge reward is already claimed.',
      );
    }
    if (currentValueFor(challenge) < challenge.target) {
      return const CommunityActionResult(
        success: false,
        message: 'Complete the challenge target before claiming the reward.',
      );
    }
    await _artistScoreService.recordVerifiedActivity(
      type: ArtistScoreActivityType.communityChallenge,
      title: 'Community Challenge • ${challenge.title}',
      points: challenge.rewardPoints,
      verifiedBy: 'HS MUSIC Community',
      note: challenge.targetLabel,
      verifiedAt: _nowProvider(),
    );
    _challengeProgress[challengeId] = progress.copyWith(
      rewardAwarded: true,
      claimedAt: _nowProvider(),
    );
    await _commit();
    return CommunityActionResult(
      success: true,
      message: '+${challenge.rewardPoints} Artist Score points earned.',
    );
  }

  CommunityCompetition? competitionById(String id) {
    for (final competition in _competitions) {
      if (competition.id == id) return competition;
    }
    return null;
  }

  CommunityCompetitionEntry? entryFor(String competitionId) =>
      _competitionEntries[competitionId];

  Future<CommunityActionResult> joinCompetition(String competitionId) async {
    await load();
    final competition = competitionById(competitionId);
    if (competition == null ||
        !competition.registrationOpenAt(_nowProvider())) {
      return const CommunityActionResult(
        success: false,
        message: 'Competition registration is closed.',
      );
    }
    if (_competitionEntries.containsKey(competitionId)) {
      return const CommunityActionResult(
        success: true,
        message: 'You have already joined this competition.',
      );
    }
    _competitionEntries[competitionId] = CommunityCompetitionEntry(
      competitionId: competitionId,
      joinedAt: _nowProvider(),
      status: CommunityCompetitionStatus.joined,
      submissionTitle: '',
      submissionNote: '',
      rewardAwarded: false,
    );
    await _commit();
    return CommunityActionResult(
      success: true,
      message: '${competition.title} joined.',
    );
  }

  Future<CommunityActionResult> submitCompetition({
    required String competitionId,
    required String title,
    required String note,
  }) async {
    final competition = competitionById(competitionId);
    final entry = _competitionEntries[competitionId];
    if (competition == null || entry == null) {
      return const CommunityActionResult(
        success: false,
        message: 'Join this competition before submitting.',
      );
    }
    if (!competition.submissionOpenAt(_nowProvider())) {
      return const CommunityActionResult(
        success: false,
        message: 'Competition submission is closed.',
      );
    }
    final cleanTitle = title.trim();
    final cleanNote = note.trim();
    if (cleanTitle.length < 2) {
      return const CommunityActionResult(
        success: false,
        message: 'Enter your performance or submission title.',
      );
    }
    if (cleanNote.length > 240) {
      return const CommunityActionResult(
        success: false,
        message: 'Submission note must stay within 240 characters.',
      );
    }
    _competitionEntries[competitionId] = entry.copyWith(
      status: CommunityCompetitionStatus.submitted,
      submissionTitle: cleanTitle,
      submissionNote: cleanNote,
      submittedAt: _nowProvider(),
    );
    await _commit();
    return const CommunityActionResult(
      success: true,
      message: 'Competition entry submitted for HS MUSIC review.',
    );
  }

  Future<CommunityActionResult> verifyCompetitionResult({
    required String competitionId,
    required CommunityCompetitionStatus status,
  }) async {
    final competition = competitionById(competitionId);
    final entry = _competitionEntries[competitionId];
    if (competition == null || entry == null) {
      return const CommunityActionResult(
        success: false,
        message: 'Competition entry was not found.',
      );
    }
    if (entry.status == CommunityCompetitionStatus.joined ||
        (status != CommunityCompetitionStatus.finalist &&
            status != CommunityCompetitionStatus.winner)) {
      return const CommunityActionResult(
        success: false,
        message: 'Only a submitted entry can receive a verified result.',
      );
    }
    var rewardAwarded = entry.rewardAwarded;
    if (!rewardAwarded) {
      final points = status == CommunityCompetitionStatus.winner ? 40 : 20;
      await _artistScoreService.recordVerifiedActivity(
        type: ArtistScoreActivityType.competitionPlacement,
        title: '${competition.title} • ${status.label}',
        points: points,
        verifiedBy: 'HS MUSIC Competition Team',
        note: entry.submissionTitle,
        verifiedAt: _nowProvider(),
      );
      rewardAwarded = true;
    }
    _competitionEntries[competitionId] = entry.copyWith(
      status: status,
      rewardAwarded: rewardAwarded,
    );
    await _commit();
    return CommunityActionResult(
      success: true,
      message: '${status.label} result verified and Artist Score updated.',
    );
  }

  List<RankedCommunityArtist> leaderboard({
    required CommunityLeaderboardPeriod period,
    required CommunityLeaderboardScope scope,
    StudentProfile? profile,
  }) {
    final entries = [..._demoArtists, _currentArtist(profile)];
    final filtered = entries.where((entry) {
      if (scope == CommunityLeaderboardScope.branch && profile != null) {
        return entry.branch == profile.branch;
      }
      if (scope == CommunityLeaderboardScope.course && profile != null) {
        return entry.course == profile.course ||
            profile.course == 'Multiple Courses';
      }
      return true;
    }).toList();
    filtered.sort((first, second) {
      final points = second
          .pointsFor(period)
          .compareTo(first.pointsFor(period));
      if (points != 0) return points;
      return second.artistScore.compareTo(first.artistScore);
    });
    return List.generate(
      filtered.length,
      (index) => RankedCommunityArtist(
        rank: index + 1,
        points: filtered[index].pointsFor(period),
        artist: filtered[index],
      ),
    );
  }

  int currentUserRank({
    required CommunityLeaderboardPeriod period,
    required CommunityLeaderboardScope scope,
    StudentProfile? profile,
  }) {
    final items = leaderboard(period: period, scope: scope, profile: profile);
    for (final item in items) {
      if (item.artist.isCurrentUser) return item.rank;
    }
    return items.length + 1;
  }

  Map<String, dynamic> exportForSync() => {
    'challenge_progress': _challengeProgress.values
        .map((item) => item.toMap())
        .toList(),
    'competition_entries': _competitionEntries.values
        .map((item) => item.toMap())
        .toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    _applyMap(map);
    _repairData();
    _loaded = true;
    await _commit();
  }

  void _applyMap(Map<String, dynamic> map) {
    _challengeProgress
      ..clear()
      ..addEntries(
        (map['challenge_progress'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) => CommunityChallengeProgress.fromMap(
                Map<String, dynamic>.from(item),
              ),
            )
            .map((item) => MapEntry(item.challengeId, item)),
      );
    _competitionEntries
      ..clear()
      ..addEntries(
        (map['competition_entries'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) => CommunityCompetitionEntry.fromMap(
                Map<String, dynamic>.from(item),
              ),
            )
            .map((item) => MapEntry(item.competitionId, item)),
      );
  }

  void _repairData() {
    final challengeIds = _challenges.map((item) => item.id).toSet();
    final competitionIds = _competitions.map((item) => item.id).toSet();
    _challengeProgress.removeWhere((id, _) => !challengeIds.contains(id));
    _competitionEntries.removeWhere((id, _) => !competitionIds.contains(id));
  }

  int _metricValue(CommunityChallengeMetric metric) => switch (metric) {
    CommunityChallengeMetric.practiceMinutes =>
      _artistScoreService.totalPracticeMinutes,
    CommunityChallengeMetric.sessions => _artistScoreService.completedSessions,
    CommunityChallengeMetric.lessons =>
      _courseLearningService.completedLessonCount,
    CommunityChallengeMetric.exercises =>
      _courseLearningService.completedExerciseCount,
    CommunityChallengeMetric.stagePerformances =>
      _stageHubService.performedCount,
    CommunityChallengeMetric.creativeActivities =>
      _artistScoreService.verifiedEvents
          .where(
            (item) =>
                item.type == ArtistScoreActivityType.originalSong ||
                item.type == ArtistScoreActivityType.recording,
          )
          .length,
  };

  CommunityArtistEntry _currentArtist(StudentProfile? profile) {
    final score = _artistScoreService.artistScore;
    final weekly =
        (score * 0.35 +
                _artistScoreService.completedSessions * 18 +
                _artistScoreService.currentStreak * 12)
            .round();
    final monthly =
        (score * 0.72 +
                _artistScoreService.completedSessions * 25 +
                _courseLearningService.completedLessonCount * 14)
            .round();
    return CommunityArtistEntry(
      id: profile?.id ?? 'current_user',
      displayName: profile?.fullName ?? 'You',
      course: profile?.course ?? 'Music',
      branch: profile?.branch ?? 'Preetam Nagar',
      artistScore: score,
      weeklyXp: weekly,
      monthlyXp: monthly,
      streak: _artistScoreService.currentStreak,
      badge: _artistScoreService.rankTitle,
      isCurrentUser: true,
    );
  }

  Future<void> _commit() async {
    _dataRevision++;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
    notifyListeners();
  }

  void _sourceChanged() => notifyListeners();

  @override
  void dispose() {
    _artistScoreService.removeListener(_sourceChanged);
    _courseLearningService.removeListener(_sourceChanged);
    _stageHubService.removeListener(_sourceChanged);
    super.dispose();
  }

  static List<CommunityChallenge> _buildChallengeCatalog(DateTime now) {
    final start = DateTime(now.year, now.month, now.day);
    return [
      CommunityChallenge(
        id: 'practice_sprint',
        title: 'Riyaaz 60 Sprint',
        description: 'Complete 60 focused practice minutes after joining.',
        category: CommunityChallengeCategory.practice,
        metric: CommunityChallengeMetric.practiceMinutes,
        target: 60,
        rewardPoints: 20,
        startsAt: start,
        endsAt: start.add(const Duration(days: 14)),
        featured: true,
      ),
      CommunityChallenge(
        id: 'three_session_streak',
        title: 'Three Session Momentum',
        description: 'Finish three Vocal AI or studio practice sessions.',
        category: CommunityChallengeCategory.practice,
        metric: CommunityChallengeMetric.sessions,
        target: 3,
        rewardPoints: 15,
        startsAt: start,
        endsAt: start.add(const Duration(days: 14)),
      ),
      CommunityChallenge(
        id: 'lesson_duo',
        title: 'Lesson Duo',
        description: 'Complete two structured HS MUSIC Learning lessons.',
        category: CommunityChallengeCategory.learning,
        metric: CommunityChallengeMetric.lessons,
        target: 2,
        rewardPoints: 20,
        startsAt: start,
        endsAt: start.add(const Duration(days: 21)),
        featured: true,
      ),
      CommunityChallenge(
        id: 'exercise_finisher',
        title: 'Exercise Finisher',
        description: 'Complete three lesson exercises with clean technique.',
        category: CommunityChallengeCategory.learning,
        metric: CommunityChallengeMetric.exercises,
        target: 3,
        rewardPoints: 15,
        startsAt: start,
        endsAt: start.add(const Duration(days: 21)),
      ),
      CommunityChallenge(
        id: 'stage_courage',
        title: 'Stage Courage',
        description: 'Complete one verified HS MUSIC stage performance.',
        category: CommunityChallengeCategory.performance,
        metric: CommunityChallengeMetric.stagePerformances,
        target: 1,
        rewardPoints: 20,
        startsAt: start,
        endsAt: start.add(const Duration(days: 60)),
      ),
      CommunityChallenge(
        id: 'creator_move',
        title: 'Creator Move',
        description: 'Finish one verified original song or studio recording.',
        category: CommunityChallengeCategory.creativity,
        metric: CommunityChallengeMetric.creativeActivities,
        target: 1,
        rewardPoints: 20,
        startsAt: start,
        endsAt: start.add(const Duration(days: 30)),
      ),
    ];
  }

  static List<CommunityCompetition> _buildCompetitionCatalog(DateTime now) {
    final start = DateTime(now.year, now.month, now.day);
    return [
      CommunityCompetition(
        id: 'rising_voice',
        title: 'HS Rising Voice',
        category: CommunityCompetitionCategory.vocal,
        description: 'A performance challenge for melody, expression and sur.',
        registrationDeadline: start.add(const Duration(days: 14)),
        submissionDeadline: start.add(const Duration(days: 21)),
        maxEntries: 60,
        prizeLabel: 'Featured performance + certificate',
        rules: const [
          'One solo performance up to 5 minutes',
          'Clean audio with no heavy pitch correction',
          'HS MUSIC student profile required',
        ],
        featured: true,
      ),
      CommunityCompetition(
        id: 'instrument_spotlight',
        title: 'Instrument Spotlight',
        category: CommunityCompetitionCategory.instrumental,
        description: 'Showcase guitar or piano timing, tone and musicality.',
        registrationDeadline: start.add(const Duration(days: 18)),
        submissionDeadline: start.add(const Duration(days: 26)),
        maxEntries: 50,
        prizeLabel: 'Studio session + digital certificate',
        rules: const [
          'Guitar or piano performance up to 5 minutes',
          'Solo or accompaniment performance accepted',
          'Performance must be recorded by the participant',
        ],
      ),
      CommunityCompetition(
        id: 'dance_stage',
        title: 'Dance Stage Challenge',
        category: CommunityCompetitionCategory.dance,
        description:
            'Folk or Bollywood performance judged on rhythm and stage energy.',
        registrationDeadline: start.add(const Duration(days: 20)),
        submissionDeadline: start.add(const Duration(days: 28)),
        maxEntries: 70,
        prizeLabel: 'BlueMoon shortlist consideration',
        rules: const [
          'Solo, duet or group entry',
          'Maximum performance length is 5 minutes',
          'Safe and age-appropriate choreography',
        ],
      ),
      CommunityCompetition(
        id: 'original_creator',
        title: 'Original Creator Award',
        category: CommunityCompetitionCategory.original,
        description: 'Submit an original melody, song or instrumental idea.',
        registrationDeadline: start.add(const Duration(days: 24)),
        submissionDeadline: start.add(const Duration(days: 35)),
        maxEntries: 40,
        prizeLabel: 'HS MUSIC production mentorship',
        rules: const [
          'The core musical idea must be original',
          'Demo length between 60 seconds and 5 minutes',
          'Mention collaborators in the submission note',
        ],
        featured: true,
      ),
    ];
  }

  static const _demoArtists = <CommunityArtistEntry>[
    CommunityArtistEntry(
      id: 'artist_01',
      displayName: 'Aarav M.',
      course: 'Singing',
      branch: 'Preetam Nagar',
      artistScore: 812,
      weeklyXp: 286,
      monthlyXp: 972,
      streak: 12,
      badge: 'Professional Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_02',
      displayName: 'Ananya S.',
      course: 'Dance',
      branch: 'Kalindipuram',
      artistScore: 764,
      weeklyXp: 274,
      monthlyXp: 918,
      streak: 9,
      badge: 'Professional Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_03',
      displayName: 'Vivaan K.',
      course: 'Guitar',
      branch: 'Preetam Nagar',
      artistScore: 708,
      weeklyXp: 251,
      monthlyXp: 866,
      streak: 8,
      badge: 'Professional Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_04',
      displayName: 'Myra A.',
      course: 'Piano',
      branch: 'Kalindipuram',
      artistScore: 655,
      weeklyXp: 236,
      monthlyXp: 824,
      streak: 11,
      badge: 'Professional Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_05',
      displayName: 'Ishaan R.',
      course: 'Singing',
      branch: 'Preetam Nagar',
      artistScore: 598,
      weeklyXp: 218,
      monthlyXp: 773,
      streak: 7,
      badge: 'Stage Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_06',
      displayName: 'Kiara P.',
      course: 'Dance',
      branch: 'Kalindipuram',
      artistScore: 552,
      weeklyXp: 204,
      monthlyXp: 741,
      streak: 6,
      badge: 'Stage Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_07',
      displayName: 'Reyansh T.',
      course: 'Guitar',
      branch: 'Kalindipuram',
      artistScore: 514,
      weeklyXp: 192,
      monthlyXp: 704,
      streak: 5,
      badge: 'Stage Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_08',
      displayName: 'Sara N.',
      course: 'Piano',
      branch: 'Preetam Nagar',
      artistScore: 478,
      weeklyXp: 181,
      monthlyXp: 668,
      streak: 5,
      badge: 'Stage Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_09',
      displayName: 'Kabir V.',
      course: 'Singing',
      branch: 'Kalindipuram',
      artistScore: 421,
      weeklyXp: 169,
      monthlyXp: 621,
      streak: 4,
      badge: 'Skilled Artist',
    ),
    CommunityArtistEntry(
      id: 'artist_10',
      displayName: 'Diya C.',
      course: 'Dance',
      branch: 'Preetam Nagar',
      artistScore: 386,
      weeklyXp: 156,
      monthlyXp: 582,
      streak: 4,
      badge: 'Skilled Artist',
    ),
  ];
}
