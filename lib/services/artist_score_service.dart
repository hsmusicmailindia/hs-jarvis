import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_score.dart';
import '../models/session_record.dart';

class ArtistScoreService extends ChangeNotifier {
  static const _storageKey = 'hs_music_verified_artist_score_events_v1';

  final List<SessionRecord> _sessions = [];
  final List<ArtistScoreEvent> _verifiedEvents = [];
  bool _loaded = false;

  bool get isLoaded => _loaded;

  List<ArtistScoreEvent> get verifiedEvents =>
      List.unmodifiable(_verifiedEvents);

  int get verifiedActivityCount => _verifiedEvents.length;

  int get completedSessions => _sessions.length;

  int get totalPracticeSeconds =>
      _sessions.fold(0, (total, item) => total + item.practiceSeconds);

  int get totalPracticeMinutes => (totalPracticeSeconds / 60).round();

  List<SessionRecord> get _performanceSessions => _sessions
      .where(
        (session) =>
            session.coachScore > 0 ||
            session.averageAccuracy > 0 ||
            session.averageStability > 0,
      )
      .toList(growable: false);

  double get averageCoachScore => _averageFrom(
    _performanceSessions,
    (session) => session.coachScore.toDouble(),
  );

  double get averageAccuracy =>
      _averageFrom(_performanceSessions, (session) => session.averageAccuracy);

  double get averageStability =>
      _averageFrom(_performanceSessions, (session) => session.averageStability);

  double get averageSustain => _averageFrom(
    _performanceSessions,
    (session) => session.bestSustainSeconds,
  );

  int get currentStreak {
    final days = _practiceDays;
    if (days.isEmpty) return 0;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (today.difference(days.last).inDays > 1) return 0;

    var streak = 1;
    for (var index = days.length - 1; index > 0; index--) {
      if (days[index].difference(days[index - 1]).inDays != 1) break;
      streak++;
    }
    return streak;
  }

  int get practiceAndStreakScore {
    final minutePoints = math.min(120, (totalPracticeSeconds / 30).round());
    final sessionPoints = math.min(80, completedSessions * 8);
    final streakPoints = math.min(50, currentStreak * 10);
    return math.min(250, minutePoints + sessionPoints + streakPoints).toInt();
  }

  int get aiPerformanceScore {
    if (_performanceSessions.isEmpty) return 0;

    final coachPoints = (averageCoachScore * 0.90).round();
    final accuracyPoints = (averageAccuracy * 0.55).round();
    final stabilityPoints = (averageStability * 0.35).round();
    final sustainPoints = ((averageSustain / 4.0).clamp(0.0, 1.0) * 20).round();

    return (coachPoints + accuracyPoints + stabilityPoints + sustainPoints)
        .clamp(0, 200)
        .toInt();
  }

  int get attendanceAndHomeworkScore {
    final attendance = math.min(
      100,
      _pointsFor(ArtistScoreActivityType.attendance),
    );
    final homework = math.min(50, _pointsFor(ArtistScoreActivityType.homework));
    return math.min(150, attendance + homework).toInt();
  }

  int get stageAndCreativityScore {
    final blueMoon = math.min(
      80,
      _pointsFor(ArtistScoreActivityType.blueMoonPerformance),
    );
    final stage = math.min(
      80,
      _pointsFor(ArtistScoreActivityType.stagePerformance),
    );
    final originals = math.min(
      50,
      _pointsFor(ArtistScoreActivityType.originalSong),
    );
    final recordings = math.min(
      30,
      _pointsFor(ArtistScoreActivityType.recording),
    );
    return math.min(200, blueMoon + stage + originals + recordings).toInt();
  }

  int get feedbackScore {
    final teacher = math.min(
      60,
      _pointsFor(ArtistScoreActivityType.teacherRating),
    );
    final parent = math.min(
      40,
      _pointsFor(ArtistScoreActivityType.parentFeedback),
    );
    return math.min(100, teacher + parent).toInt();
  }

  int get learningAndCommunityScore {
    final quiz = math.min(30, _pointsFor(ArtistScoreActivityType.quiz));
    final certification = math.min(
      60,
      _pointsFor(ArtistScoreActivityType.certification),
    );
    final helping = math.min(
      30,
      _pointsFor(ArtistScoreActivityType.helpingOthers),
    );
    final challenges = math.min(
      40,
      _pointsFor(ArtistScoreActivityType.communityChallenge),
    );
    final competitions = math.min(
      40,
      _pointsFor(ArtistScoreActivityType.competitionPlacement),
    );
    return math
        .min(100, quiz + certification + helping + challenges + competitions)
        .toInt();
  }

