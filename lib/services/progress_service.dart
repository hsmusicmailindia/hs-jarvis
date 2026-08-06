import 'package:flutter/foundation.dart';

import '../models/session_record.dart';

class ProgressService extends ChangeNotifier {
  ProgressService();

  int _totalXp = 0;
  int _currentStreak = 0;
  int _longestStreak = 0;
  int _totalPracticeSeconds = 0;
  int _completedSessions = 0;
  int _coachScore = 0;

  DateTime? _lastPracticeDate;

  final List<PracticeSessionRecord> _practiceHistory = [];
  final Set<String> _unlockedAchievementIds = {};

  int get totalXp => _totalXp;

  int get currentStreak => _currentStreak;

  int get longestStreak => _longestStreak;

  int get totalPracticeSeconds => _totalPracticeSeconds;

  int get totalPracticeMinutes => (_totalPracticeSeconds / 60).round();

  int get completedSessions => _completedSessions;

  int get coachScore => _coachScore;

  DateTime? get lastPracticeDate => _lastPracticeDate;

  List<PracticeSessionRecord> get practiceHistory =>
      List.unmodifiable(_practiceHistory);

  Set<String> get unlockedAchievementIds =>
      Set.unmodifiable(_unlockedAchievementIds);

  String get currentLevel {
    if (_totalXp >= 5000) return 'Advanced Artist';
    if (_totalXp >= 2500) return 'Performing Artist';
    if (_totalXp >= 1000) return 'Intermediate Artist';
    if (_totalXp >= 300) return 'Rising Artist';
    return 'Beginner Artist';
  }

  int get currentLevelNumber {
    if (_totalXp >= 5000) return 5;
    if (_totalXp >= 2500) return 4;
    if (_totalXp >= 1000) return 3;
    if (_totalXp >= 300) return 2;
    return 1;
  }

  int get nextLevelXp {
    if (_totalXp < 300) return 300;
    if (_totalXp < 1000) return 1000;
    if (_totalXp < 2500) return 2500;
    if (_totalXp < 5000) return 5000;
    return 5000;
  }

  int get currentLevelStartXp {
    if (_totalXp >= 5000) return 5000;
    if (_totalXp >= 2500) return 2500;
    if (_totalXp >= 1000) return 1000;
    if (_totalXp >= 300) return 300;
    return 0;
  }

  double get levelProgress {
    if (_totalXp >= 5000) return 1;

    final requiredXp = nextLevelXp - currentLevelStartXp;

    if (requiredXp <= 0) return 1;

    final earnedXp = _totalXp - currentLevelStartXp;

    return (earnedXp / requiredXp).clamp(0.0, 1.0).toDouble();
  }

  int get xpRequiredForNextLevel {
    if (_totalXp >= 5000) return 0;

    return nextLevelXp - _totalXp;
  }

  int get weeklyPracticeSeconds {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfWeek = startOfToday.subtract(
      Duration(days: startOfToday.weekday - 1),
    );

    return _practiceHistory
        .where(
          (session) =>
              !session.completedAt.isBefore(startOfWeek) &&
              session.completedAt.isBefore(
                startOfWeek.add(const Duration(days: 7)),
              ),
        )
        .fold(0, (total, session) => total + session.practiceSeconds);
  }

  int get weeklyPracticeMinutes => (weeklyPracticeSeconds / 60).round();

  int get weeklySessionCount {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfWeek = startOfToday.subtract(
      Duration(days: startOfToday.weekday - 1),
    );

    return _practiceHistory
        .where(
          (session) =>
              !session.completedAt.isBefore(startOfWeek) &&
              session.completedAt.isBefore(
                startOfWeek.add(const Duration(days: 7)),
              ),
        )
        .length;
  }

  double get averageCoachScore {
    final scored = _practiceHistory
        .where((session) => session.coachScore > 0)
        .toList(growable: false);
    if (scored.isEmpty) return 0;

    final totalScore = scored.fold(
      0,
      (total, session) => total + session.coachScore,
    );

    return totalScore / scored.length;
  }

