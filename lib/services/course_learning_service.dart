import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_score.dart';
import '../models/course_learning.dart';
import 'artist_score_service.dart';
import 'teacher_hub_service.dart';

class CourseLearningService extends ChangeNotifier {
  CourseLearningService({
    required ArtistScoreService artistScoreService,
    required TeacherHubService teacherHubService,
    DateTime Function()? nowProvider,
  }) : _artistScoreService = artistScoreService,
       _teacherHubService = teacherHubService,
       _nowProvider = nowProvider ?? DateTime.now,
       _courses = _buildCourseCatalog();

  static const _storageKey = 'hs_music_course_learning_v1';

  final ArtistScoreService _artistScoreService;
  final TeacherHubService _teacherHubService;
  final DateTime Function() _nowProvider;
  final List<HsMusicCourse> _courses;
  final Map<String, CourseEnrollment> _enrollments = {};
  final List<StudentHomework> _homework = [];
  final List<TeacherCourseAssignment> _teacherAssignments = [];

  bool _loaded = false;
  int _dataRevision = 0;

  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;
  List<HsMusicCourse> get courses => List.unmodifiable(_courses);
  List<CourseEnrollment> get enrollments =>
      List.unmodifiable(_enrollments.values);
  List<StudentHomework> get homework => List.unmodifiable(_homework);
  List<TeacherCourseAssignment> get teacherAssignments =>
      List.unmodifiable(_teacherAssignments);

  List<HsMusicCourse> get enrolledCourses {
    final result = _courses
        .where((course) => _enrollments.containsKey(course.id))
        .toList();
    result.sort((first, second) {
      final firstDate = _enrollments[first.id]!.lastOpenedAt;
      final secondDate = _enrollments[second.id]!.lastOpenedAt;
      return secondDate.compareTo(firstDate);
    });
    return result;
  }

  int get completedLessonCount => _enrollments.values.fold(
    0,
    (total, enrollment) => total + enrollment.completedLessonIds.length,
  );

  int get completedExerciseCount => _enrollments.values.fold(
    0,
    (total, enrollment) => total + enrollment.completedExerciseIds.length,
  );

  int get pendingHomeworkCount => _homework
      .where((item) => item.status != LearningWorkStatus.completed)
      .length;

  int get pendingTeacherAssignmentCount => _teacherAssignments
      .where(
        (item) =>
            item.status != LearningWorkStatus.submitted &&
            item.status != LearningWorkStatus.reviewed &&
            item.status != LearningWorkStatus.completed,
      )
      .length;

  double get overallProgress {
    final enrolled = enrolledCourses;
    if (enrolled.isEmpty) return 0;
    final totalLessons = enrolled.fold<int>(
      0,
      (total, course) => total + course.totalLessons,
    );
    if (totalLessons == 0) return 0;
    return (completedLessonCount / totalLessons).clamp(0.0, 1.0).toDouble();
  }

  HsMusicCourse? courseById(String id) {
    for (final course in _courses) {
      if (course.id == id) return course;
    }
    return null;
  }

  HsCourseLesson? lessonById(String courseId, String lessonId) {
    final course = courseById(courseId);
    if (course == null) return null;
    for (final lesson in course.lessons) {
      if (lesson.id == lessonId) return lesson;
    }
    return null;
  }

  CourseEnrollment? enrollmentFor(String courseId) => _enrollments[courseId];

  bool isEnrolled(String courseId) => _enrollments.containsKey(courseId);

