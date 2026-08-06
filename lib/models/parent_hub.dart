enum ParentRelation { mother, father, guardian, other }

extension ParentRelationData on ParentRelation {
  String get label => switch (this) {
    ParentRelation.mother => 'Mother',
    ParentRelation.father => 'Father',
    ParentRelation.guardian => 'Guardian',
    ParentRelation.other => 'Family Member',
  };
}

class ParentHubProfile {
  const ParentHubProfile({
    required this.parentName,
    required this.relation,
    required this.createdAt,
  });

  final String parentName;
  final ParentRelation relation;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'parent_name': parentName,
    'relation': relation.name,
    'created_at': createdAt.toIso8601String(),
  };

  factory ParentHubProfile.fromMap(Map<String, dynamic> map) {
    final rawRelation = map['relation'] as String? ?? '';
    return ParentHubProfile(
      parentName: (map['parent_name'] as String? ?? 'Parent').trim(),
      relation: ParentRelation.values.firstWhere(
        (item) => item.name == rawRelation,
        orElse: () => ParentRelation.guardian,
      ),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class ParentSupportGoal {
  const ParentSupportGoal({
    required this.id,
    required this.title,
    required this.dueDate,
    required this.completed,
    required this.createdAt,
    this.completedAt,
  });

  final String id;
  final String title;
  final DateTime dueDate;
  final bool completed;
  final DateTime createdAt;
  final DateTime? completedAt;

  ParentSupportGoal copyWith({
    bool? completed,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return ParentSupportGoal(
      id: id,
      title: title,
      dueDate: dueDate,
      completed: completed ?? this.completed,
      createdAt: createdAt,
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'due_date': dueDate.toIso8601String(),
    'completed': completed,
    'created_at': createdAt.toIso8601String(),
    'completed_at': completedAt?.toIso8601String(),
  };

  factory ParentSupportGoal.fromMap(Map<String, dynamic> map) {
    final completed = map['completed'] as bool? ?? false;
    final completedAt = DateTime.tryParse(map['completed_at'] as String? ?? '');
    return ParentSupportGoal(
      id: map['id'] as String? ?? 'goal',
      title: (map['title'] as String? ?? 'Practice goal').trim(),
      dueDate:
          DateTime.tryParse(map['due_date'] as String? ?? '') ??
          DateTime.now().add(const Duration(days: 7)),
      completed: completed,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      completedAt: completed ? completedAt : null,
    );
  }
}

class ParentWeeklyCheckIn {
  const ParentWeeklyCheckIn({
    required this.id,
    required this.weekKey,
    required this.parentName,
    required this.relation,
    required this.effortRating,
    required this.confidenceRating,
    required this.consistencyRating,
    required this.note,
    required this.submittedAt,
    required this.pointsAwarded,
  });

  final String id;
  final String weekKey;
  final String parentName;
  final ParentRelation relation;
  final int effortRating;
  final int confidenceRating;
  final int consistencyRating;
  final String note;
  final DateTime submittedAt;
  final int pointsAwarded;

  double get averageRating =>
      (effortRating + confidenceRating + consistencyRating) / 3;

  Map<String, dynamic> toMap() => {
    'id': id,
    'week_key': weekKey,
    'parent_name': parentName,
    'relation': relation.name,
    'effort_rating': effortRating,
    'confidence_rating': confidenceRating,
    'consistency_rating': consistencyRating,
    'note': note,
    'submitted_at': submittedAt.toIso8601String(),
    'points_awarded': pointsAwarded,
  };

  factory ParentWeeklyCheckIn.fromMap(Map<String, dynamic> map) {
    final rawRelation = map['relation'] as String? ?? '';
    return ParentWeeklyCheckIn(
      id: map['id'] as String? ?? 'check_in',
      weekKey: map['week_key'] as String? ?? '',
      parentName: (map['parent_name'] as String? ?? 'Parent').trim(),
      relation: ParentRelation.values.firstWhere(
        (item) => item.name == rawRelation,
        orElse: () => ParentRelation.guardian,
      ),
      effortRating: _rating(map['effort_rating']),
      confidenceRating: _rating(map['confidence_rating']),
      consistencyRating: _rating(map['consistency_rating']),
      note: (map['note'] as String? ?? '').trim(),
      submittedAt:
          DateTime.tryParse(map['submitted_at'] as String? ?? '') ??
          DateTime.now(),
      pointsAwarded: ((map['points_awarded'] as num?)?.toInt() ?? 0)
          .clamp(0, 10)
          .toInt(),
    );
  }

  static int _rating(dynamic value) =>
      ((value as num?)?.toInt() ?? 1).clamp(1, 5).toInt();
}

class ParentHubActionResult {
  const ParentHubActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