  List<WeeklyPracticeDay> get currentWeekProgress {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));

    return List.generate(7, (index) {
      final date = monday.add(Duration(days: index));

      final sessions = _practiceHistory.where(
        (session) => _isSameDay(session.completedAt, date),
      );

      final seconds = sessions.fold(
        0,
        (total, session) => total + session.practiceSeconds,
      );

      final xp = sessions.fold(0, (total, session) => total + session.xpEarned);

      return WeeklyPracticeDay(
        date: date,
        practiceSeconds: seconds,
        xpEarned: xp,
        sessionCount: sessions.length,
      );
    });
  }

  List<AchievementData> get achievements {
    return [
      AchievementData(
        id: 'first_session',
        title: 'First Step',
        description: 'Complete your first practice session.',
        iconName: 'play',
        unlocked: _unlockedAchievementIds.contains('first_session'),
      ),
      AchievementData(
        id: 'three_day_streak',
        title: 'Consistency Starter',
        description: 'Maintain a 3-day practice streak.',
        iconName: 'fire',
        unlocked: _unlockedAchievementIds.contains('three_day_streak'),
      ),
      AchievementData(
        id: 'seven_day_streak',
        title: 'Weekly Warrior',
        description: 'Maintain a 7-day practice streak.',
        iconName: 'calendar',
        unlocked: _unlockedAchievementIds.contains('seven_day_streak'),
      ),
      AchievementData(
        id: 'ten_sessions',
        title: 'Dedicated Artist',
        description: 'Complete 10 practice sessions.',
        iconName: 'award',
        unlocked: _unlockedAchievementIds.contains('ten_sessions'),
      ),
      AchievementData(
        id: 'one_hour',
        title: 'One Hour Club',
        description: 'Complete 60 minutes of total practice.',
        iconName: 'timer',
        unlocked: _unlockedAchievementIds.contains('one_hour'),
      ),
      AchievementData(
        id: 'five_hours',
        title: 'Practice Champion',
        description: 'Complete five hours of total practice.',
        iconName: 'trophy',
        unlocked: _unlockedAchievementIds.contains('five_hours'),
      ),
      AchievementData(
        id: 'score_ninety',
        title: 'AI Coach Star',
        description: 'Achieve a coach score of 90 or higher.',
        iconName: 'star',
        unlocked: _unlockedAchievementIds.contains('score_ninety'),
      ),
      AchievementData(
        id: 'xp_thousand',
        title: 'Rising Performer',
        description: 'Earn 1,000 total XP.',
        iconName: 'bolt',
        unlocked: _unlockedAchievementIds.contains('xp_thousand'),
      ),
    ];
  }

  List<AchievementData> syncFromSessionRecords(List<SessionRecord> records) {
    final previouslyUnlocked = Set<String>.from(_unlockedAchievementIds);
    final sortedRecords = List<SessionRecord>.from(
      records,
    )..sort((first, second) => second.completedAt.compareTo(first.completedAt));

    _practiceHistory
      ..clear()
      ..addAll(
        sortedRecords.map(
          (record) => PracticeSessionRecord(
            id: record.id,
            sessionTitle: record.title,
            moduleName: record.moduleName,
            practiceSeconds: record.practiceSeconds,
            xpEarned: record.xpEarned,
            coachScore: record.coachScore,
            completedExercises: record.completedExercises,
            completedAt: record.completedAt,
          ),
        ),
      );

    _totalXp = sortedRecords.fold(
      0,
      (total, record) => total + record.xpEarned,
    );
    _totalPracticeSeconds = sortedRecords.fold(
      0,
      (total, record) => total + record.practiceSeconds,
    );
    _completedSessions = sortedRecords.length;
    final scoredRecords = sortedRecords
        .where((record) => record.coachScore > 0)
        .toList(growable: false);
    _coachScore = scoredRecords.isEmpty
        ? 0
        : (scoredRecords.fold<int>(
                    0,
                    (total, record) => total + record.coachScore,
                  ) /
                  scoredRecords.length)
              .round();
    _lastPracticeDate = sortedRecords.isEmpty
        ? null
        : sortedRecords.first.completedAt;

    _recalculateStreaks();
    _unlockedAchievementIds.clear();
    _evaluateAchievements();

    final newlyUnlocked = achievements
        .where(
          (achievement) =>
              achievement.unlocked &&
              !previouslyUnlocked.contains(achievement.id),
        )
        .toList();

    notifyListeners();
    return newlyUnlocked;
  }

  List<AchievementData> completeSession({
    required String sessionTitle,
    required String moduleName,
    required int practiceSeconds,
    required int xpEarned,
    required int coachScore,
    int completedExercises = 0,
    DateTime? completedAt,
  }) {
    final sessionDate = completedAt ?? DateTime.now();

    final safePracticeSeconds = practiceSeconds.clamp(0, 86400).toInt();
    final safeXp = xpEarned.clamp(0, 10000).toInt();
    final safeCoachScore = coachScore.clamp(0, 100).toInt();

    _updateStreak(sessionDate);

    _totalPracticeSeconds += safePracticeSeconds;
    _totalXp += safeXp;
    _completedSessions += 1;
    _coachScore = _calculateUpdatedCoachScore(safeCoachScore);
    _lastPracticeDate = sessionDate;

    _practiceHistory.insert(
      0,
      PracticeSessionRecord(
        id: sessionDate.microsecondsSinceEpoch.toString(),
        sessionTitle: sessionTitle,
        moduleName: moduleName,
        practiceSeconds: safePracticeSeconds,
        xpEarned: safeXp,
        coachScore: safeCoachScore,
        completedExercises: completedExercises.clamp(0, 1000).toInt(),
        completedAt: sessionDate,
      ),
    );

    final newlyUnlocked = _evaluateAchievements();

    notifyListeners();

    return newlyUnlocked;
  }

  void addXp(int amount) {
    if (amount <= 0) return;

    _totalXp += amount;
    _evaluateAchievements();
    notifyListeners();
  }

  void updateCoachScore(int score) {
    final safeScore = score.clamp(0, 100).toInt();

    _coachScore = _calculateUpdatedCoachScore(safeScore);
    _evaluateAchievements();

    notifyListeners();
  }

  void resetProgress() {
    _totalXp = 0;
    _currentStreak = 0;
    _longestStreak = 0;
    _totalPracticeSeconds = 0;
    _completedSessions = 0;
    _coachScore = 0;
    _lastPracticeDate = null;

    _practiceHistory.clear();
    _unlockedAchievementIds.clear();

    notifyListeners();
  }

  ProgressSnapshot createSnapshot() {
    return ProgressSnapshot(
      totalXp: _totalXp,
      currentStreak: _currentStreak,
      longestStreak: _longestStreak,
      totalPracticeSeconds: _totalPracticeSeconds,
      completedSessions: _completedSessions,
      coachScore: _coachScore,
      lastPracticeDate: _lastPracticeDate,
      practiceHistory: List.unmodifiable(_practiceHistory),
      unlockedAchievementIds: Set.unmodifiable(_unlockedAchievementIds),
    );
  }

  void restoreSnapshot(ProgressSnapshot snapshot) {
    _totalXp = snapshot.totalXp;
    _currentStreak = snapshot.currentStreak;
    _longestStreak = snapshot.longestStreak;
    _totalPracticeSeconds = snapshot.totalPracticeSeconds;
    _completedSessions = snapshot.completedSessions;
    _coachScore = snapshot.coachScore;
    _lastPracticeDate = snapshot.lastPracticeDate;

    _practiceHistory
      ..clear()
      ..addAll(snapshot.practiceHistory);

    _unlockedAchievementIds
      ..clear()
      ..addAll(snapshot.unlockedAchievementIds);

    notifyListeners();
  }

  void _updateStreak(DateTime sessionDate) {
    final normalizedSessionDate = DateTime(
      sessionDate.year,
      sessionDate.month,
      sessionDate.day,
    );

    if (_lastPracticeDate == null) {
      _currentStreak = 1;
      _longestStreak = 1;
      return;
    }

    final normalizedLastDate = DateTime(
      _lastPracticeDate!.year,
      _lastPracticeDate!.month,
      _lastPracticeDate!.day,
    );

    final difference = normalizedSessionDate
        .difference(normalizedLastDate)
        .inDays;

    if (difference == 0) {
      return;
    }

    if (difference == 1) {
      _currentStreak += 1;
    } else if (difference > 1) {
      _currentStreak = 1;
    }

    if (_currentStreak > _longestStreak) {
      _longestStreak = _currentStreak;
    }
  }

  int _calculateUpdatedCoachScore(int latestScore) {
    if (latestScore <= 0) return _coachScore;
    if (_completedSessions == 0 || _coachScore == 0) {
      return latestScore;
    }

    return ((_coachScore * 0.70) + (latestScore * 0.30)).round();
  }

  List<AchievementData> _evaluateAchievements() {
    final newlyUnlockedIds = <String>[];

    void unlock(String id, bool condition) {
      if (condition && !_unlockedAchievementIds.contains(id)) {
        _unlockedAchievementIds.add(id);
        newlyUnlockedIds.add(id);
      }
    }

    unlock('first_session', _completedSessions >= 1);

    unlock('three_day_streak', _currentStreak >= 3);

    unlock('seven_day_streak', _currentStreak >= 7);

    unlock('ten_sessions', _completedSessions >= 10);

    unlock('one_hour', _totalPracticeSeconds >= 3600);

    unlock('five_hours', _totalPracticeSeconds >= 18000);

    unlock(
      'score_ninety',
      _practiceHistory.any((session) => session.coachScore >= 90),
    );

    unlock('xp_thousand', _totalXp >= 1000);

    return achievements
        .where((achievement) => newlyUnlockedIds.contains(achievement.id))
        .toList();
  }

  bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  void _recalculateStreaks() {
    if (_practiceHistory.isEmpty) {
      _currentStreak = 0;
      _longestStreak = 0;
      return;
    }

    final practiceDays =
        _practiceHistory
            .map(
              (session) => DateTime(
                session.completedAt.year,
                session.completedAt.month,
                session.completedAt.day,
              ),
            )
            .toSet()
            .toList()
          ..sort();

    var runningStreak = 1;
    var longestStreak = 1;

    for (var index = 1; index < practiceDays.length; index++) {
      final difference = practiceDays[index]
          .difference(practiceDays[index - 1])
          .inDays;
      runningStreak = difference == 1 ? runningStreak + 1 : 1;
      if (runningStreak > longestStreak) {
        longestStreak = runningStreak;
      }
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysSinceLastPractice = today.difference(practiceDays.last).inDays;

    _longestStreak = longestStreak;
    _currentStreak = daysSinceLastPractice <= 1 ? runningStreak : 0;
  }
}

