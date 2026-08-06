class CoachExercise {
  const CoachExercise({
    required this.title,
    required this.instruction,
    required this.durationSeconds,
    required this.iconName,
    this.difficulty = 1,
    this.xpReward = 25,
    this.calories = 0,
    this.aiTip = '',
    this.requiresMic = false,
    this.isWarmup = false,
    this.isPerformance = false,
  });

  final String title;
  final String instruction;
  final int durationSeconds;
  final String iconName;

  final int difficulty;
  final int xpReward;
  final int calories;

  final String aiTip;

  final bool requiresMic;
  final bool isWarmup;
  final bool isPerformance;
}

class CoachDayPlan {
  const CoachDayPlan({
    required this.dayNumber,
    required this.title,
    required this.focus,
    required this.exercises,
  });

  final int dayNumber;
  final String title;
  final String focus;
  final List<CoachExercise> exercises;

  int get totalSeconds =>
      exercises.fold(
        0,
        (value, e) => value + e.durationSeconds,
      );

  int get totalXp =>
      exercises.fold(
        0,
        (value, e) => value + e.xpReward,
      );

  int get totalCalories =>
      exercises.fold(
        0,
        (value, e) => value + e.calories,
      );

  int get averageDifficulty {
    if (exercises.isEmpty) return 1;

    final total = exercises.fold(
      0,
      (value, e) => value + e.difficulty,
    );

    return (total / exercises.length).round();
  }

  int get warmupCount =>
      exercises.where((e) => e.isWarmup).length;

  int get performanceCount =>
      exercises.where((e) => e.isPerformance).length;
}

class CoachPlan {
  const CoachPlan({
    required this.level,
    required this.goal,
    required this.dailyMinutes,
    required this.summary,
    required this.days,
    this.generatedAt,
    this.version = 'HS AI Coach v1',
  });

  final String level;
  final String goal;
  final int dailyMinutes;
  final String summary;
  final List<CoachDayPlan> days;

  final DateTime? generatedAt;
  final String version;

  int get totalMinutes =>
      days.fold(
        0,
        (value, day) => value + (day.totalSeconds ~/ 60),
      );

  int get totalXp =>
      days.fold(
        0,
        (value, day) => value + day.totalXp,
      );

  int get totalCalories =>
      days.fold(
        0,
        (value, day) => value + day.totalCalories,
      );

  int get totalExercises =>
      days.fold(
        0,
        (value, day) => value + day.exercises.length,
      );

  double get averageDailyMinutes {
    if (days.isEmpty) return 0;

    return totalMinutes / days.length;
  }

  int get estimatedCoachScore {
    if (level == "Beginner") return 70;
    if (level == "Intermediate") return 82;
    return 92;
  }
}