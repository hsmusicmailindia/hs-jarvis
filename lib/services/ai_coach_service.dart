import '../models/coach_plan.dart';

class AiCoachService {
  const AiCoachService();

  CoachPlan buildPlan({
    required String level,
    required String goal,
    required int dailyMinutes,
  }) {
    final targetSeconds = dailyMinutes * 60;

    final templates = _templatesForGoal(goal);

    final days = List.generate(7, (index) {
      final day = index + 1;

      final exercises = _buildExercises(
        templates,
        index,
        targetSeconds,
        level,
      );

      return CoachDayPlan(
        dayNumber: day,
        title: day == 7
            ? "Weekly Performance Review"
            : "Training Day $day",
        focus: _focus(goal, day),
        exercises: exercises,
      );
    });

    return CoachPlan(
      level: level,
      goal: goal,
      dailyMinutes: dailyMinutes,
      summary: _summary(level, goal, dailyMinutes),
      days: days,
    );
  }

  List<CoachExercise> _buildExercises(
    List<_ExerciseTemplate> templates,
    int index,
    int targetSeconds,
    String level,
  ) {
    final multiplier = switch (level) {
      "Advanced" => 1.20,
      "Intermediate" => 1.0,
      _ => .85,
    };

    final warmup = (targetSeconds * .20 * multiplier).round();
    final skill = (targetSeconds * .35 * multiplier).round();
    final control = (targetSeconds * .25 * multiplier).round();
    final challenge = (targetSeconds * .20 * multiplier).round();

    return [
      templates[(index) % templates.length].toExercise(warmup),
      templates[(index + 1) % templates.length].toExercise(skill),
      templates[(index + 2) % templates.length].toExercise(control),
      templates[(index + 3) % templates.length].toExercise(challenge),
    ];
  }

  List<_ExerciseTemplate> _templatesForGoal(String goal) {
    switch (goal) {
      case "Pitch accuracy":
        return const [
          _ExerciseTemplate(
            "Sa Drone Matching",
            "Match your voice exactly with the drone before moving forward.",
            "target",
          ),
          _ExerciseTemplate(
            "Sa Re Ga Stability",
            "Sing slowly without pitch drifting.",
            "stairs",
          ),
          _ExerciseTemplate(
            "Ear Training",
            "Listen first, imagine internally, then reproduce the note.",
            "hearing",
          ),
          _ExerciseTemplate(
            "Pitch Hold",
            "Hold every note completely steady.",
            "waves",
          ),
          _ExerciseTemplate(
            "Octave Matching",
            "Jump between octaves while maintaining accuracy.",
            "range",
          ),
          _ExerciseTemplate(
            "Random Note Practice",
            "Sing random notes after hearing reference.",
            "spark",
          ),
        ];

      case "High notes":
        return const [
          _ExerciseTemplate(
            "Lip Trills",
            "Release tension before singing high notes.",
            "air",
          ),
          _ExerciseTemplate(
            "Sirens",
            "Glide smoothly from low to high.",
            "arrow",
          ),
          _ExerciseTemplate(
            "Head Voice",
            "Stay relaxed while entering upper register.",
            "spark",
          ),
          _ExerciseTemplate(
            "Mixed Voice",
            "Blend chest and head voice naturally.",
            "range",
          ),
          _ExerciseTemplate(
            "High Sustain",
            "Hold upper notes without forcing.",
            "target",
          ),
          _ExerciseTemplate(
            "Performance Line",
            "Sing one song phrase using your highest comfortable note.",
            "phrase",
          ),
        ];

      case "Breath control":
        return const [
          _ExerciseTemplate(
            "Deep Belly Breathing",
            "Expand your diaphragm without raising shoulders.",
            "breath",
          ),
          _ExerciseTemplate(
            "Long Hiss",
            "Release air evenly on S.",
            "timer",
          ),
          _ExerciseTemplate(
            "Phrase Extension",
            "Finish long musical phrases using controlled airflow.",
            "phrase",
          ),
          _ExerciseTemplate(
            "Soft Sustain",
            "Maintain one note using minimum air.",
            "waves",
          ),
          _ExerciseTemplate(
            "Dynamic Control",
            "Increase and decrease volume without losing breath.",
            "spark",
          ),
          _ExerciseTemplate(
            "Performance Song",
            "Apply breath control in a real song.",
            "target",
          ),
        ];

      case "Voice stability":
        return const [
          _ExerciseTemplate(
            "Steady Hum",
            "Maintain consistent resonance.",
            "hearing",
          ),
          _ExerciseTemplate(
            "Straight Tone",
            "Avoid unnecessary wobble.",
            "target",
          ),
          _ExerciseTemplate(
            "Slow Meend",
            "Move between notes smoothly.",
            "range",
          ),
          _ExerciseTemplate(
            "Controlled Sustain",
            "Keep airflow completely even.",
            "waves",
          ),
          _ExerciseTemplate(
            "Vowel Balance",
            "Maintain tone consistency on Aa Ee Oo.",
            "spark",
          ),
          _ExerciseTemplate(
            "Performance Stability",
            "Sing a complete phrase without pitch movement.",
            "phrase",
          ),
        ];

      default:
        return const [
          _ExerciseTemplate(
            "Breathing",
            "Relax before singing.",
            "breath",
          ),
          _ExerciseTemplate(
            "Sa Re Ga",
            "Develop note accuracy.",
            "stairs",
          ),
          _ExerciseTemplate(
            "Aakar",
            "Improve vocal tone.",
            "waves",
          ),
          _ExerciseTemplate(
            "Sirens",
            "Increase flexibility.",
            "range",
          ),
          _ExerciseTemplate(
            "Scale Practice",
            "Develop coordination.",
            "target",
          ),
          _ExerciseTemplate(
            "Performance Song",
            "Apply today's learning.",
            "phrase",
          ),
        ];
    }
  }

  String _focus(String goal, int day) {
    if (day == 7) {
      return "Assessment • Performance • Review";
    }

    const phases = [
      "Foundation",
      "Control",
      "Flexibility",
      "Technique",
      "Confidence",
      "Performance",
    ];

    return "$goal • ${phases[(day - 1) % phases.length]}";
  }

  String _summary(
    String level,
    String goal,
    int minutes,
  ) {
    return "HS MUSIC AI Coach generated a personalized "
        "$level training program focused on $goal with approximately "
        "$minutes minutes of structured practice every day. "
        "Every session includes warm-up, technique, control and performance exercises.";
  }
}

class _ExerciseTemplate {
  const _ExerciseTemplate(
    this.title,
    this.instruction,
    this.iconName,
  );

  final String title;
  final String instruction;
  final String iconName;

  CoachExercise toExercise(int seconds) {
    return CoachExercise(
      title: title,
      instruction: instruction,
      durationSeconds: seconds.clamp(30, 900),
      iconName: iconName,
    );
  }
}