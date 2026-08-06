enum HsCourseCategory { singing, guitar, piano, dance }

extension HsCourseCategoryData on HsCourseCategory {
  String get label => switch (this) {
    HsCourseCategory.singing => 'Singing',
    HsCourseCategory.guitar => 'Guitar',
    HsCourseCategory.piano => 'Piano & Keyboard',
    HsCourseCategory.dance => 'Dance',
  };

  String get iconName => switch (this) {
    HsCourseCategory.singing => 'singing',
    HsCourseCategory.guitar => 'guitar',
    HsCourseCategory.piano => 'piano',
    HsCourseCategory.dance => 'dance',
  };
}

enum HsLessonFormat { concept, guidedPractice, studio, performance, quiz }

extension HsLessonFormatData on HsLessonFormat {
  String get label => switch (this) {
    HsLessonFormat.concept => 'CONCEPT',
    HsLessonFormat.guidedPractice => 'GUIDED PRACTICE',
    HsLessonFormat.studio => 'STUDIO',
    HsLessonFormat.performance => 'PERFORMANCE',
    HsLessonFormat.quiz => 'KNOWLEDGE CHECK',
  };
}

enum LearningWorkStatus {
  assigned,
  inProgress,
  submitted,
  reviewed,
  needsRevision,
  completed,
}

extension LearningWorkStatusData on LearningWorkStatus {
  String get label => switch (this) {
    LearningWorkStatus.assigned => 'Assigned',
    LearningWorkStatus.inProgress => 'In progress',
    LearningWorkStatus.submitted => 'Submitted',
    LearningWorkStatus.reviewed => 'Reviewed',
    LearningWorkStatus.needsRevision => 'Needs revision',
    LearningWorkStatus.completed => 'Completed',
  };
}

class HsCourseLesson {
  const HsCourseLesson({
    required this.id,
    required this.title,
    required this.summary,
    required this.durationMinutes,
    required this.format,
    required this.objectives,
    required this.exerciseTitle,
    required this.exerciseInstructions,
    required this.exerciseMinutes,
  });

  final String id;
  final String title;
  final String summary;
  final int durationMinutes;
  final HsLessonFormat format;
  final List<String> objectives;
  final String exerciseTitle;
  final String exerciseInstructions;
  final int exerciseMinutes;
}

class HsCourseModule {
  const HsCourseModule({
    required this.id,
    required this.title,
    required this.description,
    required this.lessons,
  });

  final String id;
  final String title;
  final String description;
  final List<HsCourseLesson> lessons;
}

class HsMusicCourse {
  const HsMusicCourse({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.category,
    required this.level,
    required this.instructorName,
    required this.estimatedWeeks,
    required this.modules,
  });

  final String id;
  final String title;
  final String subtitle;
  final String description;
  final HsCourseCategory category;
  final String level;
  final String instructorName;
  final int estimatedWeeks;
  final List<HsCourseModule> modules;

  List<HsCourseLesson> get lessons => [
    for (final module in modules) ...module.lessons,
  ];

  int get totalLessons => lessons.length;
  int get totalMinutes => lessons.fold(
    0,
    (total, lesson) => total + lesson.durationMinutes + lesson.exerciseMinutes,
  );
}

class CourseEnrollment {
  CourseEnrollment({
    required this.courseId,
    required this.enrolledAt,
    required this.lastOpenedAt,
    required Set<String> completedLessonIds,
    required Set<String> completedExerciseIds,
    required Set<String> bookmarkedLessonIds,
    this.lastLessonId,
  }) : completedLessonIds = Set.unmodifiable(completedLessonIds),
       completedExerciseIds = Set.unmodifiable(completedExerciseIds),
       bookmarkedLessonIds = Set.unmodifiable(bookmarkedLessonIds);

  final String courseId;
  final DateTime enrolledAt;
  final DateTime lastOpenedAt;
  final Set<String> completedLessonIds;
  final Set<String> completedExerciseIds;
  final Set<String> bookmarkedLessonIds;
  final String? lastLessonId;

