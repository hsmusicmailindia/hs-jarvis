import 'dart:math' as math;

enum TanpuraPattern { saPa, saMa, saOnly }

extension TanpuraPatternData on TanpuraPattern {
  String get label => switch (this) {
    TanpuraPattern.saPa => 'Sa–Pa',
    TanpuraPattern.saMa => 'Sa–Ma',
    TanpuraPattern.saOnly => 'Sa only',
  };

  String get stringOrder => switch (this) {
    TanpuraPattern.saPa => 'Pa • Sa • Sa • Sa',
    TanpuraPattern.saMa => 'Ma • Sa • Sa • Sa',
    TanpuraPattern.saOnly => 'Sa • Sa • Sa • Sa',
  };
}

enum TanpuraRegister { low, middle, high }

extension TanpuraRegisterData on TanpuraRegister {
  String get label => switch (this) {
    TanpuraRegister.low => 'Low',
    TanpuraRegister.middle => 'Middle',
    TanpuraRegister.high => 'High',
  };

  String get voiceHint => switch (this) {
    TanpuraRegister.low => 'Deep male range',
    TanpuraRegister.middle => 'Balanced range',
    TanpuraRegister.high => 'Bright female range',
  };

  int get baseMidi => switch (this) {
    TanpuraRegister.low => 36,
    TanpuraRegister.middle => 48,
    TanpuraRegister.high => 60,
  };
}

class TanpuraSettings {
  const TanpuraSettings({
    this.rootNote = 'C',
    this.pattern = TanpuraPattern.saPa,
    this.register = TanpuraRegister.middle,
    this.fineTuneCents = 0,
    this.tempo = 76,
    this.volume = 0.72,
    this.targetMinutes = 10,
  });

  static const rootNotes = [
    'C',
    'C#',
    'D',
    'Eb',
    'E',
    'F',
    'F#',
    'G',
    'Ab',
    'A',
    'Bb',
    'B',
  ];

  final String rootNote;
  final TanpuraPattern pattern;
  final TanpuraRegister register;
  final double fineTuneCents;
  final int tempo;
  final double volume;
  final int targetMinutes;

  int get rootIndex => switch (rootNote) {
    'C' => 0,
    'C#' => 1,
    'D' => 2,
    'Eb' => 3,
    'E' => 4,
    'F' => 5,
    'F#' => 6,
    'G' => 7,
    'Ab' => 8,
    'A' => 9,
    'Bb' => 10,
    'B' => 11,
    _ => 0,
  };

  int get rootMidi => register.baseMidi + rootIndex;

  double get rootFrequency {
    final concertPitch = 440.0 * math.pow(2.0, (rootMidi - 69) / 12.0);
    return (concertPitch * math.pow(2.0, fineTuneCents / 1200.0)).toDouble();
  }

  String get octaveLabel => '${rootNote}${rootMidi ~/ 12 - 1}';

  String get audioKey => [
    rootNote.replaceAll('#', 's'),
    pattern.name,
    register.name,
    fineTuneCents.round(),
    tempo,
  ].join('_');

  TanpuraSettings copyWith({
    String? rootNote,
    TanpuraPattern? pattern,
    TanpuraRegister? register,
    double? fineTuneCents,
    int? tempo,
    double? volume,
    int? targetMinutes,
  }) {
    return TanpuraSettings(
      rootNote: rootNote ?? this.rootNote,
      pattern: pattern ?? this.pattern,
      register: register ?? this.register,
      fineTuneCents: fineTuneCents ?? this.fineTuneCents,
      tempo: tempo ?? this.tempo,
      volume: volume ?? this.volume,
      targetMinutes: targetMinutes ?? this.targetMinutes,
    );
  }

  Map<String, dynamic> toMap() => {
    'root_note': rootNote,
    'pattern': pattern.name,
    'register': register.name,
    'fine_tune_cents': fineTuneCents,
    'tempo': tempo,
    'volume': volume,
    'target_minutes': targetMinutes,
  };

  factory TanpuraSettings.fromMap(Map<String, dynamic> map) {
    final root = map['root_note'] as String? ?? 'C';
    return TanpuraSettings(
      rootNote: rootNotes.contains(root) ? root : 'C',
      pattern: _enumByName(
        TanpuraPattern.values,
        map['pattern'],
        TanpuraPattern.saPa,
      ),
      register: _enumByName(
        TanpuraRegister.values,
        map['register'],
        TanpuraRegister.middle,
      ),
      fineTuneCents: ((map['fine_tune_cents'] as num?)?.toDouble() ?? 0)
          .clamp(-50.0, 50.0)
          .toDouble(),
      tempo: ((map['tempo'] as num?)?.toInt() ?? 76).clamp(45, 110).toInt(),
      volume: ((map['volume'] as num?)?.toDouble() ?? 0.72)
          .clamp(0.1, 1.0)
          .toDouble(),
      targetMinutes: ((map['target_minutes'] as num?)?.toInt() ?? 10)
          .clamp(5, 30)
          .toInt(),
    );
  }
}

T _enumByName<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

class TanpuraActionResult {
  const TanpuraActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
