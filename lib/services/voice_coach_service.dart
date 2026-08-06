import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/session_record.dart';
import '../models/voice_coach.dart';

class VoiceCoachService extends ChangeNotifier {
  VoiceCoachService({DateTime Function()? nowProvider})
    : _nowProvider = nowProvider ?? DateTime.now;

  static const _storageKey = 'hs_music_voice_coach_settings_v1';
  static const dailyTargetOptions = [10, 15, 20, 30, 45, 60];

  final DateTime Function() _nowProvider;
  final List<SessionRecord> _sessions = [];
  int _dailyTargetMinutes = 20;
  bool _loaded = false;

  bool get isLoaded => _loaded;
  int get dailyTargetMinutes => _dailyTargetMinutes;
  int get weeklyGoalDays => 5;
  List<SessionRecord> get _performanceSessions => _sessions
      .where(
        (session) =>
            session.coachScore > 0 ||
            session.averageAccuracy > 0 ||
            session.averageStability > 0,
      )
      .toList(growable: false);

  int get completedSessions => _performanceSessions.length;

  double get averageCoachScore =>
      _average((session) => session.coachScore.toDouble());

  double get averageAccuracy => _average((session) => session.averageAccuracy);

  double get averageStability =>
      _average((session) => session.averageStability);

  double get averageSustain =>
      _average((session) => session.bestSustainSeconds);

  int get readinessScore {
    if (_performanceSessions.isEmpty) return 0;
    final sustainScore = (averageSustain / 4.0).clamp(0.0, 1.0) * 100;
    return (averageCoachScore * 0.25 +
            averageAccuracy * 0.35 +
            averageStability * 0.25 +
            sustainScore * 0.15)
        .round()
        .clamp(0, 100)
        .toInt();
  }

  String get readinessLabel {
    if (_performanceSessions.isEmpty) return 'Ready to learn';
    if (readinessScore >= 85) return 'Performance ready';
    if (readinessScore >= 70) return 'Strong foundation';
    if (readinessScore >= 50) return 'Building control';
    return 'Foundation phase';
  }

  VoiceCoachFocus get primaryFocus {
    if (_performanceSessions.isEmpty) return VoiceCoachFocus.surAccuracy;

    final values = <VoiceCoachFocus, double>{
      VoiceCoachFocus.surAccuracy: averageAccuracy,
      VoiceCoachFocus.voiceStability: averageStability,
      VoiceCoachFocus.breathControl:
          (averageSustain / 4.0).clamp(0.0, 1.0).toDouble() * 100,
    };
    return values.entries.reduce((a, b) => a.value <= b.value ? a : b).key;
  }