  double progressFor(String courseId) {
    final course = courseById(courseId);
    final enrollment = _enrollments[courseId];
    if (course == null || enrollment == null || course.totalLessons == 0) {
      return 0;
    }
    return (enrollment.completedLessonIds.length / course.totalLessons)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  bool isLessonComplete(String courseId, String lessonId) =>
      _enrollments[courseId]?.completedLessonIds.contains(lessonId) == true;

  bool isExerciseComplete(String courseId, String lessonId) =>
      _enrollments[courseId]?.completedExerciseIds.contains(lessonId) == true;

  bool isBookmarked(String courseId, String lessonId) =>
      _enrollments[courseId]?.bookmarkedLessonIds.contains(lessonId) == true;

  bool isLessonUnlocked(String courseId, String lessonId) {
    final course = courseById(courseId);
    final enrollment = _enrollments[courseId];
    if (course == null || enrollment == null) return false;
    final index = course.lessons.indexWhere((lesson) => lesson.id == lessonId);
    if (index < 0) return false;
    if (index == 0) return true;
    return enrollment.completedLessonIds.contains(course.lessons[index - 1].id);
  }

  HsCourseLesson? nextLessonFor(String courseId) {
    final course = courseById(courseId);
    final enrollment = _enrollments[courseId];
    if (course == null || enrollment == null) return null;
    for (final lesson in course.lessons) {
      if (!enrollment.completedLessonIds.contains(lesson.id) &&
          isLessonUnlocked(courseId, lesson.id)) {
        return lesson;
      }
    }
    return null;
  }

  HsMusicCourse recommendedCourseFor(String studentCourse) {
    final normalized = studentCourse.toLowerCase();
    final category = normalized.contains('guitar')
        ? HsCourseCategory.guitar
        : normalized.contains('piano') || normalized.contains('keyboard')
        ? HsCourseCategory.piano
        : normalized.contains('dance')
        ? HsCourseCategory.dance
        : HsCourseCategory.singing;
    return _courses.firstWhere(
      (course) =>
          course.category == category &&
          course.level.toLowerCase() == 'beginner',
      orElse: () => _courses.first,
    );
  }

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _applyMap(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {
        _enrollments.clear();
        _homework.clear();
        _teacherAssignments.clear();
      }
    }
    _repairData();
    _sortWork();
    _loaded = true;
    notifyListeners();
  }

  Future<CourseLearningActionResult> enrollCourse(String courseId) async {
    await load();
    final course = courseById(courseId);
    if (course == null) {
      return const CourseLearningActionResult(
        success: false,
        message: 'This course is not available.',
      );
    }
    if (_enrollments.containsKey(courseId)) {
      return CourseLearningActionResult(
        success: true,
        message: '${course.title} is already in My Learning.',
      );
    }
    final now = _nowProvider();
    _enrollments[courseId] = CourseEnrollment(
      courseId: courseId,
      enrolledAt: now,
      lastOpenedAt: now,
      completedLessonIds: const {},
      completedExerciseIds: const {},
      bookmarkedLessonIds: const {},
    );
    await _commit();
    return CourseLearningActionResult(
      success: true,
      message: '${course.title} added to My Learning.',
    );
  }

