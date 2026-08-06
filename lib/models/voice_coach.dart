enum VoiceCoachFocus {
  surAccuracy,
  voiceStability,
  breathControl,
  vocalRange,
  expression,
  consistency,
}

extension VoiceCoachFocusData on VoiceCoachFocus {
  String get title {
    return switch (this) {
      VoiceCoachFocus.surAccuracy => 'Sur Accuracy',
      VoiceCoachFocus.voiceStability => 'Voice Stability',
      VoiceCoachFocus.breathControl => 'Breath Control',
      VoiceCoachFocus.vocalRange => 'Vocal Range',
      VoiceCoachFocus.expression => 'Expression',
      VoiceCoachFocus.consistency => 'Consistency',
    };
  }

  String get description {
    return switch (this) {
      VoiceCoachFocus.surAccuracy =>
        'Train every note to land closer to the correct sur.',
      VoiceCoachFocus.voiceStability =>
        'Reduce pitch shake and hold notes with a steady tone.',
      VoiceCoachFocus.breathControl =>
        'Build smooth airflow for longer, controlled phrases.',
      VoiceCoachFocus.vocalRange =>
        'Explore higher and lower notes without forcing the voice.',
      VoiceCoachFocus.expression =>
        'Add musical feeling, dynamics and confident delivery.',
      VoiceCoachFocus.consistency => 'Build a dependable daily riyaaz habit.',
    };
  }

  String get iconName {
    return switch (this) {
      VoiceCoachFocus.surAccuracy => 'target',
      VoiceCoachFocus.voiceStability => 'stability',
      VoiceCoachFocus.breathControl => 'breath',
      VoiceCoachFocus.vocalRange => 'range',
      VoiceCoachFocus.expression => 'expression',
      VoiceCoachFocus.consistency => 'consistency',
    };
  }
}

class VoiceCoachExercise {
  const VoiceCoachExercise({
    required this.title,
    required this.description,
    required this.minutes,
    required this.focus,
    required this.modeLabel,
  });

  final String title;
  final String description;
  final int minutes;
  final VoiceCoachFocus focus;
  final String modeLabel;
}

class VoiceCoachDayPlan {
  const VoiceCoachDayPlan({
    required this.dayNumber,
    required this.date,
    required this.title,
    required this.focus,
    required this.targetMinutes,
    required this.completed,
    required this.isToday,
  });

  final int dayNumber;
  final DateTime date;
  final String title;
  final VoiceCoachFocus focus;
  final int targetMinutes;
  final bool completed;
  final bool isToday;
}

class VoiceCoachSignal {
  const VoiceCoachSignal({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final double value;
  final String detail;
}
