import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_score.dart';
import '../models/parent_hub.dart';
import 'artist_score_service.dart';

class ParentHubService extends ChangeNotifier {
  ParentHubService({
    required ArtistScoreService artistScoreService,
    DateTime Function()? nowProvider,
  }) : _artistScoreService = artistScoreService,
       _nowProvider = nowProvider ?? DateTime.now;

  static const _storageKey = 'hs_music_parent_hub_v1';

  final ArtistScoreService _artistScoreService;
  final DateTime Function() _nowProvider;
  final List<ParentSupportGoal> _goals = [];
  final List<ParentWeeklyCheckIn> _checkIns = [];
  ParentHubProfile? _profile;
  bool _loaded = false;
  int _dataRevision = 0;

  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;
  ParentHubProfile? get profile => _profile;
  bool get hasProfile => _profile != null;
  List<ParentSupportGoal> get goals => List.unmodifiable(_goals);
  List<ParentWeeklyCheckIn> get checkIns => List.unmodifiable(_checkIns);
  int get activeGoalCount => _goals.where((item) => !item.completed).length;
  int get completedGoalCount => _goals.where((item) => item.completed).length;
  int get feedbackCount => _checkIns.length;
  int get parentFeedbackPoints => _artistScoreService.verifiedEvents
      .where((item) => item.type == ArtistScoreActivityType.parentFeedback)
      .fold<int>(0, (total, item) => total + item.points)
      .clamp(0, 40)
      .toInt();

  double get averageFamilyRating {
    if (_checkIns.isEmpty) return 0;
    return _checkIns.fold<double>(0, (sum, item) => sum + item.averageRating) /
        _checkIns.length;
  }

  String get currentWeekKey => weekKeyFor(_nowProvider());
  bool get canSubmitThisWeek =>
      _profile != null &&
      !_checkIns.any((item) => item.weekKey == currentWeekKey);

