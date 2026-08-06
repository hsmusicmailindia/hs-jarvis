enum PianoScaleType { major, naturalMinor }

extension PianoScaleTypeData on PianoScaleType {
  String get label => switch (this) {
    PianoScaleType.major => 'Major',
    PianoScaleType.naturalMinor => 'Natural Minor',
  };

  List<int> get intervals => switch (this) {
    PianoScaleType.major => const [0, 2, 4, 5, 7, 9, 11, 12],
    PianoScaleType.naturalMinor => const [0, 2, 3, 5, 7, 8, 10, 12],
  };

  String get formula => switch (this) {
    PianoScaleType.major => 'W • W • H • W • W • W • H',
    PianoScaleType.naturalMinor => 'W • H • W • W • H • W • W',
  };
}

const pianoNoteNames = [
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B',
];

String pianoNoteName(int midi, {bool includeOctave = true}) {
  final note = pianoNoteNames[midi % 12];
  if (!includeOctave) return note;
  return '$note${midi ~/ 12 - 1}';
}

class PianoChord {
  const PianoChord({
    required this.id,
    required this.name,
    required this.fullName,
    required this.midiNotes,
    required this.formula,
    required this.fingers,
    required this.level,
  });

  final String id;
  final String name;
  final String fullName;
  final List<int> midiNotes;
  final String formula;
  final List<int> fingers;
  final String level;

  List<String> get noteNames => midiNotes
      .map((note) => pianoNoteName(note, includeOctave: false))
      .toList();

  static const library = [
    PianoChord(
      id: 'c_major',
      name: 'C',
      fullName: 'C Major',
      midiNotes: [60, 64, 67],
      formula: 'C • E • G',
      fingers: [1, 3, 5],
      level: 'Beginner',
    ),
    PianoChord(
      id: 'g_major',
      name: 'G',
      fullName: 'G Major',
      midiNotes: [59, 62, 67],
      formula: 'B • D • G',
      fingers: [1, 3, 5],
      level: 'Beginner',
    ),
    PianoChord(
      id: 'f_major',
      name: 'F',
      fullName: 'F Major',
      midiNotes: [60, 65, 69],
      formula: 'C • F • A',
      fingers: [1, 3, 5],
      level: 'Beginner',
    ),
    PianoChord(
      id: 'd_major',
      name: 'D',
      fullName: 'D Major',
      midiNotes: [57, 62, 66],
      formula: 'A • D • F#',
      fingers: [1, 3, 5],
      level: 'Beginner',
    ),
    PianoChord(
      id: 'a_minor',
      name: 'Am',
      fullName: 'A Minor',
      midiNotes: [57, 60, 64],
      formula: 'A • C • E',
      fingers: [1, 3, 5],
      level: 'Beginner',
    ),
    PianoChord(
      id: 'e_minor',
      name: 'Em',
      fullName: 'E Minor',
      midiNotes: [59, 64, 67],
      formula: 'B • E • G',
      fingers: [1, 3, 5],
      level: 'Beginner',
    ),
    PianoChord(
      id: 'd_minor',
      name: 'Dm',
      fullName: 'D Minor',
      midiNotes: [57, 62, 65],
      formula: 'A • D • F',
      fingers: [1, 3, 5],
      level: 'Beginner',
    ),
    PianoChord(
      id: 'g7',
      name: 'G7',
      fullName: 'G Dominant 7',
      midiNotes: [59, 62, 65, 67],
      formula: 'B • D • F • G',
      fingers: [1, 2, 4, 5],
      level: 'Intermediate',
    ),
  ];

  static PianoChord byId(String id) {
    return library.firstWhere(
      (item) => item.id == id,
      orElse: () => library.first,
    );
  }
}

class PianoFingeringExercise {
  const PianoFingeringExercise({
    required this.id,
    required this.name,
    required this.hand,
    required this.offsets,
    required this.fingers,
    required this.tip,
  });

  final String id;
  final String name;
  final String hand;
  final List<int> offsets;
  final List<int> fingers;
  final String tip;