  int get automaticScore => practiceAndStreakScore + aiPerformanceScore;

  int get verifiedScore =>
      attendanceAndHomeworkScore +
      stageAndCreativityScore +
      feedbackScore +
      learningAndCommunityScore;

  int get artistScore =>
      (automaticScore + verifiedScore).clamp(0, 1000).toInt();

  int get levelNumber {
    if (artistScore >= 850) return 6;
    if (artistScore >= 650) return 5;
    if (artistScore >= 450) return 4;
    if (artistScore >= 250) return 3;
    if (artistScore >= 100) return 2;
    return 1;
  }

  String get rankTitle {
    if (artistScore >= 850) return 'HS Elite Artist';
    if (artistScore >= 650) return 'Professional Artist';
    if (artistScore >= 450) return 'Stage Artist';
    if (artistScore >= 250) return 'Skilled Artist';
    if (artistScore >= 100) return 'Rising Artist';
    return 'Starter Artist';
  }

  int get nextRankScore {
    if (artistScore < 100) return 100;
    if (artistScore < 250) return 250;
    if (artistScore < 450) return 450;
    if (artistScore < 650) return 650;
    if (artistScore < 850) return 850;
    return 1000;
  }

  int get currentRankStartScore {
    if (artistScore >= 850) return 850;
    if (artistScore >= 650) return 650;
    if (artistScore >= 450) return 450;
    if (artistScore >= 250) return 250;
    if (artistScore >= 100) return 100;
    return 0;
  }

  int get pointsToNextRank => math.max(0, nextRankScore - artistScore);

