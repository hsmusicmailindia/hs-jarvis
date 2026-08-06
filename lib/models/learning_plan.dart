enum LearningGoal {
  strongFoundation,
  improveTechnique,
  stagePerformance,
  recordingReady,
  dailyHobby,
}

extension LearningGoalData on LearningGoal {
  String get label {
    return switch (this) {
      LearningGoal.strongFoundation => 'Strong Foundation',
      LearningGoal.improveTechnique => 'Improve Technique',
      LearningGoal.stagePerformance => 'Stage Performance',
      LearningGoal.recordingReady => 'Recording Ready',
      LearningGoal.dailyHobby => 'Daily Music Habit',
    };
  }

  String get description {
    return switch (this) {
      LearningGoal.strongFoundation =>
        'Build reliable basics with a clear step-by-step routine.',
      LearningGoal.improveTechnique =>
        'Target accuracy, control and cleaner musical execution.',
      LearningGoal.stagePerformance =>
        'Develop confidence, expression and performance stamina.',
      LearningGoal.recordingReady =>
        'Prepare polished takes with consistency and musical detail.',
      LearningGoal.dailyHobby =>
        'Keep music enjoyable with a simple, sustainable routine.',
    };
  }
}

enum LearningLevel { beginner, intermediate, advanced }

extension LearningLevelData on LearningLevel {
  String get label {
    return switch (this) {
      LearningLevel.beginner => 'Beginner',
      LearningLevel.intermediate => 'Intermediate',
      LearningLevel.advanced => 'Advanced',
    };
  }
}

enum LearningPlanDestination { voiceCoach, studios, progress }

class LearningPlanSettings {
  LearningPlanSettings({
    required this.goal,
    required this.level,
    required List<int> preferredWeekdays,
    required this.dailyMinutes,
    required this.createdAt,
    required this.updatedAt,
  }) : preferredWeekdays = List.unmodifiable(preferredWeekdays);

  final LearningGoal goal;
  final LearningLevel level;
  final List<int> preferredWeekdays;
  final int dailyMinutes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() => {
    'goal': goal.name,
    'level': level.name,
    'preferred_weekdays': preferredWeekdays,
    'daily_minutes': dailyMinutes,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory LearningPlanSettings.fromMap(Map<String, dynamic> map) {
    LearningGoal goal = LearningGoal.strongFoundation;
    LearningLevel level = LearningLevel.beginner;
    for (final item in LearningGoal.values) {
      if (item.name == map['goal']) goal = item;
    }
    for (final item in LearningLevel.values) {
      if (item.name == map['level']) level = item;
    }

    final weekdays =
        (map['preferred_weekdays'] as List<dynamic>? ?? const [])
            .whereType<num>()
            .map((item) => item.toInt())
            .where((item) => item >= DateTime.monday && item <= DateTime.sunday)
            .toSet()
            .toList()
          ..sort();

    return LearningPlanSettings(
      goal: goal,
      level: level,
      preferredWeekdays: weekdays.isEmpty
          ? const [
              DateTime.monday,
              DateTime.tuesday,
              DateTime.wednesday,
              DateTime.thursday,
              DateTime.friday,
            ]
          : weekdays,
      dailyMinutes: ((map['daily_minutes'] as num?)?.toInt() ?? 20)
          .clamp(10, 60)
          .toInt(),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class LearningPlanTask {
  const LearningPlanTask({
    required this.id,
    required this.title,
    required this.description,
    required this.minutes,
    required this.modeLabel,
    required this.destination,
    required this.completed,
  });

  final String id;
  final String title;
  final String description;
  final int minutes;
  final String modeLabel;
  final LearningPlanDestination destination;
  final bool completed;
}

class LearningPlanDay {
  const LearningPlanDay({
    required this.date,
    required this.planned,
    required this.completed,
    required this.isToday,
  });

  final DateTime date;
  final bool planned;
  final bool completed;
  final bool isToday;
}
