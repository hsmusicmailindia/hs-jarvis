enum TeacherReviewStatus { pending, reviewed }

extension TeacherReviewStatusData on TeacherReviewStatus {
  String get label => switch (this) {
    TeacherReviewStatus.pending => 'Awaiting review',
    TeacherReviewStatus.reviewed => 'Teacher reviewed',
  };
}

class TeacherReviewSubmission {
  const TeacherReviewSubmission({
    required this.id,
    required this.sessionId,
    required this.studentName,
    required this.course,
    required this.branch,
    required this.sessionTitle,
    required this.moduleName,
    required this.submittedAt,
    required this.coachScore,
    required this.practiceSeconds,
    required this.studentNote,
    required this.status,
    this.surRating = 0,
    this.timingRating = 0,
    this.expressionRating = 0,
    this.consistencyRating = 0,
    this.teacherFeedback = '',
    this.nextFocus = '',
    this.reviewedAt,
  });

  final String id;
  final String sessionId;
  final String studentName;
  final String course;
  final String branch;
  final String sessionTitle;
  final String moduleName;
  final DateTime submittedAt;
  final int coachScore;
  final int practiceSeconds;
  final String studentNote;
  final TeacherReviewStatus status;
  final int surRating;
  final int timingRating;
  final int expressionRating;
  final int consistencyRating;
  final String teacherFeedback;
  final String nextFocus;
  final DateTime? reviewedAt;

  bool get isReviewed => status == TeacherReviewStatus.reviewed;

  double get teacherAverage {
    if (!isReviewed) return 0;
    return (surRating + timingRating + expressionRating + consistencyRating) /
        4;
  }

  String get formattedDuration {
    final minutes = practiceSeconds ~/ 60;
    final seconds = practiceSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  TeacherReviewSubmission reviewed({
    required int surRating,
    required int timingRating,
    required int expressionRating,
    required int consistencyRating,
    required String teacherFeedback,
    required String nextFocus,
    required DateTime reviewedAt,
  }) {
    return TeacherReviewSubmission(
      id: id,
      sessionId: sessionId,
      studentName: studentName,
      course: course,
      branch: branch,
      sessionTitle: sessionTitle,
      moduleName: moduleName,
      submittedAt: submittedAt,
      coachScore: coachScore,
      practiceSeconds: practiceSeconds,
      studentNote: studentNote,
      status: TeacherReviewStatus.reviewed,
      surRating: surRating,
      timingRating: timingRating,
      expressionRating: expressionRating,
      consistencyRating: consistencyRating,
      teacherFeedback: teacherFeedback,
      nextFocus: nextFocus,
      reviewedAt: reviewedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'session_id': sessionId,
    'student_name': studentName,
    'course': course,
    'branch': branch,
    'session_title': sessionTitle,
    'module_name': moduleName,
    'submitted_at': submittedAt.toIso8601String(),
    'coach_score': coachScore,
    'practice_seconds': practiceSeconds,
    'student_note': studentNote,
    'status': status.name,
    'sur_rating': surRating,
    'timing_rating': timingRating,
    'expression_rating': expressionRating,
    'consistency_rating': consistencyRating,
    'teacher_feedback': teacherFeedback,
    'next_focus': nextFocus,
    'reviewed_at': reviewedAt?.toIso8601String(),
  };

  factory TeacherReviewSubmission.fromMap(Map<String, dynamic> map) {
    final rawStatus = map['status'] as String? ?? '';
    final status = TeacherReviewStatus.values.firstWhere(
      (item) => item.name == rawStatus,
      orElse: () => TeacherReviewStatus.pending,
    );
    final reviewedAt = DateTime.tryParse(map['reviewed_at'] as String? ?? '');
    final repairedStatus =
        status == TeacherReviewStatus.reviewed && reviewedAt != null
        ? status
        : TeacherReviewStatus.pending;
    return TeacherReviewSubmission(
      id: map['id'] as String? ?? 'review',
      sessionId: map['session_id'] as String? ?? '',
      studentName: (map['student_name'] as String? ?? 'HS MUSIC Student')
          .trim(),
      course: (map['course'] as String? ?? 'Singing').trim(),
      branch: (map['branch'] as String? ?? 'Preetam Nagar').trim(),
      sessionTitle: (map['session_title'] as String? ?? 'Practice Session')
          .trim(),
      moduleName: (map['module_name'] as String? ?? 'HS MUSIC AI').trim(),
      submittedAt:
          DateTime.tryParse(map['submitted_at'] as String? ?? '') ??
          DateTime.now(),
      coachScore: ((map['coach_score'] as num?)?.toInt() ?? 0)
          .clamp(0, 100)
          .toInt(),
      practiceSeconds: ((map['practice_seconds'] as num?)?.toInt() ?? 0)
          .clamp(0, 86400)
          .toInt(),
      studentNote: (map['student_note'] as String? ?? '').trim(),
      status: repairedStatus,
      surRating: _rating(map['sur_rating']),
      timingRating: _rating(map['timing_rating']),
      expressionRating: _rating(map['expression_rating']),
      consistencyRating: _rating(map['consistency_rating']),
      teacherFeedback: (map['teacher_feedback'] as String? ?? '').trim(),
      nextFocus: (map['next_focus'] as String? ?? '').trim(),
      reviewedAt: repairedStatus == TeacherReviewStatus.reviewed
          ? reviewedAt
          : null,
    );
  }

  static int _rating(dynamic value) =>
      ((value as num?)?.toInt() ?? 0).clamp(0, 5).toInt();
}

class TeacherReviewActionResult {
  const TeacherReviewActionResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}