  CourseEnrollment copyWith({
    DateTime? lastOpenedAt,
    Set<String>? completedLessonIds,
    Set<String>? completedExerciseIds,
    Set<String>? bookmarkedLessonIds,
    String? lastLessonId,
  }) {
    return CourseEnrollment(
      courseId: courseId,
      enrolledAt: enrolledAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
      completedExerciseIds: completedExerciseIds ?? this.completedExerciseIds,
      bookmarkedLessonIds: bookmarkedLessonIds ?? this.bookmarkedLessonIds,
      lastLessonId: lastLessonId ?? this.lastLessonId,
    );
  }

  Map<String, dynamic> toMap() => {
    'course_id': courseId,
    'enrolled_at': enrolledAt.toIso8601String(),
    'last_opened_at': lastOpenedAt.toIso8601String(),
    'completed_lesson_ids': completedLessonIds.toList()..sort(),
    'completed_exercise_ids': completedExerciseIds.toList()..sort(),
    'bookmarked_lesson_ids': bookmarkedLessonIds.toList()..sort(),
    'last_lesson_id': lastLessonId,
  };

  factory CourseEnrollment.fromMap(Map<String, dynamic> map) {
    return CourseEnrollment(
      courseId: map['course_id'] as String? ?? '',
      enrolledAt:
          DateTime.tryParse(map['enrolled_at'] as String? ?? '') ??
          DateTime.now(),
      lastOpenedAt:
          DateTime.tryParse(map['last_opened_at'] as String? ?? '') ??
          DateTime.now(),
      completedLessonIds:
          (map['completed_lesson_ids'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toSet(),
      completedExerciseIds:
          (map['completed_exercise_ids'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toSet(),
      bookmarkedLessonIds:
          (map['bookmarked_lesson_ids'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toSet(),
      lastLessonId: map['last_lesson_id'] as String?,
    );
  }
}

class StudentHomework {
  const StudentHomework({
    required this.id,
    required this.courseId,
    required this.lessonId,
    required this.title,
    required this.instructions,
    required this.assignedAt,
    required this.dueAt,
    required this.status,
    required this.rewardAwarded,
    this.studentNote,
    this.completedAt,
  });

  final String id;
  final String courseId;
  final String lessonId;
  final String title;
  final String instructions;
  final DateTime assignedAt;
  final DateTime dueAt;
  final LearningWorkStatus status;
  final bool rewardAwarded;
  final String? studentNote;
  final DateTime? completedAt;

  StudentHomework copyWith({
    LearningWorkStatus? status,
    bool? rewardAwarded,
    String? studentNote,
    DateTime? completedAt,
  }) {
    return StudentHomework(
      id: id,
      courseId: courseId,
      lessonId: lessonId,
      title: title,
      instructions: instructions,
      assignedAt: assignedAt,
      dueAt: dueAt,
      status: status ?? this.status,
      rewardAwarded: rewardAwarded ?? this.rewardAwarded,
      studentNote: studentNote ?? this.studentNote,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'course_id': courseId,
    'lesson_id': lessonId,
    'title': title,
    'instructions': instructions,
    'assigned_at': assignedAt.toIso8601String(),
    'due_at': dueAt.toIso8601String(),
    'status': status.name,
    'reward_awarded': rewardAwarded,
    'student_note': studentNote,
    'completed_at': completedAt?.toIso8601String(),
  };

  factory StudentHomework.fromMap(Map<String, dynamic> map) {
    final statusName = map['status'] as String? ?? '';
    final status = LearningWorkStatus.values.firstWhere(
      (item) => item.name == statusName,
      orElse: () => LearningWorkStatus.assigned,
    );
    return StudentHomework(
      id: map['id'] as String? ?? '',
      courseId: map['course_id'] as String? ?? '',
      lessonId: map['lesson_id'] as String? ?? '',
      title: map['title'] as String? ?? 'Practice Homework',
      instructions: map['instructions'] as String? ?? '',
      assignedAt:
          DateTime.tryParse(map['assigned_at'] as String? ?? '') ??
          DateTime.now(),
      dueAt:
          DateTime.tryParse(map['due_at'] as String? ?? '') ?? DateTime.now(),
      status: status,
      rewardAwarded: map['reward_awarded'] as bool? ?? false,
      studentNote: map['student_note'] as String?,
      completedAt: DateTime.tryParse(map['completed_at'] as String? ?? ''),
    );
  }
}

class TeacherCourseAssignment {
  const TeacherCourseAssignment({
    required this.id,
    required this.sourceLessonPlanId,
    required this.title,
    required this.instructions,
    required this.courseLabel,
    required this.batchName,
    required this.assignedBy,
    required this.assignedAt,
    required this.dueAt,
    required this.durationMinutes,
    required this.status,
    this.submissionNote,
    this.submittedAt,
    this.teacherFeedback,
    this.score,
  });

  final String id;
  final String sourceLessonPlanId;
  final String title;
  final String instructions;
  final String courseLabel;
  final String batchName;
  final String assignedBy;
  final DateTime assignedAt;
  final DateTime dueAt;
  final int durationMinutes;
  final LearningWorkStatus status;
  final String? submissionNote;
  final DateTime? submittedAt;
  final String? teacherFeedback;
  final int? score;

  bool get isOverdue =>
      status != LearningWorkStatus.submitted &&
      status != LearningWorkStatus.reviewed &&
      status != LearningWorkStatus.completed &&
      dueAt.isBefore(DateTime.now());

  TeacherCourseAssignment copyWith({
    String? title,
    String? instructions,
    String? courseLabel,
    String? batchName,
    String? assignedBy,
    DateTime? dueAt,
    int? durationMinutes,
    LearningWorkStatus? status,
    String? submissionNote,
    DateTime? submittedAt,
    String? teacherFeedback,
    int? score,
  }) {
    return TeacherCourseAssignment(
      id: id,
      sourceLessonPlanId: sourceLessonPlanId,
      title: title ?? this.title,
      instructions: instructions ?? this.instructions,
      courseLabel: courseLabel ?? this.courseLabel,
      batchName: batchName ?? this.batchName,
      assignedBy: assignedBy ?? this.assignedBy,
      assignedAt: assignedAt,
      dueAt: dueAt ?? this.dueAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
      submissionNote: submissionNote ?? this.submissionNote,
      submittedAt: submittedAt ?? this.submittedAt,
      teacherFeedback: teacherFeedback ?? this.teacherFeedback,
      score: score ?? this.score,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'source_lesson_plan_id': sourceLessonPlanId,
    'title': title,
    'instructions': instructions,
    'course_label': courseLabel,
    'batch_name': batchName,
    'assigned_by': assignedBy,
    'assigned_at': assignedAt.toIso8601String(),
    'due_at': dueAt.toIso8601String(),
    'duration_minutes': durationMinutes,
    'status': status.name,
    'submission_note': submissionNote,
    'submitted_at': submittedAt?.toIso8601String(),
    'teacher_feedback': teacherFeedback,
    'score': score,
  };

  factory TeacherCourseAssignment.fromMap(Map<String, dynamic> map) {
    final statusName = map['status'] as String? ?? '';
    final status = LearningWorkStatus.values.firstWhere(
      (item) => item.name == statusName,
      orElse: () => LearningWorkStatus.assigned,
    );
    return TeacherCourseAssignment(
      id: map['id'] as String? ?? '',
      sourceLessonPlanId: map['source_lesson_plan_id'] as String? ?? '',
      title: map['title'] as String? ?? 'Teacher Assignment',
      instructions: map['instructions'] as String? ?? '',
      courseLabel: map['course_label'] as String? ?? 'Music',
      batchName: map['batch_name'] as String? ?? 'HS MUSIC Batch',
      assignedBy: map['assigned_by'] as String? ?? 'HS MUSIC Faculty',
      assignedAt:
          DateTime.tryParse(map['assigned_at'] as String? ?? '') ??
          DateTime.now(),
      dueAt:
          DateTime.tryParse(map['due_at'] as String? ?? '') ?? DateTime.now(),
      durationMinutes: (map['duration_minutes'] as num?)?.toInt() ?? 30,
      status: status,
      submissionNote: map['submission_note'] as String?,
      submittedAt: DateTime.tryParse(map['submitted_at'] as String? ?? ''),
      teacherFeedback: map['teacher_feedback'] as String?,
      score: (map['score'] as num?)?.toInt(),
    );
  }
}

class CourseLearningActionResult {
  const CourseLearningActionResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}