  VoiceCoachFocus get strongestFocus {
    if (_performanceSessions.isEmpty) return VoiceCoachFocus.consistency;

    final values = <VoiceCoachFocus, double>{
      VoiceCoachFocus.surAccuracy: averageAccuracy,
      VoiceCoachFocus.voiceStability: averageStability,
      VoiceCoachFocus.breathControl:
          (averageSustain / 4.0).clamp(0.0, 1.0).toDouble() * 100,
    };
    return values.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  String get coachMessage {
    if (_performanceSessions.isEmpty) {
      return 'Complete your first Vocal AI session. I will analyse your sur, stability and breath to build a personal plan.';
    }

    return switch (primaryFocus) {
      VoiceCoachFocus.surAccuracy =>
        'Your sur accuracy is ${averageAccuracy.round()}%. Today, sing slowly and let every note settle before moving ahead.',
      VoiceCoachFocus.voiceStability =>
        'Your stability is ${averageStability.round()}%. Use soft volume and hold each note without pushing the voice.',
      VoiceCoachFocus.breathControl =>
        'Your best average sustain is ${averageSustain.toStringAsFixed(1)} seconds. Keep the airflow smooth and aim for four seconds.',
      _ => primaryFocus.description,
    };
  }

  int get currentStreak {
    final days = _practiceDays;
    if (days.isEmpty) return 0;

    final today = _dateOnly(_nowProvider());
    if (today.difference(days.last).inDays > 1) return 0;

    var streak = 1;
    for (var index = days.length - 1; index > 0; index--) {
      if (days[index].difference(days[index - 1]).inDays != 1) break;
      streak++;
    }
    return streak;
  }

  int get weeklyDaysCompleted {
    final monday = _startOfWeek(_nowProvider());
    final sundayEnd = monday.add(const Duration(days: 7));
    return _practiceDays
        .where((day) => !day.isBefore(monday) && day.isBefore(sundayEnd))
        .length;
  }

  int get weeklyPracticeMinutes {
    final monday = _startOfWeek(_nowProvider());
    final sundayEnd = monday.add(const Duration(days: 7));
    final seconds = _sessions
        .where(
          (session) =>
              !session.completedAt.isBefore(monday) &&
              session.completedAt.isBefore(sundayEnd),
        )
        .fold(0, (total, session) => total + session.practiceSeconds);
    return (seconds / 60).round();
  }

  double get weeklyGoalProgress =>
      (weeklyDaysCompleted / weeklyGoalDays).clamp(0.0, 1.0).toDouble();

  bool get todayCompleted =>
      _sessions.any((session) => _sameDay(session.completedAt, _nowProvider()));

  int get performanceTrendPoints {
    final sessions = _sortedSessions;
    if (sessions.length < 4) return 0;

    final recentCount = math.min(3, sessions.length).toInt();
    final recent = sessions.take(recentCount).toList();
    final older = sessions.skip(recentCount).take(3).toList();
    if (older.isEmpty) return 0;

    final recentAverage =
        recent.fold<int>(0, (total, session) => total + session.coachScore) /
        recent.length;
    final olderAverage =
        older.fold<int>(0, (total, session) => total + session.coachScore) /
        older.length;
    return (recentAverage - olderAverage).round();
  }

  String get performanceTrendLabel {
    if (_performanceSessions.length < 4) return 'Building baseline';
    if (performanceTrendPoints >= 3) {
      return '+$performanceTrendPoints improving';
    }
    if (performanceTrendPoints <= -3) {
      return '${performanceTrendPoints.abs()} points to recover';
    }
    return 'Performance steady';
  }

  List<VoiceCoachExercise> get todayExercises {
    final warmupMinutes = math
        .max(3, (_dailyTargetMinutes * 0.25).round())
        .toInt();
    final focusMinutes = math
        .max(4, (_dailyTargetMinutes * 0.45).round())
        .toInt();
    final checkMinutes = math
        .max(3, _dailyTargetMinutes - warmupMinutes - focusMinutes)
        .toInt();

    final focusExercise = switch (primaryFocus) {
      VoiceCoachFocus.surAccuracy => VoiceCoachExercise(
        title: 'Sa–Re Precision',
        description: 'Slow sargam with a clean landing on every target note.',
        minutes: focusMinutes,
        focus: VoiceCoachFocus.surAccuracy,
        modeLabel: 'FOCUS',
      ),
      VoiceCoachFocus.voiceStability => VoiceCoachExercise(
        title: 'Steady Note Holds',
        description: 'Hold Sa and Pa softly while reducing pitch movement.',
        minutes: focusMinutes,
        focus: VoiceCoachFocus.voiceStability,
        modeLabel: 'FOCUS',
      ),
      VoiceCoachFocus.breathControl => VoiceCoachExercise(
        title: 'Breath & Sustain',
        description: 'Smooth airflow with controlled four-second note holds.',
        minutes: focusMinutes,
        focus: VoiceCoachFocus.breathControl,
        modeLabel: 'FOCUS',
      ),
      _ => VoiceCoachExercise(
        title: 'Focused Vocal Riyaaz',
        description: primaryFocus.description,
        minutes: focusMinutes,
        focus: primaryFocus,
        modeLabel: 'FOCUS',
      ),
    };

    return [
      VoiceCoachExercise(
        title: 'Gentle Vocal Warm-up',
        description: 'Relaxed humming, lip rolls and easy Sa practice.',
        minutes: warmupMinutes,
        focus: VoiceCoachFocus.breathControl,
        modeLabel: 'WARM-UP',
      ),
      focusExercise,
      VoiceCoachExercise(
        title: 'Vocal AI Check',
        description: 'Finish with live sur, stability and sustain analysis.',
        minutes: checkMinutes,
        focus: VoiceCoachFocus.surAccuracy,
        modeLabel: 'AI CHECK',
      ),
    ];
  }

  List<VoiceCoachDayPlan> get weeklyPlan {
    final today = _dateOnly(_nowProvider());
    final monday = _startOfWeek(today);
    final focuses = <VoiceCoachFocus>[
      VoiceCoachFocus.surAccuracy,
      VoiceCoachFocus.breathControl,
      VoiceCoachFocus.voiceStability,
      VoiceCoachFocus.vocalRange,
      VoiceCoachFocus.expression,
      VoiceCoachFocus.surAccuracy,
      VoiceCoachFocus.consistency,
    ];
    final titles = <String>[
      'Sur Foundation',
      'Breath & Sustain',
      'Steady Voice',
      'Comfort Range',
      'Expression Day',
      'Performance Check',
      'Recovery & Review',
    ];

    return List.generate(7, (index) {
      final date = monday.add(Duration(days: index));
      final isToday = _sameDay(date, today);
      final focus = isToday ? primaryFocus : focuses[index];
      return VoiceCoachDayPlan(
        dayNumber: index + 1,
        date: date,
        title: isToday ? 'Adaptive ${focus.title}' : titles[index],
        focus: focus,
        targetMinutes: index == 6
            ? math.max(10, _dailyTargetMinutes - 5).toInt()
            : _dailyTargetMinutes,
        completed: _sessions.any(
          (session) => _sameDay(session.completedAt, date),
        ),
        isToday: isToday,
      );
    });
  }

  List<VoiceCoachSignal> get performanceSignals => [
    VoiceCoachSignal(
      label: 'Sur Accuracy',
      value: averageAccuracy.clamp(0.0, 100.0).toDouble(),
      detail: '${averageAccuracy.round()}%',
    ),
    VoiceCoachSignal(
      label: 'Voice Stability',
      value: averageStability.clamp(0.0, 100.0).toDouble(),
      detail: '${averageStability.round()}%',
    ),
    VoiceCoachSignal(
      label: 'Breath Sustain',
      value: ((averageSustain / 4.0).clamp(0.0, 1.0) * 100).toDouble(),
      detail: '${averageSustain.toStringAsFixed(1)} sec',
    ),
    VoiceCoachSignal(
      label: 'Coach Score',
      value: averageCoachScore.clamp(0.0, 100.0).toDouble(),
      detail: '${averageCoachScore.round()}',
    ),
  ];

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final savedTarget = (map['dailyTargetMinutes'] as num?)?.toInt();
        if (savedTarget != null && dailyTargetOptions.contains(savedTarget)) {
          _dailyTargetMinutes = savedTarget;
        }
      } catch (_) {
        _dailyTargetMinutes = 20;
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

  Future<void> setDailyTargetMinutes(int minutes) async {
    if (!dailyTargetOptions.contains(minutes) ||
        minutes == _dailyTargetMinutes) {
      return;
    }
    _dailyTargetMinutes = minutes;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode({'dailyTargetMinutes': _dailyTargetMinutes}),
    );
    notifyListeners();
  }

  Future<void> replaceDailyTargetFromSync(int minutes) async {
    if (!dailyTargetOptions.contains(minutes)) return;
    _dailyTargetMinutes = minutes;
    _loaded = true;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode({'dailyTargetMinutes': _dailyTargetMinutes}),
    );
    notifyListeners();
  }

  List<SessionRecord> get _sortedSessions {
    final result = List<SessionRecord>.from(_performanceSessions);
    result.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return result;
  }

  List<DateTime> get _practiceDays {
    final days = _sessions
        .map((session) => _dateOnly(session.completedAt))
        .toSet()
        .toList();
    days.sort();
    return days;
  }

  double _average(double Function(SessionRecord session) selector) {
    if (_performanceSessions.isEmpty) return 0;
    final total = _performanceSessions.fold<double>(
      0,
      (sum, session) => sum + selector(session),
    );
    return total / _performanceSessions.length;
  }

  DateTime _startOfWeek(DateTime value) {
    final date = _dateOnly(value);
    return date.subtract(Duration(days: date.weekday - 1));
  }

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  bool _sameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }
}