  double get rankProgress {
    final range = nextRankScore - currentRankStartScore;
    if (range <= 0) return 1;
    return ((artistScore - currentRankStartScore) / range)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  List<ArtistScorePillar> get pillars => [
    ArtistScorePillar(
      id: 'practice',
      title: 'Practice & Streak',
      description: 'Practice time, completed sessions and consistency.',
      score: practiceAndStreakScore,
      maximumScore: 250,
      iconName: 'practice',
      automatic: true,
    ),
    ArtistScorePillar(
      id: 'ai_performance',
      title: 'AI Performance',
      description: 'Coach score, sur accuracy, stability and sustain.',
      score: aiPerformanceScore,
      maximumScore: 200,
      iconName: 'ai',
      automatic: true,
    ),
    ArtistScorePillar(
      id: 'attendance',
      title: 'Attendance & Homework',
      description: 'Institute-verified classes and assigned practice.',
      score: attendanceAndHomeworkScore,
      maximumScore: 150,
      iconName: 'attendance',
      automatic: false,
    ),
    ArtistScorePillar(
      id: 'stage',
      title: 'Stage & Creativity',
      description: 'BlueMoon, performances, originals and recordings.',
      score: stageAndCreativityScore,
      maximumScore: 200,
      iconName: 'stage',
      automatic: false,
    ),
    ArtistScorePillar(
      id: 'feedback',
      title: 'Teacher & Parent Feedback',
      description: 'Verified progress ratings from mentors and parents.',
      score: feedbackScore,
      maximumScore: 100,
      iconName: 'feedback',
      automatic: false,
    ),
    ArtistScorePillar(
      id: 'learning',
      title: 'Learning & Community',
      description: 'Quiz, certification and helping other artists.',
      score: learningAndCommunityScore,
      maximumScore: 100,
      iconName: 'learning',
      automatic: false,
    ),
  ];

  List<String> get strengths {
    const names = <String, String>{
      'practice': 'Practice Discipline',
      'ai_performance': 'Vocal Control',
      'attendance': 'Class Commitment',
      'stage': 'Stage Confidence',
      'feedback': 'Mentor Trust',
      'learning': 'Learning Spirit',
    };

    final ranked = pillars.where((pillar) => pillar.score > 0).toList()
      ..sort((first, second) => second.progress.compareTo(first.progress));
    return ranked.take(3).map((pillar) => names[pillar.id]!).toList();
  }

  List<ArtistScoreBadge> get badges => [
    ArtistScoreBadge(
      id: 'first_step',
      title: 'First Step',
      description: 'Complete the first AI practice session.',
      iconName: 'first',
      unlocked: completedSessions >= 1,
    ),
    ArtistScoreBadge(
      id: 'vocal_beast',
      title: 'Vocal Beast',
      description: 'Reach 160 AI Performance points.',
      iconName: 'vocal',
      unlocked: aiPerformanceScore >= 160,
    ),
    ArtistScoreBadge(
      id: 'consistency_pro',
      title: 'Consistency Pro',
      description: 'Maintain a seven-day practice streak.',
      iconName: 'streak',
      unlocked: currentStreak >= 7,
    ),
    ArtistScoreBadge(
      id: 'bluemoon_performer',
      title: 'BlueMoon Performer',
      description: 'Perform at an HS MUSIC BlueMoon event.',
      iconName: 'bluemoon',
      unlocked: _hasEvent(ArtistScoreActivityType.blueMoonPerformance),
    ),
    ArtistScoreBadge(
      id: 'stage_star',
      title: 'Stage Star',
      description: 'Complete an institute-verified stage performance.',
      iconName: 'stage',
      unlocked:
          _hasEvent(ArtistScoreActivityType.stagePerformance) ||
          _hasEvent(ArtistScoreActivityType.blueMoonPerformance),
    ),
    ArtistScoreBadge(
      id: 'original_creator',
      title: 'Original Creator',
      description: 'Create and verify an original song.',
      iconName: 'original',
      unlocked: _hasEvent(ArtistScoreActivityType.originalSong),
    ),
    ArtistScoreBadge(
      id: 'studio_ready',
      title: 'Studio Ready',
      description: 'Complete a verified studio recording.',
      iconName: 'recording',
      unlocked: _hasEvent(ArtistScoreActivityType.recording),
    ),
    ArtistScoreBadge(
      id: 'certified_artist',
      title: 'Certified Artist',
      description: 'Earn an HS MUSIC course certification.',
      iconName: 'certificate',
      unlocked: _hasEvent(ArtistScoreActivityType.certification),
    ),
  ];

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _verifiedEvents
          ..clear()
          ..addAll(
            decoded.map(
              (item) => ArtistScoreEvent.fromMap(
                Map<String, dynamic>.from(item as Map),
              ),
            ),
          );
        _sortEvents();
      } catch (_) {
        _verifiedEvents.clear();
      }
    }
    _loaded = true;
    notifyListeners();
  }

  void syncFromSessions(List<SessionRecord> sessions) {
    _sessions
      ..clear()
      ..addAll(sessions);
    notifyListeners();
  }

  Future<ArtistScoreEvent> recordVerifiedActivity({
    required ArtistScoreActivityType type,
    String? title,
    int? points,
    String verifiedBy = 'HS MUSIC',
    String? note,
    DateTime? verifiedAt,
  }) async {
    await load();
    final date = verifiedAt ?? DateTime.now();
    final safePoints = (points ?? type.maximumPointsPerEntry)
        .clamp(1, type.maximumPointsPerEntry)
        .toInt();
    final event = ArtistScoreEvent(
      id: date.microsecondsSinceEpoch.toString(),
      type: type,
      title: title?.trim().isNotEmpty == true ? title!.trim() : type.title,
      points: safePoints,
      verifiedAt: date,
      verifiedBy: verifiedBy.trim().isEmpty ? 'HS MUSIC' : verifiedBy.trim(),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
    );

    _verifiedEvents.insert(0, event);
    await _persist();
    notifyListeners();
    return event;
  }

  Future<void> removeVerifiedActivity(String id) async {
    await load();
    _verifiedEvents.removeWhere((event) => event.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> clearVerifiedActivities() async {
    _verifiedEvents.clear();
    await _persist();
    notifyListeners();
  }

  Future<void> replaceVerifiedActivitiesFromSync(
    List<ArtistScoreEvent> events,
  ) async {
    _verifiedEvents
      ..clear()
      ..addAll(events);
    _sortEvents();
    _loaded = true;
    await _persist();
    notifyListeners();
  }

  List<DateTime> get _practiceDays {
    final days = _sessions
        .map(
          (session) => DateTime(
            session.completedAt.year,
            session.completedAt.month,
            session.completedAt.day,
          ),
        )
        .toSet()
        .toList();
    days.sort();
    return days;
  }

  double _averageFrom(
    List<SessionRecord> sessions,
    double Function(SessionRecord session) selector,
  ) {
    if (sessions.isEmpty) return 0;
    final total = sessions.fold<double>(
      0,
      (sum, session) => sum + selector(session),
    );
    return total / sessions.length;
  }

  int _pointsFor(ArtistScoreActivityType type) {
    return _verifiedEvents
        .where((event) => event.type == type)
        .fold(
          0,
          (total, event) =>
              total + event.points.clamp(0, type.maximumPointsPerEntry).toInt(),
        );
  }

  bool _hasEvent(ArtistScoreActivityType type) {
    return _verifiedEvents.any((event) => event.type == type);
  }

  void _sortEvents() {
    _verifiedEvents.sort(
      (first, second) => second.verifiedAt.compareTo(first.verifiedAt),
    );
  }

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(_verifiedEvents.map((event) => event.toMap()).toList()),
    );
  }
}
