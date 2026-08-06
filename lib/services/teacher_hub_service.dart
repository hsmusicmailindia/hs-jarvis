import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/teacher_hub.dart';

class TeacherHubService extends ChangeNotifier {
  TeacherHubService({DateTime Function()? nowProvider})
    : _nowProvider = nowProvider ?? DateTime.now;

  static const _storageKey = 'hs_music_teacher_hub_v1';

  final DateTime Function() _nowProvider;
  TeacherHubProfile _profile = const TeacherHubProfile();
  final List<TeacherBatch> _batches = [];
  final List<TeacherLessonPlan> _lessonPlans = [];
  final List<TeacherAttendanceRecord> _attendance = [];
  bool _loaded = false;
  int _dataRevision = 0;

  TeacherHubProfile get profile => _profile;
  List<TeacherBatch> get batches => List.unmodifiable(_batches);
  List<TeacherLessonPlan> get lessonPlans => List.unmodifiable(_lessonPlans);
  List<TeacherAttendanceRecord> get attendanceRecords =>
      List.unmodifiable(_attendance);
  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;

  String get displayName => _profile.teacherName.trim().isEmpty
      ? 'HS MUSIC Faculty'
      : _profile.teacherName.trim();

  String get initials {
    final parts = displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'HS';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  int get activeBatchCount => _batches.where((batch) => batch.active).length;
  int get totalStudentSeats => _batches
      .where((batch) => batch.active)
      .fold(0, (total, batch) => total + batch.studentCount);
  int get pendingLessonCount =>
      _lessonPlans.where((plan) => !plan.completed).length;
  int get completedLessonCount =>
      _lessonPlans.where((plan) => plan.completed).length;

  List<TeacherBatch> get todayBatches {
    final weekday = _nowProvider().weekday;
    return _batches
        .where((batch) => batch.active && batch.weekdays.contains(weekday))
        .toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
  }

  double get averageAttendance {
    final valid = _attendance.where((record) => record.totalCount > 0).toList();
    if (valid.isEmpty) return 0;
    return valid.fold<double>(0, (sum, record) => sum + record.percentage) /
        valid.length;
  }

  int get profileCompleteness {
    var result = 40;
    if (_profile.teacherName.trim().length >= 2) result += 25;
    if (_profile.bio.trim().length >= 20) result += 20;
    if (_batches.isNotEmpty) result += 15;
    return result.clamp(0, 100).toInt();
  }

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final rawProfile = map['profile'];
        if (rawProfile is Map) {
          _profile = TeacherHubProfile.fromMap(
            Map<String, dynamic>.from(rawProfile),
          );
        }
        _batches
          ..clear()
          ..addAll(
            (map['batches'] as List<dynamic>? ?? const []).whereType<Map>().map(
              (item) => TeacherBatch.fromMap(Map<String, dynamic>.from(item)),
            ),
          );
        _lessonPlans
          ..clear()
          ..addAll(
            (map['lesson_plans'] as List<dynamic>? ?? const [])
                .whereType<Map>()
                .map(
                  (item) => TeacherLessonPlan.fromMap(
                    Map<String, dynamic>.from(item),
                  ),
                ),
          );
        _attendance
          ..clear()
          ..addAll(
            (map['attendance'] as List<dynamic>? ?? const [])
                .whereType<Map>()
                .map(
                  (item) => TeacherAttendanceRecord.fromMap(
                    Map<String, dynamic>.from(item),
                  ),
                ),
          );
        _repairReferences();
        _sortData();
      } catch (_) {
        _profile = const TeacherHubProfile();
        _batches.clear();
        _lessonPlans.clear();
        _attendance.clear();
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<TeacherHubActionResult> updateProfile({
    required String teacherName,
    required String specialization,
    required String branch,
    required String bio,
  }) async {
    final cleanName = teacherName.trim();
    final cleanBio = bio.trim();
    if (cleanName.length < 2) {
      return const TeacherHubActionResult(
        success: false,
        message: 'Enter the teacher name.',
      );
    }
    if (cleanBio.length > 180) {
      return const TeacherHubActionResult(
        success: false,
        message: 'Teacher bio must stay within 180 characters.',
      );
    }
    _profile = TeacherHubProfile(
      teacherName: cleanName,
      specialization: teacherCourseOptions.contains(specialization)
          ? specialization
          : 'Singing',
      branch: teacherBranchOptions.contains(branch) ? branch : 'Preetam Nagar',
      bio: cleanBio,
    );
    await _commit();
    return const TeacherHubActionResult(
      success: true,
      message: 'Teacher profile saved.',
    );
  }

  Future<TeacherHubActionResult> createBatch({
    required String name,
    required String course,
    required String branch,
    required List<int> weekdays,
    required int startMinutes,
    required int durationMinutes,
    required int studentCount,
  }) async {
    final cleanName = name.trim();
    final days = weekdays.where((day) => day >= 1 && day <= 7).toSet().toList()
      ..sort();
    if (cleanName.length < 2) {
      return const TeacherHubActionResult(
        success: false,
        message: 'Enter a batch name.',
      );
    }
    if (days.isEmpty) {
      return const TeacherHubActionResult(
        success: false,
        message: 'Select at least one class day.',
      );
    }
    final now = _nowProvider();
    _batches.add(
      TeacherBatch(
        id: 'batch_${now.microsecondsSinceEpoch}',
        name: cleanName,
        course: teacherCourseOptions.contains(course) ? course : 'Singing',
        branch: teacherBranchOptions.contains(branch)
            ? branch
            : 'Preetam Nagar',
        weekdays: days,
        startMinutes: startMinutes.clamp(0, 1439).toInt(),
        durationMinutes: durationMinutes.clamp(30, 180).toInt(),
        studentCount: studentCount.clamp(0, 100).toInt(),
        active: true,
      ),
    );
    await _commit();
    return const TeacherHubActionResult(
      success: true,
      message: 'Teaching batch added.',
    );
  }

  Future<void> toggleBatchActive(String id) async {
    final index = _batches.indexWhere((batch) => batch.id == id);
    if (index < 0) return;
    _batches[index] = _batches[index].copyWith(active: !_batches[index].active);
    await _commit();
  }

  Future<TeacherHubActionResult> createLessonPlan({
    required String batchId,
    required String title,
    required String focus,
    required int durationMinutes,
    required DateTime dueDate,
  }) async {
    if (!_batches.any((batch) => batch.id == batchId)) {
      return const TeacherHubActionResult(
        success: false,
        message: 'Create a batch before adding a lesson plan.',
      );
    }
    if (title.trim().length < 2) {
      return const TeacherHubActionResult(
        success: false,
        message: 'Enter a lesson title.',
      );
    }
    final now = _nowProvider();
    _lessonPlans.add(
      TeacherLessonPlan(
        id: 'lesson_${now.microsecondsSinceEpoch}',
        batchId: batchId,
        title: title.trim(),
        focus: focus.trim(),
        durationMinutes: durationMinutes.clamp(15, 180).toInt(),
        dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
        createdAt: now,
        completed: false,
      ),
    );
    await _commit();
    return const TeacherHubActionResult(
      success: true,
      message: 'Lesson plan added.',
    );
  }

  Future<void> toggleLessonComplete(String id) async {
    final index = _lessonPlans.indexWhere((plan) => plan.id == id);
    if (index < 0) return;
    _lessonPlans[index] = _lessonPlans[index].copyWith(
      completed: !_lessonPlans[index].completed,
    );
    await _commit();
  }

  Future<TeacherHubActionResult> recordAttendance({
    required String batchId,
    required int presentCount,
    required int totalCount,
    DateTime? date,
  }) async {
    if (!_batches.any((batch) => batch.id == batchId)) {
      return const TeacherHubActionResult(
        success: false,
        message: 'Select an active batch.',
      );
    }
    final safeTotal = totalCount.clamp(1, 100).toInt();
    final safePresent = presentCount.clamp(0, safeTotal).toInt();
    final value = date ?? _nowProvider();
    final day = DateTime(value.year, value.month, value.day);
    _attendance.removeWhere(
      (record) => record.batchId == batchId && _sameDay(record.date, day),
    );
    _attendance.add(
      TeacherAttendanceRecord(
        id: 'attendance_${batchId}_${day.millisecondsSinceEpoch}',
        batchId: batchId,
        date: day,
        presentCount: safePresent,
        totalCount: safeTotal,
      ),
    );
    await _commit();
    return TeacherHubActionResult(
      success: true,
      message: 'Attendance saved • $safePresent/$safeTotal present.',
    );
  }

  String batchName(String id) {
    for (final batch in _batches) {
      if (batch.id == id) return batch.name;
    }
    return 'Archived Batch';
  }

  Map<String, dynamic> exportForSync() => {
    'profile': _profile.toMap(),
    'batches': _batches.map((batch) => batch.toMap()).toList(),
    'lesson_plans': _lessonPlans.map((plan) => plan.toMap()).toList(),
    'attendance': _attendance.map((record) => record.toMap()).toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final rawProfile = map['profile'];
    if (rawProfile is Map) {
      _profile = TeacherHubProfile.fromMap(
        Map<String, dynamic>.from(rawProfile),
      );
    }
    _batches
      ..clear()
      ..addAll(
        (map['batches'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) => TeacherBatch.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _lessonPlans
      ..clear()
      ..addAll(
        (map['lesson_plans'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) =>
                  TeacherLessonPlan.fromMap(Map<String, dynamic>.from(item)),
            ),
      );
    _attendance
      ..clear()
      ..addAll(
        (map['attendance'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) =>
              TeacherAttendanceRecord.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _repairReferences();
    _sortData();
    await _commit();
  }

  Future<void> _commit() async {
    _sortData();
    _dataRevision++;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
    notifyListeners();
  }

  void _repairReferences() {
    final batchIds = _batches.map((batch) => batch.id).toSet();
    _lessonPlans.removeWhere((plan) => !batchIds.contains(plan.batchId));
    _attendance.removeWhere((record) => !batchIds.contains(record.batchId));
  }

  void _sortData() {
    _batches.sort((a, b) {
      if (a.active != b.active) return a.active ? -1 : 1;
      return a.startMinutes.compareTo(b.startMinutes);
    });
    _lessonPlans.sort((a, b) {
      if (a.completed != b.completed) return a.completed ? 1 : -1;
      return a.dueDate.compareTo(b.dueDate);
    });
    _attendance.sort((a, b) => b.date.compareTo(a.date));
  }

  bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
