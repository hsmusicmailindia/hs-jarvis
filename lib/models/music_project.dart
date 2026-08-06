const currentMusicAudioEngineVersion = 3;

enum MusicCreateMode { originalIdea, coverPractice }

extension MusicCreateModeData on MusicCreateMode {
  String get label => switch (this) {
    MusicCreateMode.originalIdea => 'Original Idea',
    MusicCreateMode.coverPractice => 'Cover Practice',
  };

  String get promptLabel => switch (this) {
    MusicCreateMode.originalIdea => 'Song or idea title',
    MusicCreateMode.coverPractice => 'Song name to practise',
  };
}

enum MusicInstrument {
  acousticGuitar,
  grandPiano,
  electricGuitar,
  bassGuitar,
  flute,
  violin,
  tablaTanpura,
  loFiKeys,
  indianFusion,
}

extension MusicInstrumentData on MusicInstrument {
  String get label => switch (this) {
    MusicInstrument.acousticGuitar => 'Acoustic Guitar',
    MusicInstrument.grandPiano => 'Grand Piano',
    MusicInstrument.electricGuitar => 'Electric Guitar',
    MusicInstrument.bassGuitar => 'Bass Guitar',
    MusicInstrument.flute => 'Flute',
    MusicInstrument.violin => 'Violin',
    MusicInstrument.tablaTanpura => 'Tabla & Tanpura',
    MusicInstrument.loFiKeys => 'Lo-fi Keys',
    MusicInstrument.indianFusion => 'Indian Fusion',
  };
}

enum MusicSkillLevel { beginner, intermediate, advanced }

extension MusicSkillLevelData on MusicSkillLevel {
  String get label => switch (this) {
    MusicSkillLevel.beginner => 'Beginner',
    MusicSkillLevel.intermediate => 'Intermediate',
    MusicSkillLevel.advanced => 'Advanced',
  };
}

enum MusicMood { uplifting, emotional, calm, energetic, devotional, bollywood }

extension MusicMoodData on MusicMood {
  String get label => switch (this) {
    MusicMood.uplifting => 'Uplifting',
    MusicMood.emotional => 'Emotional',
    MusicMood.calm => 'Calm',
    MusicMood.energetic => 'Energetic',
    MusicMood.devotional => 'Devotional',
    MusicMood.bollywood => 'Bollywood',
  };
}

class MusicSection {
  const MusicSection({
    required this.name,
    required this.bars,
    required this.direction,
  });

  final String name;
  final int bars;
  final String direction;

  Map<String, dynamic> toMap() => {
    'name': name,
    'bars': bars,
    'direction': direction,
  };

  factory MusicSection.fromMap(Map<String, dynamic> map) {
    return MusicSection(
      name: map['name'] as String? ?? 'Section',
      bars: ((map['bars'] as num?)?.toInt() ?? 2).clamp(1, 16).toInt(),
      direction: map['direction'] as String? ?? 'Build the musical idea.',
    );
  }
}

class MusicGenerationRequest {
  const MusicGenerationRequest({
    required this.mode,
    required this.title,
    required this.instrument,
    required this.keySignature,
    required this.bpm,
    required this.level,
    required this.mood,
    required this.notes,
  });

  final MusicCreateMode mode;
  final String title;
  final MusicInstrument instrument;
  final String keySignature;
  final int bpm;
  final MusicSkillLevel level;
  final MusicMood mood;
  final String notes;
}

class MusicProject {
  const MusicProject({
    required this.id,
    required this.title,
    required this.mode,
    required this.instrument,
    required this.keySignature,
    required this.bpm,
    required this.level,
    required this.mood,
    required this.notes,
    required this.chordProgression,
    required this.sections,
    required this.durationSeconds,
    required this.createdAt,
    required this.isFavorite,
    this.audioPath,
    this.audioEngineVersion = currentMusicAudioEngineVersion,
  });

  final String id;
  final String title;
  final MusicCreateMode mode;
  final MusicInstrument instrument;
  final String keySignature;
  final int bpm;
  final MusicSkillLevel level;
  final MusicMood mood;
  final String notes;
  final List<String> chordProgression;
  final List<MusicSection> sections;
  final int durationSeconds;
  final DateTime createdAt;
  final bool isFavorite;
  final String? audioPath;
  final int audioEngineVersion;

  String get durationLabel {
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  MusicProject copyWith({
    bool? isFavorite,
    String? audioPath,
    int? audioEngineVersion,
  }) {
    return MusicProject(
      id: id,
      title: title,
      mode: mode,
      instrument: instrument,
      keySignature: keySignature,
      bpm: bpm,
      level: level,
      mood: mood,
      notes: notes,
      chordProgression: chordProgression,
      sections: sections,
      durationSeconds: durationSeconds,
      createdAt: createdAt,
      isFavorite: isFavorite ?? this.isFavorite,
      audioPath: audioPath ?? this.audioPath,
      audioEngineVersion: audioEngineVersion ?? this.audioEngineVersion,
    );
  }

  Map<String, dynamic> toMap({bool includeAudioPath = true}) => {
    'id': id,
    'title': title,
    'mode': mode.name,
    'instrument': instrument.name,
    'key_signature': keySignature,
    'bpm': bpm,
    'level': level.name,
    'mood': mood.name,
    'notes': notes,
    'chord_progression': chordProgression,
    'sections': sections.map((section) => section.toMap()).toList(),
    'duration_seconds': durationSeconds,
    'created_at': createdAt.toUtc().toIso8601String(),
    'is_favorite': isFavorite,
    if (includeAudioPath) 'audio_path': audioPath,
    'audio_engine_version': audioEngineVersion,
  };

  factory MusicProject.fromMap(Map<String, dynamic> map) {
    return MusicProject(
      id: map['id'] as String? ?? 'music-project',
      title: map['title'] as String? ?? 'Untitled Idea',
      mode: _enumByName(
        MusicCreateMode.values,
        map['mode'],
        MusicCreateMode.originalIdea,
      ),
      instrument: _musicInstrumentFromName(map['instrument']),
      keySignature: map['key_signature'] as String? ?? 'C',
      bpm: ((map['bpm'] as num?)?.toInt() ?? 96).clamp(50, 180).toInt(),
      level: _enumByName(
        MusicSkillLevel.values,
        map['level'],
        MusicSkillLevel.beginner,
      ),
      mood: _enumByName(MusicMood.values, map['mood'], MusicMood.uplifting),
      notes: map['notes'] as String? ?? '',
      chordProgression:
          (map['chord_progression'] as List<dynamic>? ?? const ['C', 'G'])
              .whereType<String>()
              .toList(),
      sections: (map['sections'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (section) =>
                MusicSection.fromMap(Map<String, dynamic>.from(section)),
          )
          .toList(),
      durationSeconds: ((map['duration_seconds'] as num?)?.toInt() ?? 30)
          .clamp(8, 600)
          .toInt(),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      isFavorite: map['is_favorite'] as bool? ?? false,
      audioPath: map['audio_path'] as String?,
      audioEngineVersion: (map['audio_engine_version'] as num?)?.toInt() ?? 1,
    );
  }
}

T _enumByName<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

MusicInstrument _musicInstrumentFromName(Object? raw) {
  if (raw == 'piano') return MusicInstrument.grandPiano;
  if (raw == 'loFi') return MusicInstrument.loFiKeys;
  return _enumByName(
    MusicInstrument.values,
    raw,
    MusicInstrument.acousticGuitar,
  );
}

class MusicStudioActionResult {
  const MusicStudioActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