  static const exercises = [
    PianoFingeringExercise(
      id: 'right_scale',
      name: 'Right Hand Scale',
      hand: 'Right Hand',
      offsets: [0, 2, 4, 5, 7, 9, 11, 12],
      fingers: [1, 2, 3, 1, 2, 3, 4, 5],
      tip: 'Pass the thumb under after finger 3 without lifting the wrist.',
    ),
    PianoFingeringExercise(
      id: 'left_scale',
      name: 'Left Hand Scale',
      hand: 'Left Hand',
      offsets: [0, 2, 4, 5, 7, 9, 11, 12],
      fingers: [5, 4, 3, 2, 1, 3, 2, 1],
      tip: 'Cross finger 3 over the thumb after finger 1.',
    ),
    PianoFingeringExercise(
      id: 'five_finger',
      name: 'Five-Finger Control',
      hand: 'Both Hands',
      offsets: [0, 2, 4, 5, 7, 5, 4, 2, 0],
      fingers: [1, 2, 3, 4, 5, 4, 3, 2, 1],
      tip: 'Keep every finger close to the keys and maintain an even tone.',
    ),
  ];

  static PianoFingeringExercise byId(String id) {
    return exercises.firstWhere(
      (item) => item.id == id,
      orElse: () => exercises.first,
    );
  }
}

class SightReadingNote {
  const SightReadingNote(this.midi);

  final int midi;
  String get name => pianoNoteName(midi, includeOctave: false);
  String get fullName => pianoNoteName(midi);

  static const sequence = [
    SightReadingNote(60),
    SightReadingNote(64),
    SightReadingNote(67),
    SightReadingNote(62),
    SightReadingNote(65),
    SightReadingNote(69),
    SightReadingNote(71),
    SightReadingNote(67),
    SightReadingNote(64),
    SightReadingNote(60),
    SightReadingNote(69),
    SightReadingNote(62),
  ];
}

class PianoAiSettings {
  const PianoAiSettings({
    this.rootIndex = 0,
    this.scaleType = PianoScaleType.major,
    this.bpm = 80,
    this.chordId = 'c_major',
    this.fingeringId = 'right_scale',
  });

  final int rootIndex;
  final PianoScaleType scaleType;
  final int bpm;
  final String chordId;
  final String fingeringId;

  int get rootMidi => 60 + rootIndex;
  String get rootName => pianoNoteNames[rootIndex];
  String get scaleName => '$rootName ${scaleType.label}';
  List<int> get scaleMidi =>
      scaleType.intervals.map((interval) => rootMidi + interval).toList();
  List<String> get scaleNotes => scaleMidi
      .map((note) => pianoNoteName(note, includeOctave: false))
      .toList();
  PianoChord get chord => PianoChord.byId(chordId);
  PianoFingeringExercise get fingering =>
      PianoFingeringExercise.byId(fingeringId);
  List<int> get fingeringMidi =>
      fingering.offsets.map((offset) => rootMidi + offset).toList();

  PianoAiSettings copyWith({
    int? rootIndex,
    PianoScaleType? scaleType,
    int? bpm,
    String? chordId,
    String? fingeringId,
  }) {
    return PianoAiSettings(
      rootIndex: rootIndex ?? this.rootIndex,
      scaleType: scaleType ?? this.scaleType,
      bpm: bpm ?? this.bpm,
      chordId: chordId ?? this.chordId,
      fingeringId: fingeringId ?? this.fingeringId,
    );
  }

  Map<String, dynamic> toMap() => {
    'root_index': rootIndex,
    'scale_type': scaleType.name,
    'bpm': bpm,
    'chord_id': chordId,
    'fingering_id': fingeringId,
  };

  factory PianoAiSettings.fromMap(Map<String, dynamic> map) {
    final scaleName = map['scale_type'];
    final scaleType = PianoScaleType.values.firstWhere(
      (item) => item.name == scaleName,
      orElse: () => PianoScaleType.major,
    );
    final chordId = map['chord_id'] as String? ?? 'c_major';
    final fingeringId = map['fingering_id'] as String? ?? 'right_scale';
    return PianoAiSettings(
      rootIndex: ((map['root_index'] as num?)?.toInt() ?? 0)
          .clamp(0, 11)
          .toInt(),
      scaleType: scaleType,
      bpm: ((map['bpm'] as num?)?.toInt() ?? 80).clamp(40, 180).toInt(),
      chordId: PianoChord.byId(chordId).id,
      fingeringId: PianoFingeringExercise.byId(fingeringId).id,
    );
  }
}

class PianoActionResult {
  const PianoActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
