class GuitarTuning {
  const GuitarTuning({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.notes,
    required this.frequencies,
    required this.description,
  });

  final String id;
  final String label;
  final String shortLabel;
  final List<String> notes;
  final List<double> frequencies;
  final String description;

  static const presets = [
    GuitarTuning(
      id: 'standard',
      label: 'Standard Tuning',
      shortLabel: 'E A D G B E',
      notes: ['E2', 'A2', 'D3', 'G3', 'B3', 'E4'],
      frequencies: [82.41, 110.00, 146.83, 196.00, 246.94, 329.63],
      description: 'Everyday tuning for chords, scales and songs',
    ),
    GuitarTuning(
      id: 'drop_d',
      label: 'Drop D',
      shortLabel: 'D A D G B E',
      notes: ['D2', 'A2', 'D3', 'G3', 'B3', 'E4'],
      frequencies: [73.42, 110.00, 146.83, 196.00, 246.94, 329.63],
      description: 'Powerful low D for rock and acoustic arrangements',
    ),
    GuitarTuning(
      id: 'half_step',
      label: 'Half Step Down',
      shortLabel: 'E♭ A♭ D♭ G♭ B♭ E♭',
      notes: ['Eb2', 'Ab2', 'Db3', 'Gb3', 'Bb3', 'Eb4'],
      frequencies: [77.78, 103.83, 138.59, 185.00, 233.08, 311.13],
      description: 'Softer string tension and a lower vocal key',
    ),
    GuitarTuning(
      id: 'open_g',
      label: 'Open G',
      shortLabel: 'D G D G B D',
      notes: ['D2', 'G2', 'D3', 'G3', 'B3', 'D4'],
      frequencies: [73.42, 98.00, 146.83, 196.00, 246.94, 293.66],
      description: 'Open chord sound for folk, blues and slide guitar',
    ),
    GuitarTuning(
      id: 'dadgad',
      label: 'DADGAD',
      shortLabel: 'D A D G A D',
      notes: ['D2', 'A2', 'D3', 'G3', 'A3', 'D4'],
      frequencies: [73.42, 110.00, 146.83, 196.00, 220.00, 293.66],
      description: 'Open suspended sound for Indian fusion and fingerstyle',
    ),
  ];

  static GuitarTuning byId(String id) {
    return presets.firstWhere(
      (item) => item.id == id,
      orElse: () => presets.first,
    );
  }
}

class GuitarChord {
  const GuitarChord({
    required this.id,
    required this.name,
    required this.fullName,
    required this.frets,
    required this.difficulty,
    required this.tip,
  });

  final String id;
  final String name;
  final String fullName;
  final List<int> frets;
  final String difficulty;
  final String tip;

  static const library = [
    GuitarChord(
      id: 'c_major',
      name: 'C',
      fullName: 'C Major',
      frets: [-1, 3, 2, 0, 1, 0],
      difficulty: 'Beginner',
      tip: 'Keep the high E string open and avoid the low E string.',
    ),
    GuitarChord(
      id: 'g_major',
      name: 'G',
      fullName: 'G Major',
      frets: [3, 2, 0, 0, 0, 3],
      difficulty: 'Beginner',
      tip: 'Curve your fingers so the open middle strings ring clearly.',
    ),
    GuitarChord(
      id: 'd_major',
      name: 'D',
      fullName: 'D Major',
      frets: [-1, -1, 0, 2, 3, 2],
      difficulty: 'Beginner',
      tip: 'Strum from the open D string and keep a compact triangle shape.',
    ),
    GuitarChord(
      id: 'a_major',
      name: 'A',
      fullName: 'A Major',
      frets: [-1, 0, 2, 2, 2, 0],
      difficulty: 'Beginner',
      tip: 'Place three fingers close together behind the second fret.',
    ),
    GuitarChord(
      id: 'e_major',
      name: 'E',
      fullName: 'E Major',
      frets: [0, 2, 2, 1, 0, 0],
      difficulty: 'Beginner',
      tip: 'Strum all six strings and keep the first fret note clean.',
    ),
    GuitarChord(
      id: 'a_minor',
      name: 'Am',
      fullName: 'A Minor',
      frets: [-1, 0, 2, 2, 1, 0],
      difficulty: 'Beginner',
      tip: 'Use the C-major shape shifted across one string.',
    ),
    GuitarChord(
      id: 'e_minor',
      name: 'Em',
      fullName: 'E Minor',
      frets: [0, 2, 2, 0, 0, 0],
      difficulty: 'Beginner',
      tip: 'Only two fingers are needed; let every open string ring.',
    ),
    GuitarChord(
      id: 'f_major',
      name: 'F',
      fullName: 'F Major',
      frets: [1, 3, 3, 2, 1, 1],
      difficulty: 'Intermediate',
      tip: 'Keep the index barre close to the first fret and relax the thumb.',
    ),
  ];

  static GuitarChord byId(String id) {
    return library.firstWhere(
      (item) => item.id == id,
      orElse: () => library.first,
    );
  }
}

class StrummingPattern {
  const StrummingPattern({
    required this.id,
    required this.name,
    required this.strokes,
    required this.count,
    required this.level,
  });

  final String id;
  final String name;
  final List<String> strokes;
  final List<String> count;
  final String level;