class PracticeSessionRecord {
  const PracticeSessionRecord({
    required this.id,
    required this.sessionTitle,
    required this.moduleName,
    required this.practiceSeconds,
    required this.xpEarned,
    required this.coachScore,
    required this.completedExercises,
    required this.completedAt,
  });

  final String id;
  final String sessionTitle;
  final String moduleName;
  final int practiceSeconds;
  final int xpEarned;
  final int coachScore;
  final int completedExercises;
  final DateTime completedAt;

  int get practiceMinutes => (practiceSeconds / 60).round();
}

class WeeklyPracticeDay {
  const WeeklyPracticeDay({
    required this.date,
    required this.practiceSeconds,
    required this.xpEarned,
    required this.sessionCount,
  });

  final DateTime date;
  final int practiceSeconds;
  final int xpEarned;
  final int sessionCount;

  int get practiceMinutes => (practiceSeconds / 60).round();

  bool get practiced => practiceSeconds > 0;
}

class AchievementData {
  const AchievementData({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;
  final String iconName;
  final bool unlocked;
}

class ProgressSnapshot {
  const ProgressSnapshot({
    required this.totalXp,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalPracticeSeconds,
    required this.completedSessions,
    required this.coachScore,
    required this.lastPracticeDate,
    required this.practiceHistory,
    required this.unlockedAchievementIds,
  });

  final int totalXp;
  final int currentStreak;
  final int longestStreak;
  final int totalPracticeSeconds;
  final int completedSessions;
  final int coachScore;
  final DateTime? lastPracticeDate;
  final List<PracticeSessionRecord> practiceHistory;
  final Set<String> unlockedAchievementIds;
}
