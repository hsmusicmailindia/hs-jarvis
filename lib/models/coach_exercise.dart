import 'coach_goal.dart';

class CoachExercise {
  final String title;
  final String description;
  final int duration;
  final CoachGoal goal;
  final int difficulty;
  final bool requiresMic;

  const CoachExercise({
    required this.title,
    required this.description,
    required this.duration,
    required this.goal,
    required this.difficulty,
    this.requiresMic = false,
  });
}