  Future<CourseLearningActionResult> openLesson(
    String courseId,
    String lessonId,
  ) async {
    final lesson = lessonById(courseId, lessonId);
    final enrollment = _enrollments[courseId];
    if (lesson == null || enrollment == null) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Enroll in the course before opening lessons.',
      );
    }
    if (!isLessonUnlocked(courseId, lessonId)) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Complete the previous lesson to unlock this lesson.',
      );
    }
    _enrollments[courseId] = enrollment.copyWith(
      lastOpenedAt: _nowProvider(),
      lastLessonId: lessonId,
    );
    await _commit();
    return CourseLearningActionResult(
      success: true,
      message: '${lesson.title} opened.',
    );
  }

  Future<CourseLearningActionResult> completeLesson(
    String courseId,
    String lessonId,
  ) async {
    final course = courseById(courseId);
    final lesson = lessonById(courseId, lessonId);
    final enrollment = _enrollments[courseId];
    if (course == null || lesson == null || enrollment == null) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Lesson progress could not be saved.',
      );
    }
    if (!isLessonUnlocked(courseId, lessonId)) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Complete the previous lesson first.',
      );
    }
    if (enrollment.completedLessonIds.contains(lessonId)) {
      return const CourseLearningActionResult(
        success: true,
        message: 'This lesson is already complete.',
      );
    }
    final completed = {...enrollment.completedLessonIds, lessonId};
    _enrollments[courseId] = enrollment.copyWith(
      completedLessonIds: completed,
      lastOpenedAt: _nowProvider(),
      lastLessonId: lessonId,
    );
    _createHomework(course, lesson);
    await _commit();
    return CourseLearningActionResult(
      success: true,
      message: 'Lesson complete • Homework unlocked.',
    );
  }

  Future<CourseLearningActionResult> toggleExercise(
    String courseId,
    String lessonId,
  ) async {
    final enrollment = _enrollments[courseId];
    if (enrollment == null || !isLessonUnlocked(courseId, lessonId)) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Open the lesson before completing its exercise.',
      );
    }
    final completed = {...enrollment.completedExerciseIds};
    final nowCompleted = completed.add(lessonId);
    if (!nowCompleted) completed.remove(lessonId);
    _enrollments[courseId] = enrollment.copyWith(
      completedExerciseIds: completed,
      lastOpenedAt: _nowProvider(),
      lastLessonId: lessonId,
    );
    await _commit();
    return CourseLearningActionResult(
      success: true,
      message: nowCompleted
          ? 'Exercise marked complete.'
          : 'Exercise reopened.',
    );
  }

  Future<void> toggleBookmark(String courseId, String lessonId) async {
    final enrollment = _enrollments[courseId];
    if (enrollment == null) return;
    final bookmarks = {...enrollment.bookmarkedLessonIds};
    if (!bookmarks.add(lessonId)) bookmarks.remove(lessonId);
    _enrollments[courseId] = enrollment.copyWith(
      bookmarkedLessonIds: bookmarks,
    );
    await _commit();
  }

  Future<CourseLearningActionResult> completeHomework(
    String homeworkId, {
    String studentNote = '',
  }) async {
    final index = _homework.indexWhere((item) => item.id == homeworkId);
    if (index < 0) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Homework was not found.',
      );
    }
    final item = _homework[index];
    if (item.status == LearningWorkStatus.completed) {
      return const CourseLearningActionResult(
        success: true,
        message: 'Homework is already complete.',
      );
    }
    final shouldReward = !item.rewardAwarded;
    _homework[index] = item.copyWith(
      status: LearningWorkStatus.completed,
      studentNote: studentNote.trim(),
      completedAt: _nowProvider(),
      rewardAwarded: true,
    );
    if (shouldReward) {
      await _artistScoreService.recordVerifiedActivity(
        type: ArtistScoreActivityType.homework,
        title: 'Course Homework • ${item.title}',
        verifiedBy: 'HS MUSIC Learning',
        note: studentNote.trim().isEmpty ? null : studentNote.trim(),
      );
    }
    await _commit();
    return const CourseLearningActionResult(
      success: true,
      message: 'Homework completed • Artist Score updated.',
    );
  }

  Future<CourseLearningActionResult> startTeacherAssignment(String id) async {
    final index = _teacherAssignments.indexWhere((item) => item.id == id);
    if (index < 0) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Teacher assignment was not found.',
      );
    }
    final item = _teacherAssignments[index];
    if (item.status == LearningWorkStatus.assigned) {
      _teacherAssignments[index] = item.copyWith(
        status: LearningWorkStatus.inProgress,
      );
      await _commit();
    }
    return const CourseLearningActionResult(
      success: true,
      message: 'Assignment moved to In progress.',
    );
  }

  Future<CourseLearningActionResult> submitTeacherAssignment(
    String id, {
    required String submissionNote,
  }) async {
    final index = _teacherAssignments.indexWhere((item) => item.id == id);
    if (index < 0) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Teacher assignment was not found.',
      );
    }
    final note = submissionNote.trim();
    if (note.length < 3) {
      return const CourseLearningActionResult(
        success: false,
        message: 'Add a short practice or submission note.',
      );
    }
    _teacherAssignments[index] = _teacherAssignments[index].copyWith(
      status: LearningWorkStatus.submitted,
      submissionNote: note,
      submittedAt: _nowProvider(),
    );
    await _commit();
    return const CourseLearningActionResult(
      success: true,
      message: 'Assignment submitted to your teacher.',
    );
  }

  Future<void> syncFromTeacherHub() async {
    final plans = _teacherHubService.lessonPlans;
    final activeSourceIds = plans.map((plan) => plan.id).toSet();
    var changed = false;

    for (final plan in plans) {
      final id = 'teacher_${plan.id}';
      final existingIndex = _teacherAssignments.indexWhere(
        (item) => item.id == id,
      );
      final batch = _teacherHubService.batches
          .where((item) => item.id == plan.batchId)
          .firstOrNull;
      final updated = TeacherCourseAssignment(
        id: id,
        sourceLessonPlanId: plan.id,
        title: plan.title,
        instructions: plan.focus.trim().isEmpty
            ? 'Complete the assigned lesson and record your practice notes.'
            : plan.focus.trim(),
        courseLabel: batch?.course ?? 'Music',
        batchName: batch?.name ?? _teacherHubService.batchName(plan.batchId),
        assignedBy: _teacherHubService.displayName,
        assignedAt: plan.createdAt,
        dueAt: plan.dueDate,
        durationMinutes: plan.durationMinutes,
        status: existingIndex < 0
            ? LearningWorkStatus.assigned
            : _teacherAssignments[existingIndex].status,
        submissionNote: existingIndex < 0
            ? null
            : _teacherAssignments[existingIndex].submissionNote,
        submittedAt: existingIndex < 0
            ? null
            : _teacherAssignments[existingIndex].submittedAt,
        teacherFeedback: existingIndex < 0
            ? null
            : _teacherAssignments[existingIndex].teacherFeedback,
        score: existingIndex < 0
            ? null
            : _teacherAssignments[existingIndex].score,
      );
      if (existingIndex < 0) {
        _teacherAssignments.add(updated);
        changed = true;
      } else if (jsonEncode(_teacherAssignments[existingIndex].toMap()) !=
          jsonEncode(updated.toMap())) {
        _teacherAssignments[existingIndex] = updated;
        changed = true;
      }
    }

    final before = _teacherAssignments.length;
    _teacherAssignments.removeWhere(
      (item) =>
          !activeSourceIds.contains(item.sourceLessonPlanId) &&
          item.status != LearningWorkStatus.submitted &&
          item.status != LearningWorkStatus.reviewed,
    );
    if (_teacherAssignments.length != before) changed = true;
    if (changed) await _commit();
  }

  Map<String, dynamic> exportForSync() => {
    'enrollments': _enrollments.values.map((item) => item.toMap()).toList(),
    'homework': _homework.map((item) => item.toMap()).toList(),
    'teacher_assignments': _teacherAssignments
        .map((item) => item.toMap())
        .toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    _applyMap(map);
    _repairData();
    _sortWork();
    _loaded = true;
    await _persist();
    notifyListeners();
  }

  void _applyMap(Map<String, dynamic> map) {
    _enrollments
      ..clear()
      ..addEntries(
        (map['enrollments'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) =>
                  CourseEnrollment.fromMap(Map<String, dynamic>.from(item)),
            )
            .where((item) => item.courseId.isNotEmpty)
            .map((item) => MapEntry(item.courseId, item)),
      );
    _homework
      ..clear()
      ..addAll(
        (map['homework'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) => StudentHomework.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _teacherAssignments
      ..clear()
      ..addAll(
        (map['teacher_assignments'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) => TeacherCourseAssignment.fromMap(
                Map<String, dynamic>.from(item),
              ),
            ),
      );
  }

  void _createHomework(HsMusicCourse course, HsCourseLesson lesson) {
    final id = 'homework_${course.id}_${lesson.id}';
    if (_homework.any((item) => item.id == id)) return;
    final now = _nowProvider();
    _homework.add(
      StudentHomework(
        id: id,
        courseId: course.id,
        lessonId: lesson.id,
        title: lesson.exerciseTitle,
        instructions:
            '${lesson.exerciseInstructions} Complete at least ${lesson.exerciseMinutes} focused minutes and write one improvement note.',
        assignedAt: now,
        dueAt: DateTime(
          now.year,
          now.month,
          now.day,
        ).add(const Duration(days: 7)),
        status: LearningWorkStatus.assigned,
        rewardAwarded: false,
      ),
    );
  }

  void _repairData() {
    final courseIds = _courses.map((course) => course.id).toSet();
    _enrollments.removeWhere((id, _) => !courseIds.contains(id));
    for (final entry in _enrollments.entries.toList()) {
      final course = courseById(entry.key)!;
      final lessonIds = course.lessons.map((lesson) => lesson.id).toSet();
      final enrollment = entry.value;
      _enrollments[entry.key] = enrollment.copyWith(
        completedLessonIds: enrollment.completedLessonIds
            .where(lessonIds.contains)
            .toSet(),
        completedExerciseIds: enrollment.completedExerciseIds
            .where(lessonIds.contains)
            .toSet(),
        bookmarkedLessonIds: enrollment.bookmarkedLessonIds
            .where(lessonIds.contains)
            .toSet(),
      );
    }
    _homework.removeWhere(
      (item) =>
          !courseIds.contains(item.courseId) ||
          lessonById(item.courseId, item.lessonId) == null,
    );
  }

  void _sortWork() {
    _homework.sort((first, second) {
      if (first.status != second.status) {
        if (first.status == LearningWorkStatus.completed) return 1;
        if (second.status == LearningWorkStatus.completed) return -1;
      }
      return first.dueAt.compareTo(second.dueAt);
    });
    _teacherAssignments.sort((first, second) {
      final firstDone =
          first.status == LearningWorkStatus.submitted ||
          first.status == LearningWorkStatus.reviewed ||
          first.status == LearningWorkStatus.completed;
      final secondDone =
          second.status == LearningWorkStatus.submitted ||
          second.status == LearningWorkStatus.reviewed ||
          second.status == LearningWorkStatus.completed;
      if (firstDone != secondDone) return firstDone ? 1 : -1;
      return first.dueAt.compareTo(second.dueAt);
    });
  }

  Future<void> _commit() async {
    _sortWork();
    _dataRevision++;
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
  }

  static List<HsMusicCourse> _buildCourseCatalog() => [
    _course(
      id: 'singing_foundation',
      title: 'Singing Foundation',
      subtitle: 'Build sur, breath, rhythm and song confidence',
      description:
          'A complete beginner pathway from understanding sound to singing a confident first performance.',
      category: HsCourseCategory.singing,
      level: 'Beginner',
      instructor: 'Deepanjali Mishra',
      weeks: 8,
      modules: const {
        'Voice & Sound': [
          'Understanding Music & Sound',
          'Singer’s Posture & Breath',
        ],
        'Sur Foundation': ['Finding Your Sa', 'Sargam & First Alankar'],
        'Rhythm & Song': ['Laya and Taal Basics', 'Build Your First Song'],
        'Performance Basics': [
          'Professional Mic Fundamentals',
          'Foundation Performance Check',
        ],
      },
    ),
    _course(
      id: 'advanced_singing',
      title: 'Advanced Singing',
      subtitle: 'Range, ornamentation, raag and stage control',
      description:
          'Develop an agile, expressive and dependable voice for advanced repertoire and live performance.',
      category: HsCourseCategory.singing,
      level: 'Advanced',
      instructor: 'Harshit Srivastava & Kirti Gupta',
      weeks: 12,
      modules: const {
        'Advanced Coordination': [
          'Breath–Tone Coordination',
          'Extending Vocal Range Safely',
        ],
        'Indian Vocal Technique': ['Raag Development', 'Meend, Murki & Gamak'],
        'Artistry': [
          'Expression and Dynamic Control',
          'Advanced Song Interpretation',
        ],
        'Professional Performance': [
          'Stage Stamina & Mic Control',
          'Advanced Vocal Capstone',
        ],
      },
    ),
    _course(
      id: 'playback_singing',
      title: 'Playback Singing',
      subtitle: 'Studio voice, expression and polished recording takes',
      description:
          'Learn microphone technique, vocal acting, phrasing and repeatable studio performance.',
      category: HsCourseCategory.singing,
      level: 'Professional',
      instructor: 'Harshit Srivastava',
      weeks: 10,
      modules: const {
        'Studio Foundation': [
          'Microphone Distance & Tone',
          'Headphone Singing Control',
        ],
        'Voice Expression': [
          'HS MUSIC Six Voice Expressions',
          'Lyrics, Diction & Phrasing',
        ],
        'Recording Craft': [
          'Pitch-Perfect Recording Takes',
          'Layering and Harmony Basics',
        ],
        'Playback Performance': [
          'Director-Ready Retakes',
          'Final Playback Recording',
        ],
      },
    ),
    _course(
      id: 'guitar_foundation',
      title: 'Guitar Foundation',
      subtitle: 'Tuning, chords, strumming and complete songs',
      description:
          'Start correctly with instrument care, clean chords, rhythm control and practical song playing.',
      category: HsCourseCategory.guitar,
      level: 'Beginner',
      instructor: 'Shivangi Singh / Himanshu Gupta',
      weeks: 8,
      modules: const {
        'Meet the Guitar': [
          'Guitar Parts, Posture & Care',
          'Standard Tuning by Ear and App',
        ],
        'Chord Foundation': ['First Open Chords', 'Clean Chord Transitions'],
        'Rhythm Playing': [
          'Downstroke Rhythm Control',
          'Essential Strumming Patterns',
        ],
        'Song Performance': [
          'Play Your First Complete Song',
          'Guitar Foundation Check',
        ],
      },
    ),
    _course(
      id: 'advanced_guitar',
      title: 'Advanced Guitar',
      subtitle: 'Fretboard, fingerstyle, lead and stage tone',
      description:
          'Move beyond basic chords into confident rhythm, melodic lead playing and expressive arrangements.',
      category: HsCourseCategory.guitar,
      level: 'Advanced',
      instructor: 'Sumit Kumar',
      weeks: 12,
      modules: const {
        'Fretboard Control': [
          'Fretboard Note Mapping',
          'Major & Minor Scale Shapes',
        ],
        'Advanced Harmony': [
          'Barre Chords Without Tension',
          'Chord Extensions & Voicings',
        ],
        'Performance Styles': [
          'Fingerstyle Independence',
          'Lead Guitar Phrasing',
        ],
        'Professional Guitar': [
          'Electric Tone & Effects',
          'Advanced Guitar Capstone',
        ],
      },
    ),
    _course(
      id: 'piano_foundation',
      title: 'Piano & Keyboard Foundation',
      subtitle: 'Keys, fingering, scales, chords and melody',
      description:
          'A clear keyboard pathway for piano, keyboard and Casio learners with practical songs.',
      category: HsCourseCategory.piano,
      level: 'Beginner',
      instructor: 'Aryaman Singh',
      weeks: 8,
      modules: const {
        'Keyboard Basics': [
          'Keyboard Map & Note Names',
          'Posture and Finger Numbers',
        ],
        'Technique': ['C Major Scale Technique', 'Hands-Together Coordination'],
        'Harmony': ['First Major & Minor Chords', 'Useful Chord Progressions'],
        'Music Making': [
          'Melody with Chord Support',
          'Piano Foundation Performance',
        ],
      },
    ),
    _course(
      id: 'advanced_piano',
      title: 'Advanced Piano',
      subtitle: 'Harmony, accompaniment and expressive arrangement',
      description:
          'Develop advanced keyboard technique, richer harmony and polished solo or accompaniment performance.',
      category: HsCourseCategory.piano,
      level: 'Advanced',
      instructor: 'Aryaman Singh',
      weeks: 12,
      modules: const {
        'Advanced Technique': [
          'Scale Fluency Across Keys',
          'Arpeggios & Finger Independence',
        ],
        'Harmony': [
          'Chord Inversions & Voice Leading',
          'Seventh Chords & Extensions',
        ],
        'Accompaniment': [
          'Rhythmic Accompaniment Styles',
          'Supporting a Singer',
        ],
        'Arrangement': [
          'Build a Complete Piano Arrangement',
          'Advanced Piano Performance',
        ],
      },
    ),
    _course(
      id: 'folk_dance_foundation',
      title: 'Folk Dance Foundation',
      subtitle: 'Rhythm, energy, formations and cultural expression',
      description:
          'Build strong movement fundamentals and joyful folk performance with clean group coordination.',
      category: HsCourseCategory.dance,
      level: 'Beginner',
      instructor: 'Saumya Chandra',
      weeks: 8,
      modules: const {
        'Movement Foundation': [
          'Dance Posture & Safe Warm-up',
          'Rhythm Counts and Footwork',
        ],
        'Folk Vocabulary': ['Core Folk Steps', 'Hand Movement & Expression'],
        'Group Performance': [
          'Formations and Synchronisation',
          'Energy and Stage Projection',
        ],
        'Choreography': [
          'Learn a Complete Folk Routine',
          'Folk Performance Check',
        ],
      },
    ),
    _course(
      id: 'bollywood_dance',
      title: 'Bollywood Dance',
      subtitle: 'Groove, expression and camera-ready choreography',
      description:
          'Learn musical Bollywood movement with confident expressions, clean choreography and stage presence.',
      category: HsCourseCategory.dance,
      level: 'All Levels',
      instructor: 'Saumya Chandra',
      weeks: 8,
      modules: const {
        'Bollywood Basics': [
          'Groove, Bounce & Body Lines',
          'Bollywood Hand Vocabulary',
        ],
        'Expression': [
          'Facial Expression & Storytelling',
          'Musical Accents and Dynamics',
        ],
        'Choreography': [
          'Learn Choreography in Sections',
          'Transitions and Clean Finishes',
        ],
        'Performance': [
          'Camera & Stage Confidence',
          'Final Bollywood Performance',
        ],
      },
    ),
  ];

  static HsMusicCourse _course({
    required String id,
    required String title,
    required String subtitle,
    required String description,
    required HsCourseCategory category,
    required String level,
    required String instructor,
    required int weeks,
    required Map<String, List<String>> modules,
  }) {
    var lessonIndex = 0;
    final builtModules = <HsCourseModule>[];
    var moduleIndex = 0;
    for (final entry in modules.entries) {
      final lessons = <HsCourseLesson>[];
      for (final lessonTitle in entry.value) {
        final currentIndex = lessonIndex++;
        lessons.add(
          HsCourseLesson(
            id: '${id}_lesson_${currentIndex + 1}',
            title: lessonTitle,
            summary:
                'Learn $lessonTitle through a clear explanation, guided demonstration and measurable HS MUSIC practice check.',
            durationMinutes: currentIndex == 7 ? 30 : 18 + currentIndex % 3 * 4,
            format: _formatFor(currentIndex),
            objectives: [
              'Understand the core idea behind $lessonTitle.',
              'Apply the technique with correct musical or movement control.',
              'Complete the guided check before moving forward.',
            ],
            exerciseTitle: '$lessonTitle Practice',
            exerciseInstructions: _exerciseInstruction(category, lessonTitle),
            exerciseMinutes: currentIndex == 7 ? 20 : 10 + currentIndex % 3 * 5,
          ),
        );
      }
      builtModules.add(
        HsCourseModule(
          id: '${id}_module_${++moduleIndex}',
          title: entry.key,
          description: 'Master ${entry.key.toLowerCase()} step by step.',
          lessons: lessons,
        ),
      );
    }
    return HsMusicCourse(
      id: id,
      title: title,
      subtitle: subtitle,
      description: description,
      category: category,
      level: level,
      instructorName: instructor,
      estimatedWeeks: weeks,
      modules: builtModules,
    );
  }

  static HsLessonFormat _formatFor(int index) => switch (index) {
    0 || 4 => HsLessonFormat.concept,
    1 || 2 => HsLessonFormat.guidedPractice,
    3 || 5 => HsLessonFormat.studio,
    6 => HsLessonFormat.performance,
    _ => HsLessonFormat.quiz,
  };

  static String _exerciseInstruction(
    HsCourseCategory category,
    String title,
  ) => switch (category) {
    HsCourseCategory.singing =>
      'Use a comfortable scale and tanpura. Practise $title slowly, record three clean repetitions and stop if the throat feels tight.',
    HsCourseCategory.guitar =>
      'Set a slow metronome. Practise $title with relaxed hands, clean every note or chord, then increase tempo only after three accurate rounds.',
    HsCourseCategory.piano =>
      'Practise $title hands separately first. Keep curved fingers, even timing and a relaxed wrist before combining both hands.',
    HsCourseCategory.dance =>
      'Warm up safely, practise $title in eight-count sections, then record one full-energy take with clean posture and expression.',
  };
}
