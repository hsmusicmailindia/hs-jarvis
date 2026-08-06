import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/learning_plan.dart';
import '../models/session_record.dart';
import '../models/voice_coach.dart';

class LearningPlanService extends ChangeNotifier {
  LearningPlanService({DateTime Function()? nowProvider})
    : _nowProvider = nowProvider ?? DateTime.now,
      _settings = _defaultSettings((nowProvider ?? DateTime.now)());

  static const _storageKey = 'hs_music_learning_plan_v1';
  static const dailyMinuteOptions = [10, 15, 20, 30, 45, 60];

  final DateTime Function() _nowProvider;
  final List<SessionRecord> _sessions = [];
  final Map<String, Set<String>> _manualCompletions = {};
  LearningPlanSettings _settings;
  bool _loaded = false;
  bool _hasSavedPlan = false;

  LearningPlanSettings get settings => _settings;
  bool get isLoaded => _loaded;
  bool get hasSavedPlan => _hasSavedPlan;

  bool get todayHasSession =>
      _sessions.any((session) => _sameDay(session.completedAt, _nowProvider()));

  int get practiceStreak {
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

  int get weeklyCompletedDays =>
      weeklyDays.where((day) => day.planned && day.completed).length;

  int get weeklyPlannedDays => weeklyDays.where((day) => day.planned).length;

  double get weeklyCompletionRate {
    if (weeklyPlannedDays == 0) return 0;
    return (weeklyCompletedDays / weeklyPlannedDays).clamp(0.0, 1.0).toDouble();
  }

  List<LearningPlanDay> get weeklyDays {
    final today = _dateOnly(_nowProvider());
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return List.generate(7, (index) {
      final date = monday.add(Duration(days: index));
      return LearningPlanDay(
        date: date,
        planned: _settings.preferredWeekdays.contains(date.weekday),
        completed: _sessions.any(
          (session) => _sameDay(session.completedAt, date),
        ),
        isToday: _sameDay(date, today),
      );
    });
  }

  List<LearningPlanTask> buildTodayTasks({
    required VoiceCoachFocus primaryFocus,
    required String course,
  }) {
    final normalizedCourse = course.trim().isEmpty ? 'Singing' : course.trim();
    final vocalCourse =
        normalizedCourse.toLowerCase().contains('sing') ||
        normalizedCourse.toLowerCase().contains('multiple');
    final warmupMinutes = math
        .max(3, (_settings.dailyMinutes * 0.2).round())
        .toInt();
    var focusMinutes = math
        .max(5, (_settings.dailyMinutes * 0.55).round())
        .toInt();
    var reviewMinutes = _settings.dailyMinutes - warmupMinutes - focusMinutes;
    if (reviewMinutes < 2) {
      focusMinutes = math
          .max(5, _settings.dailyMinutes - warmupMinutes - 2)
          .toInt();
      reviewMinutes = _settings.dailyMinutes - warmupMinutes - focusMinutes;
    }
    final completedIds = _manualCompletions[_dateKey(_nowProvider())] ?? {};

    final focusTitle = switch (normalizedCourse.toLowerCase()) {
      String value when value.contains('guitar') => 'Chord & Rhythm Control',
      String value when value.contains('piano') => 'Scale & Finger Control',
      String value when value.contains('dance') => 'Groove & Isolation Drill',
      _ => 'Adaptive ${primaryFocus.title}',
    };
    final focusDescription = vocalCourse
        ? primaryFocus.description
        : 'A focused $normalizedCourse session matched to your current level.';
    final destination = vocalCourse
        ? LearningPlanDestination.voiceCoach
        : LearningPlanDestination.studios;

    return [
      LearningPlanTask(
        id: 'daily_warmup',
        title: '$normalizedCourse Warm-up',
        description: 'Prepare your body, timing and musical attention gently.',
        minutes: warmupMinutes,
        modeLabel: 'WARM-UP',
        destination: destination,
        completed: completedIds.contains('daily_warmup'),
      ),
      LearningPlanTask(
        id: 'guided_focus',
        title: focusTitle,
        description: focusDescription,
        minutes: focusMinutes,
        modeLabel: 'MAIN PRACTICE',
        destination: destination,
        completed: todayHasSession || completedIds.contains('guided_focus'),
      ),
      LearningPlanTask(
        id: 'daily_review',
        title: 'AI Review & Notes',
        description: 'Review today’s result and lock in one improvement point.',
        minutes: reviewMinutes,
        modeLabel: 'REVIEW',
        destination: LearningPlanDestination.progress,
        completed: completedIds.contains('daily_review'),
      ),
    ];
  }

  double completionFor(List<LearningPlanTask> tasks) {
    if (tasks.isEmpty) return 0;
    final completed = tasks.where((task) => task.completed).length;
    return completed / tasks.length;
  }

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _applyMap(Map<String, dynamic>.from(jsonDecode(raw) as Map));
        _hasSavedPlan = true;
      } catch (_) {
        _settings = _defaultSettings(_nowProvider());
        _manualCompletions.clear();
        _hasSavedPlan = false;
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

  Future<void> configure({
    required LearningGoal goal,
    required LearningLevel level,
    required List<int> preferredWeekdays,
    required int dailyMinutes,
  }) async {
    final validDays =
        preferredWeekdays
            .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
            .toSet()
            .toList()
          ..sort();
    if (validDays.isEmpty || !dailyMinuteOptions.contains(dailyMinutes)) return;
    _settings = LearningPlanSettings(
      goal: goal,
      level: level,
      preferredWeekdays: validDays,
      dailyMinutes: dailyMinutes,
      createdAt: _settings.createdAt,
      updatedAt: _nowProvider(),
    );
    _hasSavedPlan = true;
    await _save();
    notifyListeners();
  }

  Future<void> toggleTask(String taskId) async {
    final key = _dateKey(_nowProvider());
    final completed = _manualCompletions.putIfAbsent(key, () => <String>{});
    if (!completed.add(taskId)) completed.remove(taskId);
    if (completed.isEmpty) _manualCompletions.remove(key);
    await _save();
    notifyListeners();
  }

  Map<String, dynamic> exportForSync() => {
    'settings': _settings.toMap(),
    'manual_completions': _manualCompletions.map(
      (key, value) => MapEntry(key, value.toList()..sort()),
    ),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    _applyMap(map);
    _loaded = true;
    _hasSavedPlan = true;
    await _save();
    notifyListeners();
  }

  void _applyMap(Map<String, dynamic> map) {
    final settingsMap = map['settings'];
    if (settingsMap is Map) {
      _settings = LearningPlanSettings.fromMap(
        Map<String, dynamic>.from(settingsMap),
      );
    }
    _manualCompletions.clear();
    final completionMap = map['manual_completions'];
    if (completionMap is Map) {
      for (final entry in completionMap.entries) {
        final value = entry.value;
        if (value is List) {
          _manualCompletions[entry.key.toString()] = value
              .whereType<String>()
              .toSet();
        }
      }
    }
    _trimOldCompletions();
  }

  Future<void> _save() async {
    _trimOldCompletions();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
  }

  void _trimOldCompletions() {
    final cutoff = _dateOnly(_nowProvider()).subtract(const Duration(days: 90));
    _manualCompletions.removeWhere((key, _) {
      final date = DateTime.tryParse(key);
      return date == null || date.isBefore(cutoff);
    });
  }

  List<DateTime> get _practiceDays {
    final days = _sessions
        .map((session) => _dateOnly(session.completedAt))
        .toSet()
        .toList();
    days.sort();
    return days;
  }

  static LearningPlanSettings _defaultSettings(DateTime now) {
    return LearningPlanSettings(
      goal: LearningGoal.strongFoundation,
      level: LearningLevel.beginner,
      preferredWeekdays: const [
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
      ],
      dailyMinutes: 20,
      createdAt: now,
      updatedAt: now,
    );
  }

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  String _dateKey(DateTime value) {
    final date = _dateOnly(value);
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  bool _sameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }
}
