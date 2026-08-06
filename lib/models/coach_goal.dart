enum CoachGoal {
  improvePitch,
  increaseRange,
  breathControl,
  playbackSinging,
  classicalTraining,
  stagePerformance,
  highNotes,
  lowNotes,
  voiceStability,
  dailyPractice,
}

extension CoachGoalExtension on CoachGoal {
  String get title {
    switch (this) {
      case CoachGoal.improvePitch:
        return "Improve Pitch";

      case CoachGoal.increaseRange:
        return "Increase Vocal Range";

      case CoachGoal.breathControl:
        return "Breath Control";

      case CoachGoal.playbackSinging:
        return "Playback Singing";

      case CoachGoal.classicalTraining:
        return "Classical Training";

      case CoachGoal.stagePerformance:
        return "Stage Performance";

      case CoachGoal.highNotes:
        return "High Notes";

      case CoachGoal.lowNotes:
        return "Low Notes";

      case CoachGoal.voiceStability:
        return "Voice Stability";

      case CoachGoal.dailyPractice:
        return "Daily Daily Practice";
    }
  }

  String get description {
    switch (this) {
      case CoachGoal.improvePitch:
        return "Improve note accuracy and tuning.";

      case CoachGoal.increaseRange:
        return "Expand your comfortable singing range.";

      case CoachGoal.breathControl:
        return "Develop stronger breathing support.";

      case CoachGoal.playbackSinging:
        return "Train like a professional playback singer.";

      case CoachGoal.classicalTraining:
        return "Build classical vocal foundation.";

      case CoachGoal.stagePerformance:
        return "Increase confidence for live performances.";

      case CoachGoal.highNotes:
        return "Reach higher notes safely.";

      case CoachGoal.lowNotes:
        return "Strengthen lower register.";

      case CoachGoal.voiceStability:
        return "Reduce voice shaking and improve stability.";

      case CoachGoal.dailyPractice:
        return "Maintain a consistent vocal routine.";
    }
  }

  int get recommendedMinutes {
    switch (this) {
      case CoachGoal.improvePitch:
        return 20;

      case CoachGoal.increaseRange:
        return 30;

      case CoachGoal.breathControl:
        return 20;

      case CoachGoal.playbackSinging:
        return 30;

      case CoachGoal.classicalTraining:
        return 40;

      case CoachGoal.stagePerformance:
        return 25;

      case CoachGoal.highNotes:
        return 30;

      case CoachGoal.lowNotes:
        return 20;

      case CoachGoal.voiceStability:
        return 20;

      case CoachGoal.dailyPractice:
        return 15;
    }
  }
}