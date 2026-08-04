import '../models/coach_exercise.dart';
import '../models/coach_goal.dart';

class AICoachService {
  static List<CoachExercise> getExercises(CoachGoal goal) {
    switch (goal) {
      case CoachGoal.improvePitch:
        return [
          const CoachExercise(
            title: "Sa Re Ga Pitch Matching",
            description: "Match every note accurately.",
            duration: 5,
            goal: CoachGoal.improvePitch,
            difficulty: 1,
            requiresMic: true,
          ),
          const CoachExercise(
            title: "Single Note Sustain",
            description: "Hold one note steadily.",
            duration: 5,
            goal: CoachGoal.improvePitch,
            difficulty: 2,
            requiresMic: true,
          ),
          const CoachExercise(
            title: "Ascending Scale",
            description: "Sing ascending scale with perfect pitch.",
            duration: 10,
            goal: CoachGoal.improvePitch,
            difficulty: 2,
            requiresMic: true,
          ),
        ];

      case CoachGoal.breathControl:
        return [
          const CoachExercise(
            title: "Deep Breathing",
            description: "Slow inhale and controlled exhale.",
            duration: 5,
            goal: CoachGoal.breathControl,
            difficulty: 1,
          ),
          const CoachExercise(
            title: "Long Note Sustain",
            description: "Hold 'Aa' for maximum duration.",
            duration: 10,
            goal: CoachGoal.breathControl,
            difficulty: 2,
            requiresMic: true,
          ),
        ];

      case CoachGoal.voiceStability:
        return [
          const CoachExercise(
            title: "Steady Note",
            description: "Maintain one stable note.",
            duration: 10,
            goal: CoachGoal.voiceStability,
            difficulty: 2,
            requiresMic: true,
          ),
        ];

      default:
        return [
          CoachExercise(
            title: goal.title,
            description: goal.description,
            duration: goal.recommendedMinutes,
            goal: goal,
            difficulty: 1,
          ),
        ];
    }
  }
}