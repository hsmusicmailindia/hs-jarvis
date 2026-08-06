const teacherCourseOptions = [
  'Singing',
  'Guitar',
  'Piano',
  'Dance',
  'Multiple Courses',
];

const teacherBranchOptions = ['Preetam Nagar', 'Kalindipuram', 'Online'];

const teacherWeekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class TeacherHubProfile {
  const TeacherHubProfile({
    this.teacherName = '',
    this.specialization = 'Singing',
    this.branch = 'Preetam Nagar',
    this.bio = '',
  });

  final String teacherName;
  final String specialization;
  final String branch;
  final String bio;

  TeacherHubProfile copyWith({
    String? teacherName,
    String? specialization,
    String? branch,
    String? bio,
  }) {
    return TeacherHubProfile(
      teacherName: teacherName ?? this.teacherName,
      specialization: specialization ?? this.specialization,
      branch: branch ?? this.branch,
      bio: bio ?? this.bio,
    );
  }

  Map<String, dynamic> toMap() => {
    'teacher_name': teacherName,
    'specialization': specialization,
    'branch': branch,
    'bio': bio,
  };

  factory TeacherHubProfile.fromMap(Map<String, dynamic> map) {
    final specialization = map['specialization'] as String? ?? 'Singing';
    final branch = map['branch'] as String? ?? 'Preetam Nagar';
    return TeacherHubProfile(
      teacherName: (map['teacher_name'] as String? ?? '').trim(),
      specialization: teacherCourseOptions.contains(specialization)
          ? specialization
          : 'Singing',
      branch: teacherBranchOptions.contains(branch) ? branch : 'Preetam Nagar',
      bio: (map['bio'] as String? ?? '').trim(),
    );
  }
}

class TeacherBatch {
  const TeacherBatch({
    required this.id,
    required this.name,
    required this.course,
    required this.branch,
    required this.weekdays,
    required this.startMinutes,
    required this.durationMinutes,
    required this.studentCount,
    required this.active,
  });

  final String id;
  final String name;
  final String course;
  final String branch;
  final List<int> weekdays;
  final int startMinutes;
  final int durationMinutes;
  final int studentCount;
  final bool active;

  String get timeLabel {
    final hour24 = startMinutes ~/ 60;
    final minute = startMinutes % 60;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }

  String get daysLabel => weekdays
      .where((day) => day >= 1 && day <= 7)
      .map((day) => teacherWeekdayLabels[day - 1])
      .join(', ');

  TeacherBatch copyWith({bool? active, int? studentCount}) {
    return TeacherBatch(
      id: id,
      name: name,
      course: course,
      branch: branch,
      weekdays: weekdays,
      startMinutes: startMinutes,
      durationMinutes: durationMinutes,
      studentCount: studentCount ?? this.studentCount,
      active: active ?? this.active,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'course': course,
    'branch': branch,
    'weekdays': weekdays,
    'start_minutes': startMinutes,
    'duration_minutes': durationMinutes,
    'student_count': studentCount,
    'active': active,
  };

  factory TeacherBatch.fromMap(Map<String, dynamic> map) {
    final course = map['course'] as String? ?? 'Singing';
    final branch = map['branch'] as String? ?? 'Preetam Nagar';
    final weekdays =
        (map['weekdays'] as List<dynamic>? ?? const [2, 4, 6])
            .whereType<num>()
            .map((day) => day.toInt())
            .where((day) => day >= 1 && day <= 7)
            .toSet()
            .toList()
          ..sort();
    return TeacherBatch(
      id: map['id'] as String? ?? 'batch',
      name: (map['name'] as String? ?? 'Music Batch').trim(),
      course: teacherCourseOptions.contains(course) ? course : 'Singing',
      branch: teacherBranchOptions.contains(branch) ? branch : 'Preetam Nagar',
      weekdays: weekdays.isEmpty ? const [2, 4, 6] : weekdays,
      startMinutes: ((map['start_minutes'] as num?)?.toInt() ?? 1020)
          .clamp(0, 1439)
          .toInt(),
      durationMinutes: ((map['duration_minutes'] as num?)?.toInt() ?? 60)
          .clamp(30, 180)
          .toInt(),
      studentCount: ((map['student_count'] as num?)?.toInt() ?? 0)
          .clamp(0, 100)
          .toInt(),
      active: map['active'] as bool? ?? true,
    );
  }
}

class TeacherLessonPlan {
  const TeacherLessonPlan({
    required this.id,
    required this.batchId,
    required this.title,
    required this.focus,
    required this.durationMinutes,
    required this.dueDate,
    required this.createdAt,
    required this.completed,
  });

  final String id;
  final String batchId;
  final String title;
  final String focus;
  final int durationMinutes;
  final DateTime dueDate;
  final DateTime createdAt;
  final bool completed;

  TeacherLessonPlan copyWith({bool? completed}) {
    return TeacherLessonPlan(
      id: id,
      batchId: batchId,
      title: title,
      focus: focus,
      durationMinutes: durationMinutes,
      dueDate: dueDate,
      createdAt: createdAt,
      completed: completed ?? this.completed,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'batch_id': batchId,
    'title': title,
    'focus': focus,
    'duration_minutes': durationMinutes,
    'due_date': dueDate.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'completed': completed,
  };

  factory TeacherLessonPlan.fromMap(Map<String, dynamic> map) {
    return TeacherLessonPlan(
      id: map['id'] as String? ?? 'lesson',
      batchId: map['batch_id'] as String? ?? '',
      title: (map['title'] as String? ?? 'Music Lesson').trim(),
      focus: (map['focus'] as String? ?? '').trim(),
      durationMinutes: ((map['duration_minutes'] as num?)?.toInt() ?? 60)
          .clamp(15, 180)
          .toInt(),
      dueDate:
          DateTime.tryParse(map['due_date'] as String? ?? '') ?? DateTime.now(),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      completed: map['completed'] as bool? ?? false,
    );
  }
}

class TeacherAttendanceRecord {
  const TeacherAttendanceRecord({
    required this.id,
    required this.batchId,
    required this.date,
    required this.presentCount,
    required this.totalCount,
  });

  final String id;
  final String batchId;
  final DateTime date;
  final int presentCount;
  final int totalCount;

  double get percentage => totalCount == 0
      ? 0
      : (presentCount / totalCount * 100).clamp(0.0, 100.0).toDouble();

  Map<String, dynamic> toMap() => {
    'id': id,
    'batch_id': batchId,
    'date': date.toIso8601String(),
    'present_count': presentCount,
    'total_count': totalCount,
  };

  factory TeacherAttendanceRecord.fromMap(Map<String, dynamic> map) {
    final total = ((map['total_count'] as num?)?.toInt() ?? 0)
        .clamp(0, 100)
        .toInt();
    return TeacherAttendanceRecord(
      id: map['id'] as String? ?? 'attendance',
      batchId: map['batch_id'] as String? ?? '',
      date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      presentCount: ((map['present_count'] as num?)?.toInt() ?? 0)
          .clamp(0, total)
          .toInt(),
      totalCount: total,
    );
  }
}

class TeacherHubActionResult {
  const TeacherHubActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