  static String weekKeyFor(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final monday = day.subtract(Duration(days: day.weekday - 1));
    return '${monday.year.toString().padLeft(4, '0')}-'
        '${monday.month.toString().padLeft(2, '0')}-'
        '${monday.day.toString().padLeft(2, '0')}';
  }

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final rawProfile = map['profile'];
        _profile = rawProfile is Map
            ? ParentHubProfile.fromMap(Map<String, dynamic>.from(rawProfile))
            : null;
        _goals
          ..clear()
          ..addAll(
            (map['goals'] as List<dynamic>? ?? const []).whereType<Map>().map(
              (item) =>
                  ParentSupportGoal.fromMap(Map<String, dynamic>.from(item)),
            ),
          );
        _checkIns
          ..clear()
          ..addAll(
            (map['check_ins'] as List<dynamic>? ?? const [])
                .whereType<Map>()
                .map(
                  (item) => ParentWeeklyCheckIn.fromMap(
                    Map<String, dynamic>.from(item),
                  ),
                ),
          );
        _repair();
      } catch (_) {
        _profile = null;
        _goals.clear();
        _checkIns.clear();
      }
    }
    _sort();
    _loaded = true;
    notifyListeners();
  }

  Future<ParentHubActionResult> saveProfile({
    required String parentName,
    required ParentRelation relation,
  }) async {
    final name = parentName.trim();
    if (name.length < 2) {
      return const ParentHubActionResult(
        success: false,
        message: 'Enter the parent or guardian name.',
      );
    }
    if (name.length > 60) {
      return const ParentHubActionResult(
        success: false,
        message: 'Parent name must stay within 60 characters.',
      );
    }
    _profile = ParentHubProfile(
      parentName: name,
      relation: relation,
      createdAt: _profile?.createdAt ?? _nowProvider(),
    );
    await _commit();
    return const ParentHubActionResult(
      success: true,
      message: 'Parent profile saved.',
    );
  }

  Future<ParentHubActionResult> addGoal({
    required String title,
    required DateTime dueDate,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.length < 3) {
      return const ParentHubActionResult(
        success: false,
        message: 'Enter a clear support goal.',
      );
    }
    if (cleanTitle.length > 100) {
      return const ParentHubActionResult(
        success: false,
        message: 'Goal must stay within 100 characters.',
      );
    }
    if (activeGoalCount >= 8) {
      return const ParentHubActionResult(
        success: false,
        message: 'Complete an active goal before adding another.',
      );
    }
    final now = _nowProvider();
    _goals.add(
      ParentSupportGoal(
        id: 'parent_goal_${now.microsecondsSinceEpoch}',
        title: cleanTitle,
        dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
        completed: false,
        createdAt: now,
      ),
    );
    await _commit();
    return const ParentHubActionResult(
      success: true,
      message: 'Family support goal added.',
    );
  }

  Future<void> toggleGoal(String goalId) async {
    final index = _goals.indexWhere((item) => item.id == goalId);
    if (index < 0) return;
    final completed = !_goals[index].completed;
    _goals[index] = _goals[index].copyWith(
      completed: completed,
      completedAt: completed ? _nowProvider() : null,
      clearCompletedAt: !completed,
    );
    await _commit();
  }

  Future<void> removeGoal(String goalId) async {
    _goals.removeWhere((item) => item.id == goalId);
    await _commit();
  }

  Future<ParentHubActionResult> submitWeeklyCheckIn({
    required int effortRating,
    required int confidenceRating,
    required int consistencyRating,
    required String note,
  }) async {
    final profile = _profile;
    if (profile == null) {
      return const ParentHubActionResult(
        success: false,
        message: 'Create the parent profile first.',
      );
    }
    if (!canSubmitThisWeek) {
      return const ParentHubActionResult(
        success: false,
        message: 'This week’s parent check-in is already complete.',
      );
    }
    final ratings = [effortRating, confidenceRating, consistencyRating];
    if (ratings.any((rating) => rating < 1 || rating > 5)) {
      return const ParentHubActionResult(
        success: false,
        message: 'Give every area a rating from 1 to 5.',
      );
    }
    final cleanNote = note.trim();
    if (cleanNote.length < 5) {
      return const ParentHubActionResult(
        success: false,
        message: 'Add a short family observation.',
      );
    }
    if (cleanNote.length > 240) {
      return const ParentHubActionResult(
        success: false,
        message: 'Family observation must stay within 240 characters.',
      );
    }
    final now = _nowProvider();
    final average = (effortRating + confidenceRating + consistencyRating) / 3;
    final points = ((average / 5) * 10).round().clamp(1, 10).toInt();
    _checkIns.add(
      ParentWeeklyCheckIn(
        id: 'parent_check_in_${now.microsecondsSinceEpoch}',
        weekKey: weekKeyFor(now),
        parentName: profile.parentName,
        relation: profile.relation,
        effortRating: effortRating,
        confidenceRating: confidenceRating,
        consistencyRating: consistencyRating,
        note: cleanNote,
        submittedAt: now,
        pointsAwarded: points,
      ),
    );
    await _artistScoreService.recordVerifiedActivity(
      type: ArtistScoreActivityType.parentFeedback,
      title: 'Weekly Parent Feedback',
      points: points,
      verifiedBy: '${profile.parentName} • ${profile.relation.label}',
      note: cleanNote,
      verifiedAt: now,
    );
    await _commit();
    return ParentHubActionResult(
      success: true,
      message: 'Weekly check-in saved • +$points Artist Score points.',
    );
  }

  Map<String, dynamic> exportForSync() => {
    'profile': _profile?.toMap(),
    'goals': _goals.map((item) => item.toMap()).toList(),
    'check_ins': _checkIns.map((item) => item.toMap()).toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final rawProfile = map['profile'];
    _profile = rawProfile is Map
        ? ParentHubProfile.fromMap(Map<String, dynamic>.from(rawProfile))
        : null;
    _goals
      ..clear()
      ..addAll(
        (map['goals'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) => ParentSupportGoal.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _checkIns
      ..clear()
      ..addAll(
        (map['check_ins'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) =>
              ParentWeeklyCheckIn.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _repair();
    _loaded = true;
    await _commit();
  }

  Future<void> _commit() async {
    _sort();
    _dataRevision++;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
    notifyListeners();
  }

  void _repair() {
    final goalIds = <String>{};
    _goals.removeWhere((item) => item.title.isEmpty || !goalIds.add(item.id));
    final weekKeys = <String>{};
    _checkIns.removeWhere(
      (item) => item.weekKey.isEmpty || !weekKeys.add(item.weekKey),
    );
  }

  void _sort() {
    _goals.sort((a, b) {
      if (a.completed != b.completed) return a.completed ? 1 : -1;
      return a.dueDate.compareTo(b.dueDate);
    });
    _checkIns.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
  }
}