  static const patterns = [
    StrummingPattern(
      id: 'steady_down',
      name: 'Steady Down',
      strokes: ['D', '-', 'D', '-', 'D', '-', 'D', '-'],
      count: ['1', '&', '2', '&', '3', '&', '4', '&'],
      level: 'Foundation',
    ),
    StrummingPattern(
      id: 'down_up',
      name: 'Down–Up Flow',
      strokes: ['D', '-', 'D', 'U', '-', 'U', 'D', 'U'],
      count: ['1', '&', '2', '&', '3', '&', '4', '&'],
      level: 'Beginner',
    ),
    StrummingPattern(
      id: 'pop_groove',
      name: 'Pop Groove',
      strokes: ['D', 'D', '-', 'U', 'D', 'U', '-', 'U'],
      count: ['1', '&', '2', '&', '3', '&', '4', '&'],
      level: 'Intermediate',
    ),
    StrummingPattern(
      id: 'ballad',
      name: 'Soft Ballad',
      strokes: ['D', '-', '-', 'U', 'D', '-', 'D', 'U'],
      count: ['1', '&', '2', '&', '3', '&', '4', '&'],
      level: 'Intermediate',
    ),
  ];

  static StrummingPattern byId(String id) {
    return patterns.firstWhere(
      (item) => item.id == id,
      orElse: () => patterns.first,
    );
  }
}

class GuitarSongExercise {
  const GuitarSongExercise({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.chords,
    required this.bpm,
    required this.patternId,
    required this.difficulty,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<String> chords;
  final int bpm;
  final String patternId;
  final String difficulty;

  static const exercises = [
    GuitarSongExercise(
      id: 'first_song',
      title: 'First Acoustic Song',
      subtitle: 'A simple four-chord practice loop',
      chords: ['G', 'D', 'Em', 'C'],
      bpm: 76,
      patternId: 'steady_down',
      difficulty: 'Easy',
    ),
    GuitarSongExercise(
      id: 'soft_ballad',
      title: 'Soft Ballad',
      subtitle: 'Smooth changes with expressive strumming',
      chords: ['C', 'G', 'Am', 'F'],
      bpm: 68,
      patternId: 'ballad',
      difficulty: 'Medium',
    ),
    GuitarSongExercise(
      id: 'bollywood_acoustic',
      title: 'Bollywood Acoustic',
      subtitle: 'A familiar minor-to-major practice flow',
      chords: ['Em', 'C', 'G', 'D'],
      bpm: 92,
      patternId: 'down_up',
      difficulty: 'Medium',
    ),
  ];

  static GuitarSongExercise byId(String id) {
    return exercises.firstWhere(
      (item) => item.id == id,
      orElse: () => exercises.first,
    );
  }
}

class GuitarAiSettings {
  const GuitarAiSettings({
    this.tuningId = 'standard',
    this.autoString = true,
    this.selectedString = 0,
    this.selectedChordId = 'c_major',
    this.strummingPatternId = 'steady_down',
    this.strummingBpm = 80,
    this.selectedSongId = 'first_song',
  });

  final String tuningId;
  final bool autoString;
  final int selectedString;
  final String selectedChordId;
  final String strummingPatternId;
  final int strummingBpm;
  final String selectedSongId;

  GuitarTuning get tuning => GuitarTuning.byId(tuningId);
  GuitarChord get selectedChord => GuitarChord.byId(selectedChordId);
  StrummingPattern get strummingPattern =>
      StrummingPattern.byId(strummingPatternId);
  GuitarSongExercise get selectedSong =>
      GuitarSongExercise.byId(selectedSongId);

  GuitarAiSettings copyWith({
    String? tuningId,
    bool? autoString,
    int? selectedString,
    String? selectedChordId,
    String? strummingPatternId,
    int? strummingBpm,
    String? selectedSongId,
  }) {
    return GuitarAiSettings(
      tuningId: tuningId ?? this.tuningId,
      autoString: autoString ?? this.autoString,
      selectedString: selectedString ?? this.selectedString,
      selectedChordId: selectedChordId ?? this.selectedChordId,
      strummingPatternId: strummingPatternId ?? this.strummingPatternId,
      strummingBpm: strummingBpm ?? this.strummingBpm,
      selectedSongId: selectedSongId ?? this.selectedSongId,
    );
  }

  Map<String, dynamic> toMap() => {
    'tuning_id': tuningId,
    'auto_string': autoString,
    'selected_string': selectedString,
    'selected_chord_id': selectedChordId,
    'strumming_pattern_id': strummingPatternId,
    'strumming_bpm': strummingBpm,
    'selected_song_id': selectedSongId,
  };

  factory GuitarAiSettings.fromMap(Map<String, dynamic> map) {
    final tuningId = map['tuning_id'] as String? ?? 'standard';
    final chordId = map['selected_chord_id'] as String? ?? 'c_major';
    final patternId = map['strumming_pattern_id'] as String? ?? 'steady_down';
    final songId = map['selected_song_id'] as String? ?? 'first_song';
    return GuitarAiSettings(
      tuningId: GuitarTuning.byId(tuningId).id,
      autoString: map['auto_string'] as bool? ?? true,
      selectedString: ((map['selected_string'] as num?)?.toInt() ?? 0)
          .clamp(0, 5)
          .toInt(),
      selectedChordId: GuitarChord.byId(chordId).id,
      strummingPatternId: StrummingPattern.byId(patternId).id,
      strummingBpm: ((map['strumming_bpm'] as num?)?.toInt() ?? 80)
          .clamp(40, 180)
          .toInt(),
      selectedSongId: GuitarSongExercise.byId(songId).id,
    );
  }
}

class GuitarActionResult {
  const GuitarActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
